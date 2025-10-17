#!/bin/bash

set -e
set -o pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Usage helper
usage() {
        cat <<EOF
Uso: $0 [CLUSTER_NAME]

Cria um cluster Kind local usando o arquivo de configuração kind-config.yaml.

Parâmetros:
    CLUSTER_NAME  Nome do cluster (posicional). Padrão: local-kind

Exemplos:
    $0                 # usa o nome padrão 'local-kind'
    $0 o11y-cluster    # cria o cluster com nome 'o11y-cluster'
    $0 --help          # mostra esta ajuda
EOF
}

# Check if required tools are installed
check_prerequisites() {
    print_status "Checking prerequisites..."
    
    if ! command -v kind &> /dev/null; then
        print_error "kind is not installed. Please install it first: https://kind.sigs.k8s.io/docs/user/quick-start/"
        exit 1
    fi
    
    if ! command -v kubectl &> /dev/null; then
        print_error "kubectl is not installed. Please install it first."
        exit 1
    fi
    
    if ! command -v docker &> /dev/null; then
        print_error "docker is not installed. Please install it first."
        exit 1
    fi
    
    print_success "All prerequisites are installed!"
}

# Create Kind cluster
create_cluster() {
    local cluster_name="$1"
    print_status "Creating Kind cluster '${cluster_name}'..."

    # If cluster exists, delete first to ensure a clean state
    if kind get clusters | grep -qx "${cluster_name}"; then
        print_warning "Cluster '${cluster_name}' already exists. Deleting it first..."
        kind delete cluster --name "${cluster_name}"
    fi

    # Resolve config file path (support both repo root and legacy path)
    local config_file="kind-config.yaml"
    if [[ ! -f "${config_file}" ]] && [[ -f "cluster/kind-config.yaml" ]]; then
        config_file="cluster/kind-config.yaml"
    fi

    # Render config with cluster name if placeholder exists
    local rendered_config="${config_file}"
    local tmp_config=""
    if grep -q "__CLUSTER_NAME__" "${config_file}"; then
        tmp_config="$(mktemp)"
        # Escape characters that could break sed replacement
        local esc_cluster_name
        esc_cluster_name="$(printf '%s' "${cluster_name}" | sed -e 's/[&@]/\\&/g')"
        sed -e "s@__CLUSTER_NAME__@${esc_cluster_name}@g" "${config_file}" > "${tmp_config}"
        rendered_config="${tmp_config}"
    fi

    kind create cluster --config "${rendered_config}" --name "${cluster_name}"
    # Clean up temporary rendered file if used
    if [[ -n "${tmp_config}" && -f "${tmp_config}" ]]; then
        rm -f "${tmp_config}"
    fi
    print_success "Kind cluster '${cluster_name}' created successfully!"
    
    # Wait for cluster to be ready
    print_status "Waiting for cluster to be ready..."
    kubectl wait --for=condition=Ready nodes --all --timeout=300s
    print_success "Cluster is ready!"
}


# Main execution
main() {
    echo "=================================="
    echo "Local Kind Cluster Setup"
    echo "=================================="
    
    # Handle help flags
    case "$1" in 
        -h|--help)
            usage
            exit 0
            ;;
    esac

    # Positional parameter for cluster name with default
    CLUSTER_NAME="${1:-local-kind}"

    check_prerequisites
    create_cluster "${CLUSTER_NAME}"
   
    echo ""
    echo "=================================="
    print_success "Setup completed successfully!"
    echo "=================================="
    echo ""
}

# Run main function
main "$@"