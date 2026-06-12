using AzureTranslatorFunction.Services;
using Microsoft.Azure.Functions.Worker;
using Microsoft.Azure.Functions.Worker.Extensions.Timer;
using Microsoft.Extensions.Logging;

namespace AzureTranslatorFunction.Functions;

public class DocumentTranslationFunction
{
    private readonly IDocumentTranslationService _translationService;
    private readonly ILogger<DocumentTranslationFunction> _logger;

    public DocumentTranslationFunction(
        IDocumentTranslationService translationService,
        ILogger<DocumentTranslationFunction> logger)
    {
        _translationService = translationService;
        _logger = logger;
    }

    /// <summary>
    /// Runs every 5 minutes. Starts an async batch translation job for
    /// all documents in the "upload" container → "translated" container.
    /// Fire-and-forget: does not wait for job completion.
    /// </summary>
    [Function("TranslateDocuments")]
    public async Task Run(
        [TimerTrigger("0 */5 * * * *")] TimerInfo timerInfo,
        FunctionContext context)
    {
        _logger.LogInformation(
            "Timer trigger fired at {Time}. Next schedule: {Next}. Starting batch translation job for 'upload' container.",
            DateTime.UtcNow,
            timerInfo.ScheduleStatus?.Next);

        var operationId = await _translationService.StartTranslationAsync(context.CancellationToken);

        _logger.LogInformation(
            "Translation job completed. OperationId: '{OperationId}'. Output is in the 'translated' container.",
            operationId);
    }
}
