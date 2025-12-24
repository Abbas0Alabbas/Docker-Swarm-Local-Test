#!/bin/bash

# Script to label the current host node in Docker Swarm
# This script adds labels to the current machine for service placement

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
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

# Function to check if Docker Swarm is initialized
check_swarm() {
    if ! docker info | grep -q "Swarm: active"; then
        print_error "Docker Swarm is not initialized on this node."
        print_info "Initialize Swarm first with: docker swarm init"
        exit 1
    fi
    print_success "Docker Swarm is active"
}

# Function to get current node name
get_current_node() {
    docker info --format '{{.Name}}'
}

# Function to add label to current node
add_label() {
    local label_key=$1
    local label_value=$2
    local node_name=$(get_current_node)
    
    print_info "Adding label ${label_key}=${label_value} to node: ${node_name}"
    
    if docker node update --label-add "${label_key}=${label_value}" "${node_name}" 2>/dev/null; then
        print_success "Label ${label_key}=${label_value} added successfully"
    else
        print_error "Failed to add label ${label_key}=${label_value}"
        return 1
    fi
}

# Function to remove label (if exists)
remove_label() {
    local label_key=$1
    local node_name=$(get_current_node)
    
    print_info "Removing label ${label_key} from node: ${node_name}"
    
    if docker node update --label-rm "${label_key}" "${node_name}" 2>/dev/null; then
        print_success "Label ${label_key} removed successfully"
    else
        print_warning "Label ${label_key} does not exist or already removed"
    fi
}

# Function to show current labels
show_labels() {
    local node_name=$(get_current_node)
    print_info "Current labels on node: ${node_name}"
    echo ""
    docker node inspect "${node_name}" --format '{{range $key, $value := .Spec.Labels}}{{printf "  %-20s = %s\n" $key $value}}{{end}}' 2>/dev/null
    if [ $? -ne 0 ]; then
        print_warning "No labels found on this node"
    fi
    echo ""
}

# Function to verify labels
verify_labels() {
    local node_name=$(get_current_node)
    local all_labels=$(docker node inspect "${node_name}" --format '{{range $key, $value := .Spec.Labels}}{{$key}}={{$value}} {{end}}' 2>/dev/null)
    
    local missing_labels=()
    
    if [[ ! "$all_labels" =~ order_service=true ]]; then
        missing_labels+=("order_service=true")
    fi
    
    if [[ ! "$all_labels" =~ catalog_service=true ]]; then
        missing_labels+=("catalog_service=true")
    fi
    
    if [[ ! "$all_labels" =~ api_gateway=true ]]; then
        missing_labels+=("api_gateway=true")
    fi
    
    if [ ${#missing_labels[@]} -eq 0 ]; then
        print_success "All required labels are present"
        return 0
    else
        print_warning "Missing labels: ${missing_labels[*]}"
        return 1
    fi
}

# Main execution
main() {
    echo "=========================================="
    echo "  Docker Swarm Node Labeling Script"
    echo "=========================================="
    echo ""
    
    # Check if Docker is running
    if ! docker info > /dev/null 2>&1; then
        print_error "Docker is not running. Please start Docker and try again."
        exit 1
    fi
    
    # Check if Swarm is initialized
    check_swarm
    
    # Get current node name
    local node_name=$(get_current_node)
    print_info "Current node: ${node_name}"
    echo ""
    
    # Show existing labels
    print_info "Existing labels:"
    show_labels
    
    # Ask if user wants to remove existing labels first
    read -p "Do you want to remove existing service labels before adding new ones? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        remove_label "order_service"
        remove_label "catalog_service"
        remove_label "api_gateway"
        echo ""
    fi
    
    # Add labels
    print_info "Adding service labels..."
    echo ""
    
    add_label "order_service" "true"
    add_label "catalog_service" "true"
    add_label "api_gateway" "true"
    
    echo ""
    
    # Verify labels
    print_info "Verifying labels..."
    verify_labels
    
    echo ""
    
    # Show final labels
    print_info "Final labels on node:"
    show_labels
    
    print_success "Node labeling complete!"
    echo ""
    print_info "You can now deploy your stack using:"
    echo "  docker stack deploy -c docker-compose.yml <stack-name>"
    echo ""
}

# Run main function
main

