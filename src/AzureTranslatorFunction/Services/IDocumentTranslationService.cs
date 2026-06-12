namespace AzureTranslatorFunction.Services;

public interface IDocumentTranslationService
{
    /// <summary>
    /// Runs a batch document translation job for all documents in the "upload" container,
    /// waits for completion, deletes the staging container, and returns the operation ID.
    /// </summary>
    Task<string> StartTranslationAsync(CancellationToken cancellationToken = default);
}
