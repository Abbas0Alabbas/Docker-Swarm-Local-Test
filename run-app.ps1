# PowerShell Script to Setup and Run Docker Swarm Application
# This script automates the complete setup process

# Colors for output
function Write-Info {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host "[SUCCESS] $Message" -ForegroundColor Green
}

function Write-Warning {
    param([string]$Message)
    Write-Host "[WARNING] $Message" -ForegroundColor Yellow
}

function Write-Error {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

# Function to check if Docker is installed and running
function Test-Docker {
    Write-Info "Checking if Docker is installed and running..."
    
    try {
        $dockerVersion = docker --version 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Docker is not installed or not in PATH"
            Write-Info "Please install Docker Desktop from https://www.docker.com/products/docker-desktop"
            exit 1
        }
        Write-Success "Docker is installed: $dockerVersion"
        
        # Check if Docker daemon is running
        docker info | Out-Null
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Docker daemon is not running"
            Write-Info "Please start Docker Desktop and try again"
            exit 1
        }
        Write-Success "Docker daemon is running"
        return $true
    }
    catch {
        Write-Error "Failed to check Docker: $_"
        exit 1
    }
}

# Function to initialize Docker Swarm
function Initialize-DockerSwarm {
    Write-Info "Checking Docker Swarm status..."
    
    try {
        $swarmInfo = docker info 2>&1 | Select-String "Swarm: active"
        if ($swarmInfo) {
            Write-Warning "Docker Swarm is already initialized"
            return $true
        }
        
        Write-Info "Initializing Docker Swarm..."
        docker swarm init --advertise-addr 127.0.0.1 2>&1 | Out-Null
        
        if ($LASTEXITCODE -eq 0) {
            Write-Success "Docker Swarm initialized successfully"
            return $true
        }
        else {
            Write-Error "Failed to initialize Docker Swarm"
            exit 1
        }
    }
    catch {
        Write-Error "Error initializing Docker Swarm: $_"
        exit 1
    }
}

# Function to run label-host-node script
function Invoke-LabelHostNode {
    Write-Info "Running label-host-node script..."
    
    $labelScript = Join-Path $PSScriptRoot "label-host-node.ps1"
    
    if (-not (Test-Path $labelScript)) {
        Write-Error "label-host-node.ps1 not found at: $labelScript"
        exit 1
    }
    
    try {
        # Run the script in the same process to preserve variables
        & $labelScript
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Failed to label host node"
            exit 1
        }
        Write-Success "Host node labeled successfully"
    }
    catch {
        Write-Error "Error running label-host-node script: $_"
        exit 1
    }
}

# Function to build Docker images
function Build-DockerImages {
    Write-Info "Building Docker images..."
    
    $buildScript = Join-Path $PSScriptRoot "build-images.ps1"
    
    if (-not (Test-Path $buildScript)) {
        Write-Error "build-images.ps1 not found at: $buildScript"
        exit 1
    }
    
    try {
        & $buildScript
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Failed to build Docker images"
            exit 1
        }
        Write-Success "Docker images built successfully"
    }
    catch {
        Write-Error "Error building Docker images: $_"
        exit 1
    }
}

# Function to deploy Docker stack
function Deploy-DockerStack {
    param([string]$StackName)
    
    Write-Info "Deploying Docker stack: $StackName"
    
    $composeFile = Join-Path $PSScriptRoot "docker-compose.yml"
    
    if (-not (Test-Path $composeFile)) {
        Write-Error "docker-compose.yml not found at: $composeFile"
        exit 1
    }
    
    try {
        # Check if stack already exists
        $existingStack = docker stack ls --format "{{.Name}}" 2>&1 | Select-String "^$StackName$"
        
        if ($existingStack) {
            Write-Warning "Stack '$StackName' already exists. Updating..."
            docker stack deploy -c $composeFile $StackName 2>&1 | Out-Null
        }
        else {
            Write-Info "Creating new stack: $StackName"
            docker stack deploy -c $composeFile $StackName 2>&1 | Out-Null
        }
        
        if ($LASTEXITCODE -eq 0) {
            Write-Success "Stack '$StackName' deployed successfully"
            
            Write-Info "Waiting for services to start..."
            Start-Sleep -Seconds 5
            
            Write-Info "Stack services status:"
            docker stack services $StackName
            
            Write-Info "Stack tasks status:"
            docker stack ps $StackName --no-trunc
        }
        else {
            Write-Error "Failed to deploy stack"
            exit 1
        }
    }
    catch {
        Write-Error "Error deploying stack: $_"
        exit 1
    }
}

# Main execution
function Main {
    $StackName = "swarm-test"
    
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "  Docker Swarm Application Setup" -ForegroundColor Cyan
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host ""
    
    # Step 1: Check Docker
    Test-Docker
    Write-Host ""
    
    # Step 2: Initialize Swarm
    Initialize-DockerSwarm
    Write-Host ""
    
    # Step 3: Label host node
    Invoke-LabelHostNode
    Write-Host ""
    
    # Step 4: Build images
    Build-DockerImages
    Write-Host ""
    
    # Step 5: Deploy stack
    Deploy-DockerStack -StackName $StackName
    Write-Host ""
    
    Write-Success "Setup complete!"
    Write-Host ""
    Write-Info "Stack Name: $StackName"
    Write-Info "API Gateway: http://localhost:7000"
    Write-Info "Swagger UI: http://localhost:7000/swagger"
    Write-Host ""
    Write-Info "Useful commands:"
    Write-Host "  docker stack services $StackName" -ForegroundColor Yellow
    Write-Host "  docker stack ps $StackName" -ForegroundColor Yellow
    Write-Host "  docker stack logs $StackName" -ForegroundColor Yellow
    Write-Host "  docker stack rm $StackName" -ForegroundColor Yellow
    Write-Host ""
}

# Run main function
Main

