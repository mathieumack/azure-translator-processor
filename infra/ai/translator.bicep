// infra/ai/translator.bicep
// Provisions an Azure Cognitive Services Translator resource (TextTranslation kind).
// A system-assigned managed identity is enabled so the Translator service can access
// the storage account directly without SAS tokens.

@description('Name of the Translator Cognitive Services account.')
param name string

@description('Azure region for the Translator resource.')
param location string = resourceGroup().location

@description('Resource tags.')
param tags object = {}

@description('Custom subdomain name — required for Managed Identity authentication.')
param customSubDomainName string

@description('Pricing SKU. S1 is required for Document Translation with Managed Identity.')
@allowed(['S1', 'S2', 'S3', 'S4'])
param skuName string = 'S1'

// ─── Translator Cognitive Services Account ────────────────────────────────────
resource translator 'Microsoft.CognitiveServices/accounts@2023-05-01' = {
  name: name
  location: location
  tags: tags
  kind: 'TextTranslation'
  sku: {
    name: skuName
  }
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    customSubDomainName: customSubDomainName
    publicNetworkAccess: 'Enabled'
    networkAcls: {
      defaultAction: 'Allow'
    }
  }
}

// ─── Outputs ──────────────────────────────────────────────────────────────────
@description('HTTPS endpoint for the Translator resource (custom subdomain).')
output endpoint string = 'https://${customSubDomainName}.cognitiveservices.azure.com/'

@description('Resource name of the Translator account.')
output name string = translator.name

@description('Resource ID of the Translator account.')
output resourceId string = translator.id

@description('Principal ID of the Translator system-assigned managed identity.')
output systemMiPrincipalId string = translator.identity.principalId
