// Azure Data Factory Infrastructure as Code - Main Template
// Based on AWS Glue to ADF Migration Analysis

@description('Environment name (dev, staging, prod)')
param environment string = 'dev'

@description('Location for all resources')
param location string = resourceGroup().location

@description('Unique suffix for resource names')
param uniqueSuffix string = uniqueString(resourceGroup().id)

@description('Tags to apply to all resources')
param tags object = {
  project: 'aws-glue-migration'
  environment: environment
  managedBy: 'bicep'
}

// Variables for resource naming
var resourcePrefix = 'adf-glue-migration'
var dataFactoryName = '${resourcePrefix}-${environment}-${uniqueSuffix}'
var storageAccountName = replace('${resourcePrefix}${environment}${uniqueSuffix}', '-', '')
var keyVaultName = '${resourcePrefix}-kv-${environment}-${uniqueSuffix}'

// Phase 1: Core ADF Infrastructure
module dataFactory 'modules/data-factory.bicep' = {
  name: 'dataFactory'
  params: {
    dataFactoryName: dataFactoryName
    location: location
    tags: tags
  }
}

// Storage Account (replaces S3)
module storage 'modules/storage.bicep' = {
  name: 'storage'
  params: {
    storageAccountName: storageAccountName
    location: location
    tags: tags
  }
}

// Key Vault for secrets management
module keyVault 'modules/key-vault.bicep' = {
  name: 'keyVault'
  params: {
    keyVaultName: keyVaultName
    location: location
    tags: tags
  }
}

// Integration Runtime for data processing
module integrationRuntime 'modules/integration-runtime.bicep' = {
  name: 'integrationRuntime'
  params: {
    dataFactoryName: dataFactory.outputs.dataFactoryName
    location: location
  }
}

// Phase 1: Basic Linked Services
module linkedServices 'modules/linked-services-phase1.bicep' = {
  name: 'linkedServicesPhase1'
  params: {
    dataFactoryName: dataFactory.outputs.dataFactoryName
    storageAccountName: storage.outputs.storageAccountName
    keyVaultName: keyVault.outputs.keyVaultName
  }
  dependsOn: [
    dataFactory
    storage
    keyVault
  ]
}

// Phase 1: Basic Datasets
module datasets 'modules/datasets-phase1.bicep' = {
  name: 'datasetsPhase1'
  params: {
    dataFactoryName: dataFactory.outputs.dataFactoryName
  }
  dependsOn: [
    linkedServices
  ]
}

// Phase 1: Simple Copy Pipelines
module pipelines 'modules/pipelines-phase1.bicep' = {
  name: 'pipelinesPhase1'
  params: {
    dataFactoryName: dataFactory.outputs.dataFactoryName
  }
  dependsOn: [
    datasets
  ]
}

// Outputs
output dataFactoryName string = dataFactory.outputs.dataFactoryName
output storageAccountName string = storage.outputs.storageAccountName
output keyVaultName string = keyVault.outputs.keyVaultName
output resourceGroupName string = resourceGroup().name
