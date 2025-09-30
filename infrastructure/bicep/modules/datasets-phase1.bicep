// Phase 1 Datasets Module
// Defines data structures for simple data movement operations

@description('Name of the Data Factory')
param dataFactoryName string

// Reference to existing Data Factory
resource dataFactory 'Microsoft.DataFactory/factories@2018-06-01' existing = {
  name: dataFactoryName
}

// CSV Dataset for Blob Storage (replaces S3 CSV files)
resource csvBlobDataset 'Microsoft.DataFactory/factories/datasets@2018-06-01' = {
  parent: dataFactory
  name: 'CsvBlob_Dataset'
  properties: {
    type: 'DelimitedText'
    linkedServiceName: {
      referenceName: 'AzureBlobStorage_LinkedService'
      type: 'LinkedServiceReference'
    }
    typeProperties: {
      location: {
        type: 'AzureBlobStorageLocation'
        container: 'raw-data'
        fileName: {
          value: '@dataset().fileName'
          type: 'Expression'
        }
        folderPath: {
          value: '@dataset().folderPath'
          type: 'Expression'
        }
      }
      columnDelimiter: ','
      rowDelimiter: '\n'
      firstRowAsHeader: true
      quoteChar: '"'
      escapeChar: '\\'
    }
    parameters: {
      fileName: {
        type: 'string'
      }
      folderPath: {
        type: 'string'
      }
    }
    schema: []
  }
}

// JSON Dataset for Blob Storage (replaces S3 JSON files)
resource jsonBlobDataset 'Microsoft.DataFactory/factories/datasets@2018-06-01' = {
  parent: dataFactory
  name: 'JsonBlob_Dataset'
  properties: {
    type: 'Json'
    linkedServiceName: {
      referenceName: 'AzureBlobStorage_LinkedService'
      type: 'LinkedServiceReference'
    }
    typeProperties: {
      location: {
        type: 'AzureBlobStorageLocation'
        container: 'raw-data'
        fileName: {
          value: '@dataset().fileName'
          type: 'Expression'
        }
        folderPath: {
          value: '@dataset().folderPath'
          type: 'Expression'
        }
      }
    }
    parameters: {
      fileName: {
        type: 'string'
      }
      folderPath: {
        type: 'string'
      }
    }
    schema: {}
  }
}

// Parquet Dataset for ADLS Gen2 (replaces S3 Parquet files)
resource parquetAdlsDataset 'Microsoft.DataFactory/factories/datasets@2018-06-01' = {
  parent: dataFactory
  name: 'ParquetAdls_Dataset'
  properties: {
    type: 'Parquet'
    linkedServiceName: {
      referenceName: 'AzureDataLakeStorageGen2_LinkedService'
      type: 'LinkedServiceReference'
    }
    typeProperties: {
      location: {
        type: 'AzureBlobFSLocation'
        fileSystem: 'processed-data'
        fileName: {
          value: '@dataset().fileName'
          type: 'Expression'
        }
        folderPath: {
          value: '@dataset().folderPath'
          type: 'Expression'
        }
      }
      compressionCodec: 'snappy'
    }
    parameters: {
      fileName: {
        type: 'string'
      }
      folderPath: {
        type: 'string'
      }
    }
    schema: []
  }
}

// Azure SQL Database Table Dataset (replaces JDBC connections)
resource sqlTableDataset 'Microsoft.DataFactory/factories/datasets@2018-06-01' = {
  parent: dataFactory
  name: 'SqlTable_Dataset'
  properties: {
    type: 'AzureSqlTable'
    linkedServiceName: {
      referenceName: 'AzureSqlDatabase_LinkedService'
      type: 'LinkedServiceReference'
    }
    typeProperties: {
      schema: {
        value: '@dataset().schemaName'
        type: 'Expression'
      }
      table: {
        value: '@dataset().tableName'
        type: 'Expression'
      }
    }
    parameters: {
      schemaName: {
        type: 'string'
        defaultValue: 'dbo'
      }
      tableName: {
        type: 'string'
      }
    }
    schema: []
  }
}

// Azure Synapse Analytics Table Dataset (replaces Redshift)
resource synapseTableDataset 'Microsoft.DataFactory/factories/datasets@2018-06-01' = {
  parent: dataFactory
  name: 'SynapseTable_Dataset'
  properties: {
    type: 'AzureSqlDWTable'
    linkedServiceName: {
      referenceName: 'AzureSynapseAnalytics_LinkedService'
      type: 'LinkedServiceReference'
    }
    typeProperties: {
      schema: {
        value: '@dataset().schemaName'
        type: 'Expression'
      }
      table: {
        value: '@dataset().tableName'
        type: 'Expression'
      }
    }
    parameters: {
      schemaName: {
        type: 'string'
        defaultValue: 'dbo'
      }
      tableName: {
        type: 'string'
      }
    }
    schema: []
  }
}

// Azure Cosmos DB Collection Dataset (replaces DynamoDB)
resource cosmosDbDataset 'Microsoft.DataFactory/factories/datasets@2018-06-01' = {
  parent: dataFactory
  name: 'CosmosDbCollection_Dataset'
  properties: {
    type: 'CosmosDbSqlApiCollection'
    linkedServiceName: {
      referenceName: 'AzureCosmosDb_LinkedService'
      type: 'LinkedServiceReference'
    }
    typeProperties: {
      collectionName: {
        value: '@dataset().collectionName'
        type: 'Expression'
      }
    }
    parameters: {
      collectionName: {
        type: 'string'
      }
    }
    schema: {}
  }
}

// Output Dataset names
output csvBlobDatasetName string = csvBlobDataset.name
output jsonBlobDatasetName string = jsonBlobDataset.name
output parquetAdlsDatasetName string = parquetAdlsDataset.name
output sqlTableDatasetName string = sqlTableDataset.name
output synapseTableDatasetName string = synapseTableDataset.name
output cosmosDbDatasetName string = cosmosDbDataset.name
