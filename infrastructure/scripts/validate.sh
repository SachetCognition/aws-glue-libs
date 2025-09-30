#!/bin/bash


set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INFRASTRUCTURE_DIR="$(dirname "$SCRIPT_DIR")"
BICEP_DIR="$INFRASTRUCTURE_DIR/bicep"
PARAMETERS_DIR="$INFRASTRUCTURE_DIR/parameters"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

validate_bicep_syntax() {
    log_info "Validating Bicep template syntax..."
    
    local error_count=0
    
    while IFS= read -r -d '' file; do
        log_info "Validating: $file"
        
        if ! az bicep build --file "$file" --stdout > /dev/null 2>&1; then
            log_error "Syntax error in: $file"
            az bicep build --file "$file" --stdout
            ((error_count++))
        else
            log_info "✓ Valid: $file"
        fi
    done < <(find "$BICEP_DIR" -name "*.bicep" -print0)
    
    if [[ $error_count -eq 0 ]]; then
        log_info "All Bicep templates have valid syntax."
    else
        log_error "Found $error_count template(s) with syntax errors."
        return 1
    fi
}

validate_parameter_files() {
    log_info "Validating parameter files..."
    
    local error_count=0
    
    for env in dev staging prod; do
        local param_file="$PARAMETERS_DIR/$env.parameters.json"
        
        if [[ -f "$param_file" ]]; then
            log_info "Validating: $param_file"
            
            if ! jq empty "$param_file" 2>/dev/null; then
                log_error "Invalid JSON in: $param_file"
                ((error_count++))
            else
                log_info "✓ Valid JSON: $param_file"
                
                if ! jq -e '.parameters.environment.value' "$param_file" > /dev/null; then
                    log_error "Missing required parameter 'environment' in: $param_file"
                    ((error_count++))
                fi
                
                if ! jq -e '.parameters.location.value' "$param_file" > /dev/null; then
                    log_error "Missing required parameter 'location' in: $param_file"
                    ((error_count++))
                fi
            fi
        else
            log_warn "Parameter file not found: $param_file"
        fi
    done
    
    if [[ $error_count -eq 0 ]]; then
        log_info "All parameter files are valid."
    else
        log_error "Found $error_count parameter file(s) with errors."
        return 1
    fi
}

check_naming_conventions() {
    log_info "Checking naming conventions..."
    
    local warning_count=0
    
    local main_template="$BICEP_DIR/main.bicep"
    
    if [[ -f "$main_template" ]]; then
        if ! grep -q "resourcePrefix.*adf-glue-migration" "$main_template"; then
            log_warn "Resource prefix pattern not found in main template"
            ((warning_count++))
        fi
        
        if ! grep -q "@description.*environment" "$main_template"; then
            log_warn "Environment parameter description missing"
            ((warning_count++))
        fi
    fi
    
    if [[ $warning_count -eq 0 ]]; then
        log_info "Naming conventions look good."
    else
        log_warn "Found $warning_count naming convention issues."
    fi
}

check_dependencies() {
    log_info "Checking module dependencies..."
    
    local error_count=0
    
    local main_template="$BICEP_DIR/main.bicep"
    
    if [[ -f "$main_template" ]]; then
        while IFS= read -r module_path; do
            local full_path="$BICEP_DIR/$module_path"
            
            if [[ ! -f "$full_path" ]]; then
                log_error "Referenced module not found: $full_path"
                ((error_count++))
            else
                log_info "✓ Module exists: $module_path"
            fi
        done < <(grep -o "module.*'modules/[^']*'" "$main_template" | sed "s/.*'modules\/\([^']*\)'.*/modules\/\1/")
    fi
    
    if [[ $error_count -eq 0 ]]; then
        log_info "All module dependencies are satisfied."
    else
        log_error "Found $error_count missing module dependencies."
        return 1
    fi
}

validate_azure_resources() {
    log_info "Validating Azure resource configurations..."
    
    local warning_count=0
    
    if grep -r "allowBlobPublicAccess.*true" "$BICEP_DIR" > /dev/null; then
        log_warn "Found storage accounts with public blob access enabled"
        ((warning_count++))
    fi
    
    if grep -r "supportsHttpsTrafficOnly.*false" "$BICEP_DIR" > /dev/null; then
        log_warn "Found storage accounts without HTTPS-only requirement"
        ((warning_count++))
    fi
    
    if ! grep -r "tags.*object" "$BICEP_DIR" > /dev/null; then
        log_warn "Resource tagging not consistently implemented"
        ((warning_count++))
    fi
    
    if [[ $warning_count -eq 0 ]]; then
        log_info "Azure resource configurations look good."
    else
        log_warn "Found $warning_count configuration issues to review."
    fi
}

check_prerequisites() {
    log_info "Checking prerequisites..."
    
    if ! command -v az &> /dev/null; then
        log_error "Azure CLI is not installed."
        return 1
    fi
    
    if ! az bicep version &> /dev/null; then
        log_error "Bicep CLI is not available."
        return 1
    fi
    
    if ! command -v jq &> /dev/null; then
        log_error "jq is not installed (required for JSON validation)."
        return 1
    fi
    
    log_info "All prerequisites are available."
}

main() {
    log_info "Starting Azure Data Factory infrastructure validation..."
    
    local exit_code=0
    
    check_prerequisites || exit_code=1
    validate_bicep_syntax || exit_code=1
    validate_parameter_files || exit_code=1
    check_naming_conventions
    check_dependencies || exit_code=1
    validate_azure_resources
    
    if [[ $exit_code -eq 0 ]]; then
        log_info "✅ All validation checks passed!"
        log_info "Infrastructure templates are ready for deployment."
    else
        log_error "❌ Validation failed. Please fix the errors before deployment."
    fi
    
    return $exit_code
}

main "$@"
