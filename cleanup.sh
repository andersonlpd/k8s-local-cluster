#!/bin/bash

set -e
set -o pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_status() {
    echo -e "${YELLOW}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

usage() {
        cat <<EOF
Uso: $0 [CLUSTER_NAME]

Remove o cluster Kind e encerra port-forwards.

Parâmetros:
    CLUSTER_NAME  Nome do cluster (posicional). Padrão: local-kind

Exemplos:
    $0                 # usa o nome padrão 'local-kind'
    $0 o11y-cluster    # remove o cluster 'o11y-cluster'
    $0 --help          # mostra esta ajuda
EOF
}

cleanup() {
    local cluster_name="$1"
    print_status "Cleaning up resources for cluster '${cluster_name}'..."
    
    # Kill port forwards
    print_status "Stopping port forwards..."
    pkill -f "kubectl port-forward" || true
    
    # Delete Kind cluster
    if kind get clusters | grep -qx "${cluster_name}"; then
        print_status "Deleting Kind cluster '${cluster_name}'..."
        kind delete cluster --name "${cluster_name}"
        print_success "Kind cluster '${cluster_name}' deleted!"
    else
        print_status "No cluster named '${cluster_name}' found."
    fi
    
    # Clean up Docker images (optional)
    read -p "Do you want to remove the sample app Docker image? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        # Ajuste a imagem conforme o seu contexto; mantido como exemplo
        docker rmi local-o11y/web-app:latest 2>/dev/null || true
        print_success "Docker image removed!"
    fi
    
    print_success "Cleanup completed!"
}

main() {
    case "$1" in
        -h|--help)
            usage
            exit 0
            ;;
    esac

    CLUSTER_NAME="${1:-local-kind}"
    cleanup "${CLUSTER_NAME}"
}

main "$@"