// Copyright (c) Microsoft Corporation.
// Licensed under the MIT License.
// 
// This solution is provided for testing, learning, and evaluation purposes only.
// It is not intended for production use. Microsoft provides no support or guarantees.
// Use at your own risk.
targetScope = 'resourceGroup'

@description('Principal ID to assign roles to')
param principalId string

@description('User Principal ID to assign roles to')
param userPrincipalId string = ''

@description('Foundry Project Principal ID for ACR pull operations (Hosted Agents)')
param foundryProjectPrincipalId string = ''

@description('Foundry Account (hub) Principal ID — the system-assigned identity of the Foundry AIServices account. Required because DefaultAzureCredential in the hosted agent container may resolve to this account-level identity instead of the project-level identity.')
param foundryAccountPrincipalId string = ''

@description('AI Search service name (for role assignment to call Foundry/OpenAI services)')
param aiSearchIdentityPrincipalId string = ''

@description('Container Registry name')
param containerRegistryName string = ''

@description('Key Vault name')
param keyVaultName string

@description('Foundry (Cognitive Services) account name for AI Search to call OpenAI services')
param foundryName string

@description('AI Search service name for role assignment to read index metadata')
param aiSearchName string

@description('CosmosDB account name for role assignment')
param cosmosDbAccountName string = ''

@description('Document Intelligence service name for role assignment')
param documentIntelligenceName string

@description('Storage Account name for role assignment')
param storageAccountName string

// Role definition IDs for built-in Azure RBAC roles
var acrPullRoleId = '7f951dda-4ed3-4680-a7ca-43fe172d538d' // AcrPull
var keyVaultSecretsUserRoleId = '4633458b-17de-408a-b874-0445c86b69e6' // Key Vault Secrets User
var cosmosDbDataContributorRoleId = 'b24988ac-6180-42a0-ab88-20f7382dd24c' // Cosmos DB Built-in Data Contributor
var cosmosDbAccountReaderRoleId = 'fbdf93bf-df7d-467e-a4d2-9458aa1360c8' // Cosmos DB Account Reader Role
var cognitiveServicesUserRoleId = 'a97b65f3-24c7-4388-baec-2e87135dc908' // Cognitive Services User
var storageBlobDataContributorRoleId = 'ba92f5b4-2d11-453d-a403-e96b0029c9fe' // Storage Blob Data Contributor
var storageQueueDataContributorRoleId = '974c5e8b-45b9-4653-ba55-5f855dd0fb88' // Storage Queue Data Contributor
var storageTableDataContributorRoleId = '0a9a7e1f-b9d0-4cc4-a60d-0319b160aaa3' // Storage Table Data Contributor
var storageFileDataSMBShareContributorRoleId = '0c867c2a-1d8c-454a-a3db-ab2ea1bdc8bb' // Storage File Data SMB Share Contributor
var azureAIUserRoleId = '53ca6127-db72-4b80-b1b0-d745d6d5456d' // Azure AI User
var cognitiveServicesOpenAIUserRoleId = '5e0bd9bd-7b93-4f28-af87-19fc36ad61bd' // Cognitive Services OpenAI User

// ACR Pull role assignment
resource containerRegistry 'Microsoft.ContainerRegistry/registries@2023-07-01' existing = if (!empty(containerRegistryName)) {
  name: containerRegistryName
}

resource acrPullRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(containerRegistryName)) {
  name: guid(containerRegistry.id, principalId, acrPullRoleId)
  scope: containerRegistry
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', acrPullRoleId)
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}

// ACR Pull role assignment for Foundry Project (Hosted Agents)
resource acrPullRoleAssignmentFoundryProject 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(containerRegistryName) && !empty(foundryProjectPrincipalId)) {
  name: guid(containerRegistry.id, foundryProjectPrincipalId, acrPullRoleId)
  scope: containerRegistry
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', acrPullRoleId)
    principalId: foundryProjectPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// Key Vault Secrets User role assignment
resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' existing = if (!empty(keyVaultName)) {
  name: keyVaultName
}
resource keyVaultSecretsUserRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(keyVaultName)) {
  name: guid(keyVault.id, principalId, keyVaultSecretsUserRoleId)
  scope: keyVault
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', keyVaultSecretsUserRoleId)
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}

// Key Vault Secrets User role assignment for User
resource keyVaultSecretsUserRoleAssignmentUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(keyVaultName) && !empty(userPrincipalId)) {
  name: guid(keyVault.id, userPrincipalId, keyVaultSecretsUserRoleId)
  scope: keyVault
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', keyVaultSecretsUserRoleId)
    principalId: userPrincipalId
    principalType: 'User'
  }
}

// CosmosDB Data Contributor role assignment
resource cosmosDbAccount 'Microsoft.DocumentDB/databaseAccounts@2023-04-15' existing = if (!empty(cosmosDbAccountName)) {
  name: cosmosDbAccountName
}

resource cosmosDbDataContributorRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(cosmosDbAccountName)) {
  name: guid(cosmosDbAccount.id, principalId, cosmosDbDataContributorRoleId)
  scope: cosmosDbAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', cosmosDbDataContributorRoleId)
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}

// CosmosDB Account Reader role assignment (for reading metadata)
resource cosmosDbAccountReaderRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(cosmosDbAccountName)) {
  name: guid(cosmosDbAccount.id, principalId, cosmosDbAccountReaderRoleId)
  scope: cosmosDbAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', cosmosDbAccountReaderRoleId)
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}

// Document Intelligence Cognitive Services User role assignment
resource documentIntelligenceAccount 'Microsoft.CognitiveServices/accounts@2023-05-01' existing = if (!empty(documentIntelligenceName)) {
  name: documentIntelligenceName
}

resource documentIntelligenceUserRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(documentIntelligenceName)) {
  name: guid(documentIntelligenceAccount.id, principalId, cognitiveServicesUserRoleId)
  scope: documentIntelligenceAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', cognitiveServicesUserRoleId)
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}

// Document Intelligence Cognitive Services User role assignment for User
resource documentIntelligenceUserRoleAssignmentUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(documentIntelligenceName) && !empty(userPrincipalId)) {
  name: guid(documentIntelligenceAccount.id, userPrincipalId, cognitiveServicesUserRoleId)
  scope: documentIntelligenceAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', cognitiveServicesUserRoleId)
    principalId: userPrincipalId
    principalType: 'User'
  }
}

// Storage Account Blob Data Contributor role assignment
resource storageAccount 'Microsoft.Storage/storageAccounts@2023-01-01' existing = if (!empty(storageAccountName)) {
  name: storageAccountName
}

resource storageBlobDataContributorRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(storageAccountName)) {
  name: guid(storageAccount.id, principalId, storageBlobDataContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageBlobDataContributorRoleId)
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}

// Storage Account Blob Data Contributor role assignment for User
resource storageBlobDataContributorRoleAssignmentUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(storageAccountName) && !empty(userPrincipalId)) {
  name: guid(storageAccount.id, userPrincipalId, storageBlobDataContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageBlobDataContributorRoleId)
    principalId: userPrincipalId
    principalType: 'User'
  }
}

// Storage Account Queue Data Contributor role assignment
resource storageQueueDataContributorRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(storageAccountName)) {
  name: guid(storageAccount.id, principalId, storageQueueDataContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageQueueDataContributorRoleId)
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}

// Storage Account Queue Data Contributor role assignment for User
resource storageQueueDataContributorRoleAssignmentUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(storageAccountName) && !empty(userPrincipalId)) {
  name: guid(storageAccount.id, userPrincipalId, storageQueueDataContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageQueueDataContributorRoleId)
    principalId: userPrincipalId
    principalType: 'User'
  }
}

// Storage Account Table Data Contributor role assignment
resource storageTableDataContributorRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(storageAccountName)) {
  name: guid(storageAccount.id, principalId, storageTableDataContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageTableDataContributorRoleId)
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}

// Storage Account Table Data Contributor role assignment for User
resource storageTableDataContributorRoleAssignmentUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(storageAccountName) && !empty(userPrincipalId)) {
  name: guid(storageAccount.id, userPrincipalId, storageTableDataContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageTableDataContributorRoleId)
    principalId: userPrincipalId
    principalType: 'User'
  }
}

// Storage File Data SMB Share Contributor role assignment (for Azure File Share managed identity access)
resource storageFileDataSMBShareContributorRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(storageAccountName)) {
  name: guid(storageAccount.id, principalId, storageFileDataSMBShareContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageFileDataSMBShareContributorRoleId)
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}

// Storage File Data SMB Share Contributor role assignment for User
resource storageFileDataSMBShareContributorRoleAssignmentUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(storageAccountName) && !empty(userPrincipalId)) {
  name: guid(storageAccount.id, userPrincipalId, storageFileDataSMBShareContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageFileDataSMBShareContributorRoleId)
    principalId: userPrincipalId
    principalType: 'User'
  }
}

// Foundry (Cognitive Services) Azure AI User role assignment
resource foundryAccount 'Microsoft.CognitiveServices/accounts@2023-05-01' existing = if (!empty(foundryName)) {
  name: foundryName
}

resource foundryAzureAIUserRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(foundryName)) {
  name: guid(foundryAccount.id, principalId, azureAIUserRoleId)
  scope: foundryAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', azureAIUserRoleId)
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}

// Foundry (Cognitive Services) Azure AI User role assignment for User
resource foundryAzureAIUserRoleAssignmentUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(foundryName) && !empty(userPrincipalId)) {
  name: guid(foundryAccount.id, userPrincipalId, azureAIUserRoleId)
  scope: foundryAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', azureAIUserRoleId)
    principalId: userPrincipalId
    principalType: 'User'
  }
}

// AI Search to Foundry Cognitive Services User role assignment (for embeddings and OpenAI calls)
resource aiSearchToFoundryRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(foundryName) && !empty(aiSearchIdentityPrincipalId)) {
  name: guid(foundryAccount.id, aiSearchIdentityPrincipalId, cognitiveServicesUserRoleId)
  scope: foundryAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', cognitiveServicesUserRoleId)
    principalId: aiSearchIdentityPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// AI Search to Foundry Cognitive Services OpenAI User role assignment (required for embeddings and inference calls to Azure OpenAI)
resource aiSearchToFoundryCogServicesOpenAIUserRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(foundryName) && !empty(aiSearchIdentityPrincipalId)) {
  name: guid(foundryAccount.id, aiSearchIdentityPrincipalId, cognitiveServicesOpenAIUserRoleId)
  scope: foundryAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', cognitiveServicesOpenAIUserRoleId)
    principalId: aiSearchIdentityPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// AI Search system-assigned identity — Storage Blob Data Contributor (required to read source documents when indexing)
resource aiSearchStorageBlobDataContributorRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(storageAccountName) && !empty(aiSearchIdentityPrincipalId)) {
  name: guid(storageAccount.id, aiSearchIdentityPrincipalId, storageBlobDataContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageBlobDataContributorRoleId)
    principalId: aiSearchIdentityPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// Managed identity to AISearch service to create index or read and search data in AI Search :
resource aiSearchService 'Microsoft.Search/searchServices@2025-05-01' existing = {
  name: aiSearchName
}

var searchIndexDataContributor = '8ebe5a00-799e-43f5-93ac-243d3dce84a7' // Search Index Data Contributor
var searchIndexDataReader = '1407120a-92aa-4202-b7e9-c0e197c71c8f' // Search Index Data Reader
resource aiSearchToAISearchRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(aiSearchIdentityPrincipalId)) {
  name: guid(subscription().id, principalId, searchIndexDataContributor)
  scope: aiSearchService
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchIndexDataContributor)
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}

// Search Index Data Reader role assignment for managed identity (required to retrieve from knowledge bases via KnowledgeBaseRetrievalClient / MCP endpoint)
resource aiSearchDataReaderRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(aiSearchIdentityPrincipalId)) {
  name: guid(subscription().id, principalId, searchIndexDataReader)
  scope: aiSearchService
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchIndexDataReader)
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}

// AI Search Index Data Contributor role assignment for User
resource aiSearchIndexDataContributorRoleAssignmentUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(userPrincipalId)) {
  name: guid(subscription().id, userPrincipalId, searchIndexDataContributor)
  scope: aiSearchService
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchIndexDataContributor)
    principalId: userPrincipalId
    principalType: 'User'
  }
}

// Search Index Data Reader role assignment for User (for knowledge base retrieval)
resource aiSearchDataReaderRoleAssignmentUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(userPrincipalId)) {
  name: guid(subscription().id, userPrincipalId, searchIndexDataReader)
  scope: aiSearchService
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchIndexDataReader)
    principalId: userPrincipalId
    principalType: 'User'
  }
}

var searchServiceContributor = '7ca78c08-252a-4471-8644-bb5ff32d4ba0' // Search Service Contributor role name
resource aiSearchServiceContributorRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(aiSearchIdentityPrincipalId)) {
  name: guid(subscription().id, principalId, searchServiceContributor)
  scope: aiSearchService
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchServiceContributor)
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}

// AI Search Service Contributor role assignment for User
resource aiSearchServiceContributorRoleAssignmentUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(userPrincipalId)) {
  name: guid(subscription().id, userPrincipalId, searchServiceContributor)
  scope: aiSearchService
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchServiceContributor)
    principalId: userPrincipalId
    principalType: 'User'
  }
}

// ============================================
// FOUNDRY PROJECT IDENTITY ROLE ASSIGNMENTS
// ============================================
// All the same permissions as the managed identity (principalId) for the Foundry Project

// Key Vault Secrets User role assignment for Foundry Project
resource keyVaultSecretsUserRoleAssignmentFoundryProject 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(keyVaultName) && !empty(foundryProjectPrincipalId)) {
  name: guid(keyVault.id, foundryProjectPrincipalId, keyVaultSecretsUserRoleId)
  scope: keyVault
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', keyVaultSecretsUserRoleId)
    principalId: foundryProjectPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// CosmosDB Data Contributor role assignment for Foundry Project
resource cosmosDbDataContributorRoleAssignmentFoundryProject 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(cosmosDbAccountName) && !empty(foundryProjectPrincipalId)) {
  name: guid(cosmosDbAccount.id, foundryProjectPrincipalId, cosmosDbDataContributorRoleId)
  scope: cosmosDbAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', cosmosDbDataContributorRoleId)
    principalId: foundryProjectPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// CosmosDB Account Reader role assignment for Foundry Project
resource cosmosDbAccountReaderRoleAssignmentFoundryProject 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(cosmosDbAccountName) && !empty(foundryProjectPrincipalId)) {
  name: guid(cosmosDbAccount.id, foundryProjectPrincipalId, cosmosDbAccountReaderRoleId)
  scope: cosmosDbAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', cosmosDbAccountReaderRoleId)
    principalId: foundryProjectPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// Document Intelligence Cognitive Services User role assignment for Foundry Project
resource documentIntelligenceUserRoleAssignmentFoundryProject 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(documentIntelligenceName) && !empty(foundryProjectPrincipalId)) {
  name: guid(documentIntelligenceAccount.id, foundryProjectPrincipalId, cognitiveServicesUserRoleId)
  scope: documentIntelligenceAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', cognitiveServicesUserRoleId)
    principalId: foundryProjectPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// Storage Account Blob Data Contributor role assignment for Foundry Project
resource storageBlobDataContributorRoleAssignmentFoundryProject 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(storageAccountName) && !empty(foundryProjectPrincipalId)) {
  name: guid(storageAccount.id, foundryProjectPrincipalId, storageBlobDataContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageBlobDataContributorRoleId)
    principalId: foundryProjectPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// Storage Account Queue Data Contributor role assignment for Foundry Project
resource storageQueueDataContributorRoleAssignmentFoundryProject 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(storageAccountName) && !empty(foundryProjectPrincipalId)) {
  name: guid(storageAccount.id, foundryProjectPrincipalId, storageQueueDataContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageQueueDataContributorRoleId)
    principalId: foundryProjectPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// Storage Account Table Data Contributor role assignment for Foundry Project
resource storageTableDataContributorRoleAssignmentFoundryProject 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(storageAccountName) && !empty(foundryProjectPrincipalId)) {
  name: guid(storageAccount.id, foundryProjectPrincipalId, storageTableDataContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageTableDataContributorRoleId)
    principalId: foundryProjectPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// Storage File Data SMB Share Contributor role assignment for Foundry Project
resource storageFileDataSMBShareContributorRoleAssignmentFoundryProject 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(storageAccountName) && !empty(foundryProjectPrincipalId)) {
  name: guid(storageAccount.id, foundryProjectPrincipalId, storageFileDataSMBShareContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageFileDataSMBShareContributorRoleId)
    principalId: foundryProjectPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// Foundry (Cognitive Services) Azure AI User role assignment for Foundry Project
resource foundryAzureAIUserRoleAssignmentFoundryProject 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(foundryName) && !empty(foundryProjectPrincipalId)) {
  name: guid(foundryAccount.id, foundryProjectPrincipalId, azureAIUserRoleId)
  scope: foundryAccount
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', azureAIUserRoleId)
    principalId: foundryProjectPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// AI Search Index Data Contributor role assignment for Foundry Project
resource aiSearchIndexDataContributorRoleAssignmentFoundryProject 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(foundryProjectPrincipalId)) {
  name: guid(subscription().id, foundryProjectPrincipalId, searchIndexDataContributor)
  scope: aiSearchService
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchIndexDataContributor)
    principalId: foundryProjectPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// Search Index Data Reader role assignment for Foundry Project (required to retrieve from knowledge bases via KnowledgeBaseRetrievalClient / MCP endpoint)
resource aiSearchDataReaderRoleAssignmentFoundryProject 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(foundryProjectPrincipalId)) {
  name: guid(subscription().id, foundryProjectPrincipalId, searchIndexDataReader)
  scope: aiSearchService
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchIndexDataReader)
    principalId: foundryProjectPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// AI Search Service Contributor role assignment for Foundry Project
resource aiSearchServiceContributorRoleAssignmentFoundryProject 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(foundryProjectPrincipalId)) {
  name: guid(subscription().id, foundryProjectPrincipalId, searchServiceContributor)
  scope: aiSearchService
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchServiceContributor)
    principalId: foundryProjectPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// ============================================
// FOUNDRY ACCOUNT (HUB) IDENTITY ROLE ASSIGNMENTS
// ============================================
// The Foundry AIServices hub has its own system-assigned identity, separate from the
// Foundry Project identity. In some hosting configurations DefaultAzureCredential inside
// the hosted agent container resolves to this account-level identity rather than the
// project identity. All three AI Search roles are granted here to cover that code path.

// Search Index Data Contributor role assignment for Foundry Account identity
resource aiSearchIndexDataContributorRoleAssignmentFoundryAccount 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(foundryAccountPrincipalId)) {
  name: guid(subscription().id, foundryAccountPrincipalId, searchIndexDataContributor)
  scope: aiSearchService
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchIndexDataContributor)
    principalId: foundryAccountPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// Search Index Data Reader role assignment for Foundry Account identity
resource aiSearchDataReaderRoleAssignmentFoundryAccount 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(foundryAccountPrincipalId)) {
  name: guid(subscription().id, foundryAccountPrincipalId, searchIndexDataReader)
  scope: aiSearchService
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchIndexDataReader)
    principalId: foundryAccountPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// Search Service Contributor role assignment for Foundry Account identity
resource aiSearchServiceContributorRoleAssignmentFoundryAccount 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(foundryAccountPrincipalId)) {
  name: guid(subscription().id, foundryAccountPrincipalId, searchServiceContributor)
  scope: aiSearchService
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchServiceContributor)
    principalId: foundryAccountPrincipalId
    principalType: 'ServicePrincipal'
  }
}


output acrPullRoleAssignmentId string = !empty(containerRegistryName) ? acrPullRoleAssignment.id : ''
output keyVaultSecretsUserRoleAssignmentId string = !empty(keyVaultName) ? keyVaultSecretsUserRoleAssignment.id : ''
output cosmosDbDataContributorRoleAssignmentId string = !empty(cosmosDbAccountName) ? cosmosDbDataContributorRoleAssignment.id : ''
output cosmosDbAccountReaderRoleAssignmentId string = !empty(cosmosDbAccountName) ? cosmosDbAccountReaderRoleAssignment.id : ''
output documentIntelligenceUserRoleAssignmentId string = !empty(documentIntelligenceName) ? documentIntelligenceUserRoleAssignment.id : ''
output storageBlobDataContributorRoleAssignmentId string = !empty(storageAccountName) ? storageBlobDataContributorRoleAssignment.id : ''
output storageQueueDataContributorRoleAssignmentId string = !empty(storageAccountName) ? storageQueueDataContributorRoleAssignment.id : ''
output storageTableDataContributorRoleAssignmentId string = !empty(storageAccountName) ? storageTableDataContributorRoleAssignment.id : ''
output storageFileDataSMBShareContributorRoleAssignmentId string = !empty(storageAccountName) ? storageFileDataSMBShareContributorRoleAssignment.id : ''
output foundryAzureAIUserRoleAssignmentId string = !empty(foundryName) ? foundryAzureAIUserRoleAssignment.id : ''
output aiSearchToFoundryRoleAssignmentId string = (!empty(foundryName) && !empty(aiSearchIdentityPrincipalId)) ? aiSearchToFoundryRoleAssignment.id : ''
output aiSearchToFoundryCogServicesOpenAIUserRoleAssignmentId string = (!empty(foundryName) && !empty(aiSearchIdentityPrincipalId)) ? aiSearchToFoundryCogServicesOpenAIUserRoleAssignment.id : ''
output aiSearchStorageBlobDataContributorRoleAssignmentId string = (!empty(storageAccountName) && !empty(aiSearchIdentityPrincipalId)) ? aiSearchStorageBlobDataContributorRoleAssignment.id : ''
