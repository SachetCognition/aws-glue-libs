// Phase 1 Pipelines Module
// Simple data movement operations replacing AWS Glue basic ETL jobs

@description('Name of the Data Factory')
param dataFactoryName string

// Reference to existing Data Factory
resource dataFactory 'Microsoft.DataFactory/factories@2018-06-01' existing = {
  name: dataFactoryName
}

// Simple Copy Pipeline: CSV from Blob to SQL Database
// Replaces: glueContext.create_dynamic_frame_from_catalog() -> write_dynamic_frame_from_options()
resource csvToSqlPipeline 'Microsoft.DataFactory/factories/pipelines@2018-06-01' = {
  parent: dataFactory
  name: 'CsvToSql_Pipeline'
  properties: {
    description: 'Copy CSV data from Blob Storage to SQL Database - replaces AWS Glue simple copy job'
    parameters: {
      sourceFileName: {
        type: 'string'
        defaultValue: 'data.csv'
      }
      sourceFolderPath: {
        type: 'string'
        defaultValue: 'input'
      }
      targetTableName: {
        type: 'string'
        defaultValue: 'staging_table'
      }
    }
    activities: [
      {
        name: 'CopyData'
        type: 'Copy'
        typeProperties: {
          source: {
            type: 'DelimitedTextSource'
            storeSettings: {
              type: 'AzureBlobStorageReadSettings'
              recursive: true
              enablePartitionDiscovery: false
            }
            formatSettings: {
              type: 'DelimitedTextReadSettings'
            }
          }
          sink: {
            type: 'AzureSqlSink'
            writeBehavior: 'insert'
            sqlWriterUseTableLock: false
            tableOption: 'autoCreate'
          }
          enableStaging: false
          translator: {
            type: 'TabularTranslator'
            typeConversion: true
            typeConversionSettings: {
              allowDataTruncation: true
              treatBooleanAsNumber: false
            }
          }
        }
        inputs: [
          {
            referenceName: 'CsvBlob_Dataset'
            type: 'DatasetReference'
            parameters: {
              fileName: {
                value: '@pipeline().parameters.sourceFileName'
                type: 'Expression'
              }
              folderPath: {
                value: '@pipeline().parameters.sourceFolderPath'
                type: 'Expression'
              }
            }
          }
        ]
        outputs: [
          {
            referenceName: 'SqlTable_Dataset'
            type: 'DatasetReference'
            parameters: {
              tableName: {
                value: '@pipeline().parameters.targetTableName'
                type: 'Expression'
              }
            }
          }
        ]
      }
    ]
  }
}

// JSON to Parquet Pipeline with basic field selection
// Replaces: DynamicFrame.select_fields() + write operations
resource jsonToParquetPipeline 'Microsoft.DataFactory/factories/pipelines@2018-06-01' = {
  parent: dataFactory
  name: 'JsonToParquet_Pipeline'
  properties: {
    description: 'Convert JSON to Parquet with field selection - replaces AWS Glue select_fields transformation'
    parameters: {
      sourceFileName: {
        type: 'string'
        defaultValue: 'data.json'
      }
      sourceFolderPath: {
        type: 'string'
        defaultValue: 'raw'
      }
      targetFileName: {
        type: 'string'
        defaultValue: 'processed_data.parquet'
      }
      targetFolderPath: {
        type: 'string'
        defaultValue: 'processed'
      }
    }
    activities: [
      {
        name: 'TransformAndCopy'
        type: 'Copy'
        typeProperties: {
          source: {
            type: 'JsonSource'
            storeSettings: {
              type: 'AzureBlobStorageReadSettings'
              recursive: true
            }
            formatSettings: {
              type: 'JsonReadSettings'
            }
          }
          sink: {
            type: 'ParquetSink'
            storeSettings: {
              type: 'AzureBlobFSWriteSettings'
            }
            formatSettings: {
              type: 'ParquetWriteSettings'
            }
          }
          enableStaging: false
          translator: {
            type: 'TabularTranslator'
            mappings: [
              {
                source: {
                  path: '$[\'id\']'
                }
                sink: {
                  name: 'id'
                  type: 'String'
                }
              }
              {
                source: {
                  path: '$[\'name\']'
                }
                sink: {
                  name: 'name'
                  type: 'String'
                }
              }
              {
                source: {
                  path: '$[\'timestamp\']'
                }
                sink: {
                  name: 'timestamp'
                  type: 'DateTime'
                }
              }
            ]
          }
        }
        inputs: [
          {
            referenceName: 'JsonBlob_Dataset'
            type: 'DatasetReference'
            parameters: {
              fileName: {
                value: '@pipeline().parameters.sourceFileName'
                type: 'Expression'
              }
              folderPath: {
                value: '@pipeline().parameters.sourceFolderPath'
                type: 'Expression'
              }
            }
          }
        ]
        outputs: [
          {
            referenceName: 'ParquetAdls_Dataset'
            type: 'DatasetReference'
            parameters: {
              fileName: {
                value: '@pipeline().parameters.targetFileName'
                type: 'Expression'
              }
              folderPath: {
                value: '@pipeline().parameters.targetFolderPath'
                type: 'Expression'
              }
            }
          }
        ]
      }
    ]
  }
}

// Database to Data Lake Pipeline
// Replaces: JDBC source -> S3 sink operations
resource databaseToDataLakePipeline 'Microsoft.DataFactory/factories/pipelines@2018-06-01' = {
  parent: dataFactory
  name: 'DatabaseToDataLake_Pipeline'
  properties: {
    description: 'Export database table to Data Lake - replaces AWS Glue JDBC to S3 operations'
    parameters: {
      sourceTableName: {
        type: 'string'
        defaultValue: 'source_table'
      }
      targetFolderPath: {
        type: 'string'
        defaultValue: 'exports'
      }
      targetFileName: {
        type: 'string'
        defaultValue: 'export.parquet'
      }
    }
    activities: [
      {
        name: 'ExportToDataLake'
        type: 'Copy'
        typeProperties: {
          source: {
            type: 'AzureSqlSource'
            queryTimeout: '02:00:00'
            partitionOption: 'None'
          }
          sink: {
            type: 'ParquetSink'
            storeSettings: {
              type: 'AzureBlobFSWriteSettings'
            }
            formatSettings: {
              type: 'ParquetWriteSettings'
            }
          }
          enableStaging: false
          parallelCopies: 4
        }
        inputs: [
          {
            referenceName: 'SqlTable_Dataset'
            type: 'DatasetReference'
            parameters: {
              tableName: {
                value: '@pipeline().parameters.sourceTableName'
                type: 'Expression'
              }
            }
          }
        ]
        outputs: [
          {
            referenceName: 'ParquetAdls_Dataset'
            type: 'DatasetReference'
            parameters: {
              fileName: {
                value: '@pipeline().parameters.targetFileName'
                type: 'Expression'
              }
              folderPath: {
                value: '@pipeline().parameters.targetFolderPath'
                type: 'Expression'
              }
            }
          }
        ]
      }
    ]
  }
}

// Output Pipeline names
output csvToSqlPipelineName string = csvToSqlPipeline.name
output jsonToParquetPipelineName string = jsonToParquetPipeline.name
output databaseToDataLakePipelineName string = databaseToDataLakePipeline.name
