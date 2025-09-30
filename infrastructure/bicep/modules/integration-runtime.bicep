// Integration Runtime Module
// Provides compute resources for ADF operations

@description('Name of the Data Factory')
param dataFactoryName string

@description('Location for the Integration Runtime')
param location string

// Reference to existing Data Factory
resource dataFactory 'Microsoft.DataFactory/factories@2018-06-01' existing = {
  name: dataFactoryName
}

// Azure Integration Runtime (managed)
resource azureIntegrationRuntime 'Microsoft.DataFactory/factories/integrationRuntimes@2018-06-01' = {
  parent: dataFactory
  name: 'AzureIntegrationRuntime'
  properties: {
    type: 'Managed'
    typeProperties: {
      computeProperties: {
        location: location
        dataFlowProperties: {
          computeType: 'General'
          coreCount: 8
          timeToLive: 10
        }
      }
    }
  }
}

// Self-hosted Integration Runtime (for on-premises connections if needed)
resource selfHostedIntegrationRuntime 'Microsoft.DataFactory/factories/integrationRuntimes@2018-06-01' = {
  parent: dataFactory
  name: 'SelfHostedIntegrationRuntime'
  properties: {
    type: 'SelfHosted'
    description: 'Self-hosted IR for on-premises data sources'
  }
}

// Output Integration Runtime details
output azureIntegrationRuntimeName string = azureIntegrationRuntime.name
output selfHostedIntegrationRuntimeName string = selfHostedIntegrationRuntime.name
