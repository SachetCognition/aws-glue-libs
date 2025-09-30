// Azure Data Factory Module
// Replaces AWS Glue Context functionality

@description('Name of the Data Factory')
param dataFactoryName string

@description('Location for the Data Factory')
param location string

@description('Tags to apply to the resource')
param tags object

// Data Factory resource
resource dataFactory 'Microsoft.DataFactory/factories@2018-06-01' = {
  name: dataFactoryName
  location: location
  tags: tags
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    // Enable Git integration if needed
    // repoConfiguration: {
    //   type: 'FactoryGitHubConfiguration'
    //   accountName: 'your-github-account'
    //   repositoryName: 'your-repo'
    //   collaborationBranch: 'main'
    //   rootFolder: '/adf'
    // }
  }
}

// Output the Data Factory details
output dataFactoryName string = dataFactory.name
output dataFactoryId string = dataFactory.id
output principalId string = dataFactory.identity.principalId
