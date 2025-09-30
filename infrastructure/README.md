# Azure Data Factory Infrastructure as Code

This directory contains Infrastructure as Code (IaC) templates for migrating AWS Glue ETL processes to Azure Data Factory.

## Overview

Based on the comprehensive migration analysis, this IaC implementation follows a 3-phase approach:

- **Phase 1**: Simple data movement operations
- **Phase 2**: Standard transformations  
- **Phase 3**: Complex processing operations

## Structure

```
infrastructure/
├── bicep/                 # Bicep templates (recommended)
├── arm/                   # ARM templates (alternative)
├── terraform/             # Terraform templates (alternative)
├── parameters/            # Environment-specific parameters
└── scripts/               # Deployment scripts
```

## Implementation Approach

We'll provide multiple IaC options to give flexibility in deployment approach:

1. **Bicep** (Recommended) - Modern, type-safe ARM template language
2. **ARM Templates** - Traditional Azure Resource Manager templates
3. **Terraform** - Multi-cloud infrastructure provisioning

## Migration Phases

### Phase 1: Simple Data Movement
- Azure Data Factory instance
- Integration Runtime
- Linked Services (Storage, SQL Database)
- Datasets for basic table structures
- Copy Activities for simple data movement

### Phase 2: Standard Transformations
- Data Flows for transformation logic
- Additional Linked Services
- Complex datasets with schema mapping
- Pipeline orchestration

### Phase 3: Complex Processing
- Azure Functions for custom logic
- Event Hubs for streaming
- Advanced Data Flow configurations
- Monitoring and alerting setup
