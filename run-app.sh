#!/bin/bash

# Bash Script to Setup and Run Docker Swarm Application
# This script automates the complete setup process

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

# Function to check if Docker is installed and running
check_docker() {
    print_info "Checking if Docker is installed and running..."
    
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed or not in PATH"
        print_info "Please install Docker from https://www.docker.com/get-started"
        exit 1
    fi
    
    local docker_version=$(docker --version)
    print_success "Docker is installed: $docker_version"
    
    # Check if Docker daemon is running
    if ! docker info > /dev/null 2>&1; then
        print_error "Docker daemon is not running"
        print_info "Please start Docker and try again"
        exit 1
    fi
    
    print_success "Docker daemon is running"
}

# Function to initialize Docker Swarm
init_swarm() {
    print_info "Checking Docker Swarm status..."
    
    if docker info 2>&1 | grep -q "Swarm: active"; then
        print_warning "Docker Swarm is already initialized"
        return 0
    fi
    
    print_info "Initializing Docker Swarm..."
    
    if docker swarm init --advertise-addr 127.0.0.1 > /dev/null 2>&1; then
        print_success "Docker Swarm initialized successfully"
    else
        print_error "Failed to initialize Docker Swarm"
        exit 1
    fi
}

# Function to run label-host-node script
run_label_script() {
    print_info "Running label-host-node script..."
    
    local script_path="$(dirname "$0")/label-host-node.sh"
    
    if [ ! -f "$script_path" ]; then
        print_error "label-host-node.sh not found at: $script_path"
        exit 1
    fi
    
    # Make script executable
    chmod +x "$script_path"
    
    if bash "$script_path"; then
        print_success "Host node labeled successfully"
    else
        print_error "Failed to label host node"
        exit 1
    fi
}

# Function to build Docker images
build_images() {
    print_info "Building Docker images..."
    
    local script_path="$(dirname "$0")/build-images.ps1"
    
    # Check if PowerShell script exists, if not try bash alternative
    if [ -f "$script_path" ]; then
        print_info "Using PowerShell build script..."
        if command -v pwsh &> /dev/null; then
            pwsh -File "$script_path"
        elif command -v powershell &> /dev/null; then
            powershell -File "$script_path"
        else
            print_warning "PowerShell not found, building images manually..."
            build_images_manual
        fi
    else
        build_images_manual
    fi
}

# Function to build images manually (bash)
build_images_manual() {
    print_info "Building images using Docker commands..."
    
    print_info "Building API Gateway image..."
    docker build -t api-gateway:latest -f API-Gateway/Dockerfile .
    
    print_info "Building Catalog Service image..."
    docker build -t catalog-service:latest -f Catalog-Service/Dockerfile .
    
    print_info "Building Order Service image..."
    docker build -t order-service:latest -f Order-Service/Dockerfile .
    
    print_success "All Docker images built successfully"
}

# Function to deploy Docker stack
deploy_stack() {
    local stack_name=$1
    
    print_info "Deploying Docker stack: $stack_name"
    
    local compose_file="$(dirname "$0")/docker-compose.yml"
    
    if [ ! -f "$compose_file" ]; then
        print_error "docker-compose.yml not found at: $compose_file"
        exit 1
    fi
    
    # Check if stack already exists
    if docker stack ls --format '{{.Name}}' 2>/dev/null | grep -q "^${stack_name}$"; then
        print_warning "Stack '$stack_name' already exists. Updating..."
    else
        print_info "Creating new stack: $stack_name"
    fi
    
    if docker stack deploy -c "$compose_file" "$stack_name" > /dev/null 2>&1; then
        print_success "Stack '$stack_name' deployed successfully"
        
        print_info "Waiting for services to start..."
        sleep 5
        
        print_info "Stack services status:"
        docker stack services "$stack_name"
        
        echo ""
        print_info "Stack tasks status:"
        docker stack ps "$stack_name" --no-trunc
    else
        print_error "Failed to deploy stack"
        exit 1
    fi
}

# Main execution
main() {
    local stack_name="swarm-test"
    
    echo "=========================================="
    echo "  Docker Swarm Application Setup"
    echo "=========================================="
    echo ""
    
    # Step 1: Check Docker
    check_docker
    echo ""
    
    # Step 2: Initialize Swarm
    init_swarm
    echo ""
    
    # Step 3: Label host node
    run_label_script
    echo ""
    
    # Step 4: Build images
    build_images
    echo ""
    
    # Step 5: Deploy stack
    deploy_stack "$stack_name"
    echo ""
    
    print_success "Setup complete!"
    echo ""
    print_info "Stack Name: $stack_name"
    print_info "API Gateway: http://localhost:7000"
    print_info "Swagger UI: http://localhost:7000/swagger"
    echo ""
    print_info "Useful commands:"
    echo "  docker stack services $stack_name"
    echo "  docker stack ps $stack_name"
    echo "  docker service logs <service-name>"
    echo "  docker stack rm $stack_name"
    echo ""
}

# Run main function
main

