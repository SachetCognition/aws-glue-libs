#!/bin/bash


set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INFRASTRUCTURE_DIR="$(dirname "$SCRIPT_DIR")"
BICEP_DIR="$INFRASTRUCTURE_DIR/bicep"
PARAMETERS_DIR="$INFRASTRUCTURE_DIR/parameters"

ENVIRONMENT="dev"
RESOURCE_GROUP=""
SUBSCRIPTION_ID=""
LOCATION="East US 2"
DEPLOYMENT_NAME="adf-glue-migration-$(date +%Y%m%d-%H%M%S)"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -e, --environment    Environment (dev, staging, prod) [default: dev]"
    echo "  -g, --resource-group Resource group name [required]"
    echo "  -s, --subscription   Azure subscription ID [required]"
    echo "  -l, --location       Azure region [default: East US 2]"
    echo "  -n, --name          Deployment name [default: auto-generated]"
    echo "  -h, --help          Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 -e dev -g rg-adf-dev -s 12345678-1234-1234-1234-123456789012"
    echo "  $0 --environment prod --resource-group rg-adf-prod --subscription 12345678-1234-1234-1234-123456789012"
}

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

validate_prerequisites() {
    log_info "Validating prerequisites..."
    
    if ! command -v az &> /dev/null; then
        log_error "Azure CLI is not installed. Please install it first."
        exit 1
    fi
    
    if ! az account show &> /dev/null; then
        log_error "Not logged in to Azure. Please run 'az login' first."
        exit 1
    fi
    
    if ! az bicep version &> /dev/null; then
        log_warn "Bicep CLI not found. Installing..."
        az bicep install
    fi
    
    log_info "Prerequisites validated successfully."
}

validate_parameters() {
    log_info "Validating parameters..."
    
    if [[ -z "$RESOURCE_GROUP" ]]; then
        log_error "Resource group name is required. Use -g or --resource-group."
        exit 1
    fi
    
    if [[ -z "$SUBSCRIPTION_ID" ]]; then
        log_error "Subscription ID is required. Use -s or --subscription."
        exit 1
    fi
    
    if [[ ! "$ENVIRONMENT" =~ ^(dev|staging|prod)$ ]]; then
        log_error "Environment must be one of: dev, staging, prod"
        exit 1
    fi
    
    PARAMETER_FILE="$PARAMETERS_DIR/$ENVIRONMENT.parameters.json"
    if [[ ! -f "$PARAMETER_FILE" ]]; then
        log_error "Parameter file not found: $PARAMETER_FILE"
        exit 1
    fi
    
    log_info "Parameters validated successfully."
}

set_subscription() {
    log_info "Setting Azure subscription to: $SUBSCRIPTION_ID"
    az account set --subscription "$SUBSCRIPTION_ID"
}

create_resource_group() {
    log_info "Checking if resource group exists: $RESOURCE_GROUP"
    
    if az group show --name "$RESOURCE_GROUP" &> /dev/null; then
        log_info "Resource group already exists: $RESOURCE_GROUP"
    else
        log_info "Creating resource group: $RESOURCE_GROUP in $LOCATION"
        az group create --name "$RESOURCE_GROUP" --location "$LOCATION"
    fi
}

validate_bicep_template() {
    log_info "Validating Bicep template..."
    
    MAIN_TEMPLATE="$BICEP_DIR/main.bicep"
    if [[ ! -f "$MAIN_TEMPLATE" ]]; then
        log_error "Main Bicep template not found: $MAIN_TEMPLATE"
        exit 1
    fi
    
    az deployment group validate \
        --resource-group "$RESOURCE_GROUP" \
        --template-file "$MAIN_TEMPLATE" \
        --parameters "@$PARAMETER_FILE" \
        --name "$DEPLOYMENT_NAME-validation"
    
    log_info "Bicep template validation completed successfully."
}

deploy_infrastructure() {
    log_info "Deploying Azure Data Factory infrastructure..."
    log_info "Environment: $ENVIRONMENT"
    log_info "Resource Group: $RESOURCE_GROUP"
    log_info "Deployment Name: $DEPLOYMENT_NAME"
    
    az deployment group create \
        --resource-group "$RESOURCE_GROUP" \
        --template-file "$BICEP_DIR/main.bicep" \
        --parameters "@$PARAMETER_FILE" \
        --name "$DEPLOYMENT_NAME" \
        --verbose
    
    log_info "Deployment completed successfully!"
}

show_deployment_outputs() {
    log_info "Retrieving deployment outputs..."
    
    az deployment group show \
        --resource-group "$RESOURCE_GROUP" \
        --name "$DEPLOYMENT_NAME" \
        --query "properties.outputs" \
        --output table
}

while [[ $# -gt 0 ]]; do
    case $1 in
        -e|--environment)
            ENVIRONMENT="$2"
            shift 2
            ;;
        -g|--resource-group)
            RESOURCE_GROUP="$2"
            shift 2
            ;;
        -s|--subscription)
            SUBSCRIPTION_ID="$2"
            shift 2
            ;;
        -l|--location)
            LOCATION="$2"
            shift 2
            ;;
        -n|--name)
            DEPLOYMENT_NAME="$2"
            shift 2
            ;;
        -h|--help)
            print_usage
            exit 0
            ;;
        *)
            log_error "Unknown option: $1"
            print_usage
            exit 1
            ;;
    esac
done

main() {
    log_info "Starting Azure Data Factory infrastructure deployment..."
    log_info "Based on AWS Glue to ADF Migration Analysis"
    
    validate_prerequisites
    validate_parameters
    set_subscription
    create_resource_group
    validate_bicep_template
    deploy_infrastructure
    show_deployment_outputs
    
    log_info "Deployment process completed successfully!"
    log_info "You can now proceed with Phase 1 migration testing."
}

main "$@"
