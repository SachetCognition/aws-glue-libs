// Phase 1 Linked Services Module
// Replaces AWS Glue connection configurations

@description('Name of the Data Factory')
param dataFactoryName string

@description('Name of the Storage Account')
param storageAccountName string

@description('Name of the Key Vault')
param keyVaultName string

// Reference to existing resources
resource dataFactory 'Microsoft.DataFactory/factories@2018-06-01' existing = {
  name: dataFactoryName
}

resource storageAccount 'Microsoft.Storage/storageAccounts@2023-01-01' existing = {
  name: storageAccountName
}

resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' existing = {
  name: keyVaultName
}

// Azure Blob Storage Linked Service (replaces S3 connections)
resource blobStorageLinkedService 'Microsoft.DataFactory/factories/linkedServices@2018-06-01' = {
  parent: dataFactory
  name: 'AzureBlobStorage_LinkedService'
  properties: {
    type: 'AzureBlobStorage'
    typeProperties: {
      connectionString: 'DefaultEndpointsProtocol=https;AccountName=${storageAccount.name};AccountKey=${storageAccount.listKeys().keys[0].value};EndpointSuffix=core.windows.net'
    }
    connectVia: {
      referenceName: 'AzureIntegrationRuntime'
      type: 'IntegrationRuntimeReference'
    }
  }
}

// Azure Data Lake Storage Gen2 Linked Service (alternative to Blob Storage)
resource adlsGen2LinkedService 'Microsoft.DataFactory/factories/linkedServices@2018-06-01' = {
  parent: dataFactory
  name: 'AzureDataLakeStorageGen2_LinkedService'
  properties: {
    type: 'AzureBlobFS'
    typeProperties: {
      url: storageAccount.properties.primaryEndpoints.dfs
      accountKey: storageAccount.listKeys().keys[0].value
    }
    connectVia: {
      referenceName: 'AzureIntegrationRuntime'
      type: 'IntegrationRuntimeReference'
    }
  }
}

// Azure SQL Database Linked Service (replaces JDBC connections)
resource sqlDatabaseLinkedService 'Microsoft.DataFactory/factories/linkedServices@2018-06-01' = {
  parent: dataFactory
  name: 'AzureSqlDatabase_LinkedService'
  properties: {
    type: 'AzureSqlDatabase'
    typeProperties: {
      connectionString: {
        type: 'AzureKeyVaultSecret'
        store: {
          referenceName: 'AzureKeyVault_LinkedService'
          type: 'LinkedServiceReference'
        }
        secretName: 'sql-connection-string'
      }
    }
    connectVia: {
      referenceName: 'AzureIntegrationRuntime'
      type: 'IntegrationRuntimeReference'
    }
  }
}

// Azure Key Vault Linked Service (for secrets management)
resource keyVaultLinkedService 'Microsoft.DataFactory/factories/linkedServices@2018-06-01' = {
  parent: dataFactory
  name: 'AzureKeyVault_LinkedService'
  properties: {
    type: 'AzureKeyVault'
    typeProperties: {
      baseUrl: keyVault.properties.vaultUri
    }
  }
}

// Azure Synapse Analytics Linked Service (replaces Redshift)
resource synapseLinkedService 'Microsoft.DataFactory/factories/linkedServices@2018-06-01' = {
  parent: dataFactory
  name: 'AzureSynapseAnalytics_LinkedService'
  properties: {
    type: 'AzureSqlDW'
    typeProperties: {
      connectionString: {
        type: 'AzureKeyVaultSecret'
        store: {
          referenceName: 'AzureKeyVault_LinkedService'
          type: 'LinkedServiceReference'
        }
        secretName: 'synapse-connection-string'
      }
    }
    connectVia: {
      referenceName: 'AzureIntegrationRuntime'
      type: 'IntegrationRuntimeReference'
    }
  }
}

// Azure Cosmos DB Linked Service (replaces DynamoDB)
resource cosmosDbLinkedService 'Microsoft.DataFactory/factories/linkedServices@2018-06-01' = {
  parent: dataFactory
  name: 'AzureCosmosDb_LinkedService'
  properties: {
    type: 'CosmosDb'
    typeProperties: {
      connectionString: {
        type: 'AzureKeyVaultSecret'
        store: {
          referenceName: 'AzureKeyVault_LinkedService'
          type: 'LinkedServiceReference'
        }
        secretName: 'cosmosdb-connection-string'
      }
    }
    connectVia: {
      referenceName: 'AzureIntegrationRuntime'
      type: 'IntegrationRuntimeReference'
    }
  }
}

// Output Linked Service names
output blobStorageLinkedServiceName string = blobStorageLinkedService.name
output adlsGen2LinkedServiceName string = adlsGen2LinkedService.name
output sqlDatabaseLinkedServiceName string = sqlDatabaseLinkedService.name
output keyVaultLinkedServiceName string = keyVaultLinkedService.name
output synapseLinkedServiceName string = synapseLinkedService.name
output cosmosDbLinkedServiceName string = cosmosDbLinkedService.name
