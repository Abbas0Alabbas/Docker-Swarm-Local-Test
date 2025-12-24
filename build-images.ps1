# PowerShell Script to Build Docker Images for Swarm Deployment
# Docker Swarm requires pre-built images, not build directives

# Colors for output
function Write-Info {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host "[SUCCESS] $Message" -ForegroundColor Green
}

function Write-Error {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

# Image names
$images = @{
    "api-gateway" = "api-gateway:latest"
    "catalog-service" = "catalog-service:latest"
    "order-service" = "order-service:latest"
}

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "  Building Docker Images for Swarm" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

# Check if Docker is running
try {
    docker info | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Docker is not running. Please start Docker and try again."
        exit 1
    }
}
catch {
    Write-Error "Docker is not available. Please ensure Docker is installed and running."
    exit 1
}

# Build API Gateway
Write-Info "Building API Gateway image..."
docker build -t $images["api-gateway"] -f API-Gateway/Dockerfile .
if ($LASTEXITCODE -eq 0) {
    Write-Success "API Gateway image built successfully"
}
else {
    Write-Error "Failed to build API Gateway image"
    exit 1
}
Write-Host ""

# Build Catalog Service
Write-Info "Building Catalog Service image..."
docker build -t $images["catalog-service"] -f Catalog-Service/Dockerfile .
if ($LASTEXITCODE -eq 0) {
    Write-Success "Catalog Service image built successfully"
}
else {
    Write-Error "Failed to build Catalog Service image"
    exit 1
}
Write-Host ""

# Build Order Service
Write-Info "Building Order Service image..."
docker build -t $images["order-service"] -f Order-Service/Dockerfile .
if ($LASTEXITCODE -eq 0) {
    Write-Success "Order Service image built successfully"
}
else {
    Write-Error "Failed to build Order Service image"
    exit 1
}
Write-Host ""

# Verify images
Write-Info "Verifying images..."
docker images --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}" | Select-String -Pattern "api-gateway|catalog-service|order-service"
Write-Host ""

Write-Success "All images built successfully!"
Write-Host ""
Write-Info "You can now deploy your stack using:"
Write-Host "  docker stack deploy -c docker-compose.yml <stack-name>" -ForegroundColor Yellow
Write-Host ""

