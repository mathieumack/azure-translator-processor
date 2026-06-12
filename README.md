# 🌐 Azure Document Translator

> **Automatic batch document translation powered by Azure Translator + Azure Functions.**  
> Drop files in a storage container — get them back translated on a schedule. No SAS tokens. No secrets. Full Managed Identity.

---

## ✨ What it does

An **Azure Function** (timer-triggered, every 5 minutes) periodically scans the **`upload`** container of an Azure Storage Account and, if any documents are present, starts an [Azure Translator batch job](https://learn.microsoft.com/en-us/azure/ai-services/translator/document-translation/overview) to translate them into the configured target language (default: **German**). Translated output appears in the **`translated`** container — no manual intervention required.

```
  [ upload container ]  ◄── User uploads files
         │
         │  Timer Trigger (every 5 min)
         ▼
  Azure Function
    1. Moves all blobs → staging container (GUID)
    2. Starts batch translation job ──── DefaultAzureCredential ────► Azure Translator
    3. Waits for completion                                                  │  System MI
    4. Deletes staging container                                             ▼
                                                                   [ translated container ]
```

The function **waits for job completion** before returning. If the `upload` container is empty when the timer fires, the run is a no-op (no staging container is created, no translation is started). The operation ID is logged in Application Insights for full traceability.

---

## 🏗️ Architecture

| Component | Azure Service | Auth |
|---|---|---|
| **Timer Trigger + Job Launcher** | Azure Functions (Flex Consumption) | User-assigned Managed Identity |
| **Document Translation** | Azure Cognitive Services — Translator (S1) | System-assigned Managed Identity |
| **Source / Target Storage** | Azure Blob Storage | Translator MI via RBAC |
| **Monitoring** | Application Insights + Log Analytics | Managed Identity (no instrumentation key) |

All authentication between services is handled via **Managed Identities and RBAC** — no API keys, no connection strings, no SAS tokens.

---

## 📁 Repository structure

```
├── src/
│   └── AzureTranslatorFunction/          # .NET 10 Azure Functions project
│       ├── Functions/
│       │   └── DocumentTranslationFunction.cs   # TimerTrigger (every 5 min) → batch translation
│       ├── Services/
│       │   ├── IDocumentTranslationService.cs
│       │   └── DocumentTranslationService.cs    # Moves blobs, calls DocumentTranslationClient, waits
│       ├── Program.cs                           # DI setup + OpenTelemetry
│       └── host.json
├── infra/
│   ├── main.bicep                        # Subscription-scope entry point
│   ├── ai/
│   │   └── translator.bicep              # Azure Translator resource + system MI
│   ├── app/
│   │   ├── api.bicep                     # Flex Consumption Function App (AVM)
│   │   └── rbac.bicep                    # All RBAC role assignments
│   ├── monitoring/                       # App Insights + Log Analytics
│   ├── security/                         # Managed identity
│   └── storage/                          # Storage account
├── azure.yaml                            # azd project manifest
└── AzureTranslatorProcessor.slnx
```

---

## 🚀 Getting started

### Prerequisites

- [.NET 10 SDK](https://dotnet.microsoft.com/download)
- [Azure Functions Core Tools v4](https://learn.microsoft.com/en-us/azure/azure-functions/functions-run-local)
- [Azure Developer CLI (azd)](https://learn.microsoft.com/en-us/azure/developer/azure-developer-cli/install-azd)
- [Azurite](https://learn.microsoft.com/en-us/azure/storage/common/storage-use-azurite) (local storage emulator)
- An Azure subscription with an **Azure Translator** resource (S1 plan, single-service — not multi-service)

### Local development

```bash
# 1. Start local storage emulator
azurite --silent --location /tmp/azurite

# 2. Copy and fill in the local settings
cp src/AzureTranslatorFunction/local.settings.json.example \
   src/AzureTranslatorFunction/local.settings.json
# → Edit local.settings.json with your Translator endpoint and storage URI

# 3. Start the Function
cd src/AzureTranslatorFunction
func start
```

The timer fires automatically every 5 minutes. To trigger it immediately without waiting, upload documents to the `upload` container and call the admin endpoint:

```bash
curl -X POST http://localhost:7071/admin/functions/TranslateDocuments \
     -H "Content-Type: application/json" \
     -d '{}'
```

Required settings in `local.settings.json`:

| Setting | Description |
|---|---|
| `Translator__Endpoint` | `https://<name>.cognitiveservices.azure.com/` |
| `Translation__TargetLanguage` | BCP-47 language code, e.g. `de` (German) |
| `Translation__StorageBlobEndpoint` | `https://<account>.blob.core.windows.net` |

> **Local auth**: `DefaultAzureCredential` will use your Azure CLI session (`az login`). Your account needs **Cognitive Services User** on the Translator resource and **Storage Blob Data Contributor** on the storage account.

### Deploy to Azure

```bash
# Provision infrastructure + deploy code in one step
azd up
```

`azd` will:
1. Create the resource group, storage account (with `upload` / `translated` containers), Translator resource, Function App, App Insights, and Log Analytics workspace
2. Assign all required RBAC roles automatically (via `infra/app/rbac.bicep`)
3. Build and deploy the .NET function

---

## 🔐 Security & RBAC

| Identity | Role | Scope |
|---|---|---|
| Function user-assigned MI | Storage Blob Data Owner | Storage Account |
| Function user-assigned MI | Storage Queue Data Contributor | Storage Account |
| Function user-assigned MI | Monitoring Metrics Publisher | Application Insights |
| **Translator system MI** | **Storage Blob Data Contributor** | **Storage Account** |
| Deploying user | Storage Blob Data Owner | Storage Account |
| Deploying user | Monitoring Metrics Publisher | Application Insights |

The Translator system MI role is the key one — it allows the Translator service to **read from `upload`** and **write to `translated`** without any SAS tokens.

---

## 📊 Monitoring

Every translation run is traced in **Application Insights**:

- `OperationId` — Azure Translator job ID (use it to check status in the portal)
- Number of blobs processed in the batch
- Timer schedule information (last run, next scheduled run)
- Errors are logged as exceptions and will surface in App Insights Failures

Sample KQL query to find translation jobs:

```kql
traces
| where message contains "Translation job started"
| project timestamp, message, operation_Id
| order by timestamp desc
```

To find timer runs that were skipped because `upload` was empty:

```kql
traces
| where message contains "No blobs found in 'upload'"
| project timestamp, message
| order by timestamp desc
```

---

## ⚙️ Configuration reference

| App Setting | Default | Description |
|---|---|---|
| `Translator__Endpoint` | *(required)* | Azure Translator custom subdomain endpoint |
| `Translation__TargetLanguage` | `de` | BCP-47 target language code (see below) |
| `Translation__StorageBlobEndpoint` | *(required)* | Primary blob endpoint of the storage account |
| `AzureWebJobsStorage__blobServiceUri` | *(set by azd)* | Storage blob URI for Function triggers |
| `AzureWebJobsStorage__queueServiceUri` | *(set by azd)* | Storage queue URI for Function internals |
| `APPLICATIONINSIGHTS_CONNECTION_STRING` | *(set by azd)* | App Insights connection string |

### 🌍 Configuring the target language

Set `Translation__TargetLanguage` to any [BCP-47 language tag](https://learn.microsoft.com/en-us/azure/ai-services/translator/language-support) supported by Azure Translator Document Translation. Common values:

| Code | Language |
|---|---|
| `de` | German |
| `fr` | French |
| `es` | Spanish |
| `it` | Italian |
| `pt` | Portuguese |
| `nl` | Dutch |
| `ja` | Japanese |
| `zh-Hans` | Chinese Simplified |
| `zh-Hant` | Chinese Traditional |
| `ar` | Arabic |

**In `local.settings.json`** (local development):
```json
{
  "Values": {
    "Translation__TargetLanguage": "fr"
  }
}
```

**With `azd`** (Azure deployment), override the value before deploying:
```bash
azd env set TRANSLATION__TARGET_LANGUAGE fr
azd deploy
```

Or set it directly on the Function App after deployment:
```bash
az functionapp config appsettings set \
  --name <function-app-name> \
  --resource-group <rg-name> \
  --settings "Translation__TargetLanguage=fr"
```

> **Note:** The current implementation translates all documents to a **single** target language per run. If you need multi-language output, deploy separate Function Apps (one per target language) pointing to the same storage account.

---

## 📄 Supported document formats

Azure Translator Document Translation supports `.pdf`, `.docx`, `.pptx`, `.xlsx`, `.txt`, `.html`, `.md`, and [many more](https://learn.microsoft.com/en-us/azure/ai-services/translator/document-translation/overview#supported-document-and-glossary-formats).

---

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. `dotnet build` — ensure zero warnings
4. Submit a pull request

---

## 📜 License

[MIT](LICENSE)

