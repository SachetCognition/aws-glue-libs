// Phase 2 Data Flows Module
// Standard transformations replacing AWS Glue transform operations

@description('Name of the Data Factory')
param dataFactoryName string

// Reference to existing Data Factory
resource dataFactory 'Microsoft.DataFactory/factories@2018-06-01' existing = {
  name: dataFactoryName
}

// Data Flow for ApplyMapping transformation
// Replaces: ApplyMapping.apply(frame, mappings=[...])
resource applyMappingDataFlow 'Microsoft.DataFactory/factories/dataflows@2018-06-01' = {
  parent: dataFactory
  name: 'ApplyMapping_DataFlow'
  properties: {
    type: 'MappingDataFlow'
    typeProperties: {
      sources: [
        {
          name: 'source1'
          dataset: {
            referenceName: 'CsvBlob_Dataset'
            type: 'DatasetReference'
          }
        }
      ]
      sinks: [
        {
          name: 'sink1'
          dataset: {
            referenceName: 'ParquetAdls_Dataset'
            type: 'DatasetReference'
          }
        }
      ]
      transformations: [
        {
          name: 'select1'
          type: 'Select'
          typeProperties: {
            selectMappings: [
              {
                input: 'old_column_name'
                output: 'new_column_name'
                type: 'string'
              }
              {
                input: 'price'
                output: 'price_decimal'
                type: 'decimal'
              }
              {
                input: 'date_string'
                output: 'date_parsed'
                type: 'timestamp'
              }
            ]
          }
        }
        {
          name: 'derivedColumn1'
          type: 'DerivedColumn'
          typeProperties: {
            columns: [
              {
                name: 'calculated_field'
                expression: 'price_decimal * 1.1'
                type: 'decimal'
              }
              {
                name: 'formatted_date'
                expression: 'toString(date_parsed, \'yyyy-MM-dd\')'
                type: 'string'
              }
            ]
          }
        }
      ]
      script: 'source(output(\n\told_column_name as string,\n\tprice as string,\n\tdate_string as string\n),\nallowSchemaDrift: true,\nvalidateSchema: false) ~> source1\nsource1 select(mapColumn(\n\tnew_column_name = old_column_name,\n\tprice_decimal = toDecimal(price),\n\tdate_parsed = toTimestamp(date_string)\n)) ~> select1\nselect1 derive(calculated_field = price_decimal * 1.1,\n\tformatted_date = toString(date_parsed, \'yyyy-MM-dd\')) ~> derivedColumn1\nderivedColumn1 sink(allowSchemaDrift: true,\nvalidateSchema: false,\npartitionFileNames:[\'transformed_data.parquet\'],\npartitionBy(\'hash\', 1)) ~> sink1'
    }
  }
}

// Data Flow for ResolveChoice transformation
// Replaces: ResolveChoice.apply(frame, choice="", transformation_ctx="")
resource resolveChoiceDataFlow 'Microsoft.DataFactory/factories/dataflows@2018-06-01' = {
  parent: dataFactory
  name: 'ResolveChoice_DataFlow'
  properties: {
    type: 'MappingDataFlow'
    typeProperties: {
      sources: [
        {
          name: 'source1'
          dataset: {
            referenceName: 'JsonBlob_Dataset'
            type: 'DatasetReference'
          }
        }
      ]
      sinks: [
        {
          name: 'sink1'
          dataset: {
            referenceName: 'ParquetAdls_Dataset'
            type: 'DatasetReference'
          }
        }
      ]
      transformations: [
        {
          name: 'conditionalSplit1'
          type: 'ConditionalSplit'
          typeProperties: {
            conditions: [
              {
                name: 'numericValues'
                expression: 'isNull(toInteger(mixed_field)) == false()'
              }
              {
                name: 'stringValues'
                expression: 'isNull(toInteger(mixed_field)) == true()'
              }
            ]
            defaultStreamName: 'errorRecords'
          }
        }
        {
          name: 'deriveNumeric'
          type: 'DerivedColumn'
          typeProperties: {
            columns: [
              {
                name: 'resolved_field'
                expression: 'toInteger(mixed_field)'
                type: 'integer'
              }
            ]
          }
        }
        {
          name: 'deriveString'
          type: 'DerivedColumn'
          typeProperties: {
            columns: [
              {
                name: 'resolved_field'
                expression: 'toString(mixed_field)'
                type: 'string'
              }
            ]
          }
        }
        {
          name: 'union1'
          type: 'Union'
          typeProperties: {
            unionWith: [
              'deriveNumeric',
              'deriveString'
            ]
          }
        }
      ]
      script: 'source(output(\n\tmixed_field as string\n),\nallowSchemaDrift: true,\nvalidateSchema: false) ~> source1\nsource1 split(isNull(toInteger(mixed_field)) == false(),\ndisjoint: false) ~> conditionalSplit1@(numericValues, stringValues)\nconditionalSplit1@numericValues derive(resolved_field = toInteger(mixed_field)) ~> deriveNumeric\nconditionalSplit1@stringValues derive(resolved_field = toString(mixed_field)) ~> deriveString\nderiveNumeric, deriveString union(byName: true) ~> union1\nunion1 sink(allowSchemaDrift: true,\nvalidateSchema: false) ~> sink1'
    }
  }
}

// Data Flow for Join operations
// Replaces: Join.apply(frame1, frame2, keys1, keys2)
resource joinDataFlow 'Microsoft.DataFactory/factories/dataflows@2018-06-01' = {
  parent: dataFactory
  name: 'Join_DataFlow'
  properties: {
    type: 'MappingDataFlow'
    typeProperties: {
      sources: [
        {
          name: 'leftSource'
          dataset: {
            referenceName: 'CsvBlob_Dataset'
            type: 'DatasetReference'
          }
        }
        {
          name: 'rightSource'
          dataset: {
            referenceName: 'SqlTable_Dataset'
            type: 'DatasetReference'
          }
        }
      ]
      sinks: [
        {
          name: 'sink1'
          dataset: {
            referenceName: 'ParquetAdls_Dataset'
            type: 'DatasetReference'
          }
        }
      ]
      transformations: [
        {
          name: 'join1'
          type: 'Join'
          typeProperties: {
            joinType: 'inner'
            leftConditions: ['customer_id']
            rightConditions: ['id']
            broadcast: 'auto'
          }
        }
        {
          name: 'select1'
          type: 'Select'
          typeProperties: {
            selectMappings: [
              {
                input: 'customer_id'
                output: 'customer_id'
              }
              {
                input: 'order_date'
                output: 'order_date'
              }
              {
                input: 'customer_name'
                output: 'customer_name'
              }
              {
                input: 'customer_email'
                output: 'customer_email'
              }
            ]
          }
        }
      ]
      script: 'source(output(\n\tcustomer_id as string,\n\torder_date as string,\n\torder_amount as decimal\n),\nallowSchemaDrift: true,\nvalidateSchema: false) ~> leftSource\nsource(output(\n\tid as string,\n\tcustomer_name as string,\n\tcustomer_email as string\n),\nallowSchemaDrift: true,\nvalidateSchema: false) ~> rightSource\nleftSource, rightSource join(customer_id == id,\njoinType:\'inner\',\nbroadcast: \'auto\')~> join1\njoin1 select(mapColumn(\n\tcustomer_id,\n\torder_date,\n\tcustomer_name,\n\tcustomer_email\n)) ~> select1\nselect1 sink(allowSchemaDrift: true,\nvalidateSchema: false) ~> sink1'
    }
  }
}

// Data Flow for Filter operations
// Replaces: Filter.apply(frame, f=lambda x: condition)
resource filterDataFlow 'Microsoft.DataFactory/factories/dataflows@2018-06-01' = {
  parent: dataFactory
  name: 'Filter_DataFlow'
  properties: {
    type: 'MappingDataFlow'
    typeProperties: {
      sources: [
        {
          name: 'source1'
          dataset: {
            referenceName: 'CsvBlob_Dataset'
            type: 'DatasetReference'
          }
        }
      ]
      sinks: [
        {
          name: 'sink1'
          dataset: {
            referenceName: 'ParquetAdls_Dataset'
            type: 'DatasetReference'
          }
        }
      ]
      transformations: [
        {
          name: 'filter1'
          type: 'Filter'
          typeProperties: {
            condition: 'toInteger(amount) > 100 && !isNull(customer_id) && length(customer_id) > 0'
          }
        }
        {
          name: 'derivedColumn1'
          type: 'DerivedColumn'
          typeProperties: {
            columns: [
              {
                name: 'processed_date'
                expression: 'currentTimestamp()'
                type: 'timestamp'
              }
              {
                name: 'amount_category'
                expression: 'iif(toInteger(amount) > 1000, \'high\', iif(toInteger(amount) > 500, \'medium\', \'low\'))'
                type: 'string'
              }
            ]
          }
        }
      ]
      script: 'source(output(\n\tcustomer_id as string,\n\tamount as string,\n\torder_date as string\n),\nallowSchemaDrift: true,\nvalidateSchema: false) ~> source1\nsource1 filter(toInteger(amount) > 100 && !isNull(customer_id) && length(customer_id) > 0) ~> filter1\nfilter1 derive(processed_date = currentTimestamp(),\n\tamount_category = iif(toInteger(amount) > 1000, \'high\', iif(toInteger(amount) > 500, \'medium\', \'low\'))) ~> derivedColumn1\nderivedColumn1 sink(allowSchemaDrift: true,\nvalidateSchema: false) ~> sink1'
    }
  }
}

// Output Data Flow names
output applyMappingDataFlowName string = applyMappingDataFlow.name
output resolveChoiceDataFlowName string = resolveChoiceDataFlow.name
output joinDataFlowName string = joinDataFlow.name
output filterDataFlowName string = filterDataFlow.name
