# PowerShell Script to Label the Current Host Node in Docker Swarm
# This script adds labels to the current machine for service placement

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

# Function to check if Docker Swarm is initialized
function Test-DockerSwarm {
    try {
        $swarmInfo = docker info 2>&1 | Select-String "Swarm: active"
        if (-not $swarmInfo) {
            Write-Error "Docker Swarm is not initialized on this node."
            Write-Info "Initialize Swarm first with: docker swarm init"
            exit 1
        }
        Write-Success "Docker Swarm is active"
        return $true
    }
    catch {
        Write-Error "Failed to check Docker Swarm status: $_"
        exit 1
    }
}

# Function to get current node name
function Get-CurrentNodeName {
    try {
        $nodeName = docker info --format '{{.Name}}' 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Failed to get node name"
            exit 1
        }
        return $nodeName.Trim()
    }
    catch {
        Write-Error "Error getting node name: $_"
        exit 1
    }
}

# Function to add label to current node
function Add-NodeLabel {
    param(
        [string]$LabelKey,
        [string]$LabelValue
    )
    
    $nodeName = Get-CurrentNodeName
    $label = "${LabelKey}=${LabelValue}"
    
    Write-Info "Adding label $label to node: $nodeName"
    
    try {
        docker node update --label-add $label $nodeName 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Success "Label $label added successfully"
            return $true
        }
        else {
            Write-Error "Failed to add label $label"
            return $false
        }
    }
    catch {
        Write-Error "Error adding label: $_"
        return $false
    }
}

# Function to remove label (if exists)
function Remove-NodeLabel {
    param([string]$LabelKey)
    
    $nodeName = Get-CurrentNodeName
    
    Write-Info "Removing label $LabelKey from node: $nodeName"
    
    try {
        docker node update --label-rm $LabelKey $nodeName 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Success "Label $LabelKey removed successfully"
            return $true
        }
        else {
            Write-Warning "Label $LabelKey does not exist or already removed"
            return $false
        }
    }
    catch {
        Write-Warning "Error removing label: $_"
        return $false
    }
}

# Function to show current labels
function Show-NodeLabels {
    $nodeName = Get-CurrentNodeName
    Write-Info "Current labels on node: $nodeName"
    Write-Host ""
    
    try {
        $labels = docker node inspect $nodeName --format '{{range $key, $value := .Spec.Labels}}{{printf "  %-20s = %s\n" $key $value}}{{end}}' 2>&1
        if ($LASTEXITCODE -eq 0 -and $labels) {
            Write-Host $labels
        }
        else {
            Write-Warning "No labels found on this node"
        }
    }
    catch {
        Write-Warning "Error retrieving labels: $_"
    }
    Write-Host ""
}

# Function to verify labels
function Test-NodeLabels {
    $nodeName = Get-CurrentNodeName
    $missingLabels = @()
    
    try {
        $allLabels = docker node inspect $nodeName --format '{{range $key, $value := .Spec.Labels}}{{$key}}={{$value}} {{end}}' 2>&1
        
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Could not retrieve labels"
            return $false
        }
        
        if ($allLabels -notmatch "order_service=true") {
            $missingLabels += "order_service=true"
        }
        
        if ($allLabels -notmatch "catalog_service=true") {
            $missingLabels += "catalog_service=true"
        }
        
        if ($allLabels -notmatch "api_gateway=true") {
            $missingLabels += "api_gateway=true"
        }
        
        if ($missingLabels.Count -eq 0) {
            Write-Success "All required labels are present"
            return $true
        }
        else {
            Write-Warning "Missing labels: $($missingLabels -join ', ')"
            return $false
        }
    }
    catch {
        Write-Error "Error verifying labels: $_"
        return $false
    }
}

# Main execution
function Main {
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "  Docker Swarm Node Labeling Script" -ForegroundColor Cyan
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
    
    # Check if Swarm is initialized
    Test-DockerSwarm | Out-Null
    
    # Get current node name
    $nodeName = Get-CurrentNodeName
    Write-Info "Current node: $nodeName"
    Write-Host ""
    
    # Show existing labels
    Write-Info "Existing labels:"
    Show-NodeLabels
    
    # Ask if user wants to remove existing labels first
    $removeLabels = Read-Host "Do you want to remove existing service labels before adding new ones? (y/N)"
    if ($removeLabels -match "^[Yy]$") {
        Remove-NodeLabel "order_service" | Out-Null
        Remove-NodeLabel "catalog_service" | Out-Null
        Remove-NodeLabel "api_gateway" | Out-Null
        Write-Host ""
    }
    
    # Add labels
    Write-Info "Adding service labels..."
    Write-Host ""
    
    $success = $true
    $success = $success -and (Add-NodeLabel "order_service" "true")
    $success = $success -and (Add-NodeLabel "catalog_service" "true")
    $success = $success -and (Add-NodeLabel "api_gateway" "true")
    
    Write-Host ""
    
    # Verify labels
    Write-Info "Verifying labels..."
    Test-NodeLabels | Out-Null
    
    Write-Host ""
    
    # Show final labels
    Write-Info "Final labels on node:"
    Show-NodeLabels
    
    if ($success) {
        Write-Success "Node labeling complete!"
        Write-Host ""
        Write-Info "You can now deploy your stack using:"
        Write-Host "  docker stack deploy -c docker-compose.yml <stack-name>" -ForegroundColor Yellow
        Write-Host ""
    }
    else {
        Write-Error "Some labels failed to be added. Please check the errors above."
        exit 1
    }
}

# Run main function
Main

