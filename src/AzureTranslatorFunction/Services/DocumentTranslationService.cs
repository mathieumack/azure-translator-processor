using Azure.AI.Translation.Document;
using Azure.Storage.Blobs;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;

namespace AzureTranslatorFunction.Services;

public class DocumentTranslationService : IDocumentTranslationService
{
    private readonly DocumentTranslationClient _client;
    private readonly BlobServiceClient _blobServiceClient;
    private readonly IConfiguration _configuration;
    private readonly ILogger<DocumentTranslationService> _logger;

    public DocumentTranslationService(
        DocumentTranslationClient client,
        BlobServiceClient blobServiceClient,
        IConfiguration configuration,
        ILogger<DocumentTranslationService> logger)
    {
        _client = client;
        _blobServiceClient = blobServiceClient;
        _configuration = configuration;
        _logger = logger;
    }

    public async Task<string> StartTranslationAsync(CancellationToken cancellationToken = default)
    {
        var storageBlobEndpoint = _configuration["Translation:StorageBlobEndpoint"]
            ?? throw new InvalidOperationException("Missing configuration: Translation__StorageBlobEndpoint");

        var targetLanguage = _configuration["Translation:TargetLanguage"] ?? "de";

        // Create a staging container named with a GUID (no dashes) to hold blobs for this run.
        var stagingContainerName = Guid.NewGuid().ToString("N");
        var stagingContainer = _blobServiceClient.GetBlobContainerClient(stagingContainerName);
        await stagingContainer.CreateAsync(cancellationToken: cancellationToken);
        _logger.LogInformation("Created staging container '{StagingContainer}'.", stagingContainerName);

        // Move all blobs from "upload" to the staging container, then delete them from "upload".
        var uploadContainer = _blobServiceClient.GetBlobContainerClient("upload");
        var movedCount = 0;

        await foreach (var blobItem in uploadContainer.GetBlobsAsync(cancellationToken: cancellationToken))
        {
            var sourceBlob = uploadContainer.GetBlobClient(blobItem.Name);
            var destBlob = stagingContainer.GetBlobClient(blobItem.Name);

            var download = await sourceBlob.DownloadStreamingAsync(cancellationToken: cancellationToken);
            await destBlob.UploadAsync(download.Value.Content, overwrite: true, cancellationToken: cancellationToken);
            await sourceBlob.DeleteAsync(cancellationToken: cancellationToken);

            movedCount++;
            _logger.LogInformation(
                "Moved blob '{BlobName}' from 'upload' to staging container '{StagingContainer}'.",
                blobItem.Name, stagingContainerName);
        }

        if (movedCount == 0)
        {
            _logger.LogInformation(
                "No blobs found in 'upload' container. Deleting empty staging container '{StagingContainer}' and skipping translation.",
                stagingContainerName);
            await stagingContainer.DeleteAsync(cancellationToken: cancellationToken);
            return string.Empty;
        }

        // Source: staging container — target: "translated" container (unchanged).
        var sourceUri = new Uri($"{storageBlobEndpoint.TrimEnd('/')}/{stagingContainerName}");
        var targetUri = new Uri($"{storageBlobEndpoint.TrimEnd('/')}/translated");

        _logger.LogInformation(
            "Starting batch document translation: {BlobCount} blob(s) from staging container '{StagingContainer}' → language '{TargetLanguage}'.",
            movedCount, stagingContainerName, targetLanguage);

        var input = new DocumentTranslationInput(sourceUri, targetUri, targetLanguage);

        var operation = await _client.StartTranslationAsync(input, cancellationToken);
        _logger.LogInformation(
            "Translation job started. OperationId: '{OperationId}'. Staging container: '{StagingContainer}'.",
            operation.Id, stagingContainerName);

        // Wait for the Translator service to finish before cleaning up the staging container.
        await operation.WaitForCompletionAsync(cancellationToken);
        _logger.LogInformation(
            "Translation job '{OperationId}' completed with status '{Status}'. Deleting staging container '{StagingContainer}'.",
            operation.Id, operation.Status, stagingContainerName);

        await stagingContainer.DeleteAsync(cancellationToken: cancellationToken);
        _logger.LogInformation("Staging container '{StagingContainer}' deleted.", stagingContainerName);

        return operation.Id;
    }
}
