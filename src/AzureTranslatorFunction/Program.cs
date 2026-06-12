using Azure.AI.Translation.Document;
using Azure.Identity;
using Azure.Monitor.OpenTelemetry.Exporter;
using Azure.Storage.Blobs;
using AzureTranslatorFunction.Services;
using Microsoft.Azure.Functions.Worker.Builder;
using Microsoft.Azure.Functions.Worker.OpenTelemetry;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using OpenTelemetry;

var builder = FunctionsApplication.CreateBuilder(args);

// Azure Translator — authenticated via Managed Identity (DefaultAzureCredential).
// Locally, DefaultAzureCredential falls back to the Azure CLI / VS developer account.
// Configuration is read inside the factory so it resolves after the Functions host
// has injected settings into the worker via gRPC (not available at Program.cs startup).
builder.Services.AddSingleton(sp =>
{
    var config = sp.GetRequiredService<IConfiguration>();
    var endpoint = config["Translator:Endpoint"]
        ?? throw new InvalidOperationException("Missing required configuration: Translator__Endpoint");
    return new DocumentTranslationClient(
        new Uri(endpoint),
        new Azure.Identity.DefaultAzureCredential());
});

// Azure Blob Storage client — authenticated via Managed Identity (DefaultAzureCredential).
// Used to create staging containers and move blobs before translation.
builder.Services.AddSingleton(sp =>
{
    var config = sp.GetRequiredService<IConfiguration>();
    var blobEndpoint = config["Translation:StorageBlobEndpoint"]
        ?? throw new InvalidOperationException("Missing required configuration: Translation__StorageBlobEndpoint");
    return new BlobServiceClient(new Uri(blobEndpoint), new Azure.Identity.DefaultAzureCredential());
});

builder.Services.AddSingleton<IDocumentTranslationService, DocumentTranslationService>();


var otelBuilder = builder.Services.AddOpenTelemetry()
    .UseFunctionsWorkerDefaults()
    .UseAzureMonitorExporter();

builder.Build().Run();
