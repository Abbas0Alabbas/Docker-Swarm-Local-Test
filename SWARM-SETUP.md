# Docker Swarm Setup Guide

This guide provides step-by-step instructions to deploy the microservices architecture on Docker Swarm.

## Prerequisites

- Docker Engine 20.10+ installed on all nodes
- At least 5 nodes (physical machines or VMs) for the swarm cluster
- Network connectivity between all nodes
- SSH access to all nodes (or direct access)

## Architecture Overview

```
Node 1: API Gateway (1 replica)
Node 2: Catalog Service (1 replica)
Node 3: Catalog Service (1 replica)
Node 4: Order Service (1 replica)
Node 5: Order Service (1 replica)
```

## Step-by-Step Setup

### Step 1: Initialize Docker Swarm (On Node 1 - Manager)

1. **SSH into Node 1** (or open terminal on Node 1)

2. **Initialize the Swarm**:
   ```bash
   docker swarm init --advertise-addr <NODE1_IP>
   ```
   
   Replace `<NODE1_IP>` with the actual IP address of Node 1. Example:
   ```bash
   docker swarm init --advertise-addr 192.168.1.10
   ```

3. **Save the join token** that Docker outputs. You'll see something like:
   ```
   docker swarm join --token SWMTKN-1-xxxxx 192.168.1.10:2377
   ```

4. **Verify swarm status**:
   ```bash
   docker node ls
   ```
   
   You should see Node 1 listed as a manager.

### Step 2: Join Worker Nodes

For each worker node (Node 2, 3, 4, 5):

1. **SSH into the node**

2. **Join the swarm** using the token from Step 1:
   ```bash
   docker swarm join --token <WORKER_TOKEN> <MANAGER_IP>:2377
   ```
   
   If you need the worker token again, run this on the manager (Node 1):
   ```bash
   docker swarm join-token worker
   ```

3. **Verify** on the manager node:
   ```bash
   docker node ls
   ```
   
   All 5 nodes should now be visible.

### Step 3: Label Nodes

Label nodes according to where services should run:

**On Node 1 (Manager):**

1. **Label Node 1 for API Gateway**:
   ```bash
   docker node update --label-add gateway=true node1
   ```
   
   (Note: API Gateway uses hostname constraint, but labeling is good practice)

2. **Label Node 2 and 3 for Catalog Service**:
   ```bash
   docker node update --label-add catalog=true node2
   docker node update --label-add catalog=true node3
   ```

3. **Label Node 4 and 5 for Order Service**:
   ```bash
   docker node update --label-add order=true node4
   docker node update --label-add order=true node5
   ```

4. **Verify labels**:
   ```bash
   docker node inspect node1 --pretty
   docker node inspect node2 --pretty
   docker node inspect node3 --pretty
   docker node inspect node4 --pretty
   docker node inspect node5 --pretty
   ```

### Step 4: Verify Node Hostnames

Ensure nodes have the correct hostnames:

**On each node, check hostname:**
```bash
hostname
```

**If hostnames don't match (node1, node2, etc.), update them:**

**On Linux:**
```bash
sudo hostnamectl set-hostname node1  # On node 1
sudo hostnamectl set-hostname node2  # On node 2
# ... and so on
```

**On Windows:**
- Use System Properties or PowerShell:
  ```powershell
  Rename-Computer -NewName "node1"  # On node 1
  Rename-Computer -NewName "node2"  # On node 2
  # ... and so on
  ```
- Restart the node after renaming

**Verify in Docker Swarm:**
```bash
docker node ls
```

### Step 5: Prepare Configuration Files (Important for Volume Mounts)

**⚠️ Important**: The docker-compose.yml uses bind mounts for configuration files. These files must exist on each node where services run.

**Option A: Copy files to each node (Simple approach)**

1. **Copy configuration files to nodes where services will run**:

   **On Node 1** (API Gateway):
   ```bash
   # Ensure these directories exist
   mkdir -p /path/to/Swarm/API-Gateway
   # Copy appsettings.json and ocelot.json to Node 1
   ```

   **On Node 2 and 3** (Catalog Service):
   ```bash
   # On each node
   mkdir -p /path/to/Swarm/Catalog-Service
   # Copy appsettings.json to Node 2 and Node 3
   ```

   **On Node 4 and 5** (Order Service):
   ```bash
   # On each node
   mkdir -p /path/to/Swarm/Order-Service
   # Copy appsettings.json to Node 4 and Node 5
   ```

2. **Ensure the path in docker-compose.yml matches the actual path on each node**

**Option B: Use Docker Configs (Recommended for Production)**

For production, consider using Docker Configs instead of bind mounts. This requires updating docker-compose.yml to use configs:

```yaml
configs:
  api-gateway-appsettings:
    file: ./API-Gateway/appsettings.json
  api-gateway-ocelot:
    file: ./API-Gateway/ocelot.json
  catalog-appsettings:
    file: ./Catalog-Service/appsettings.json
  order-appsettings:
    file: ./Order-Service/appsettings.json

services:
  api-gateway:
    configs:
      - source: api-gateway-appsettings
        target: /app/appsettings.json
      - source: api-gateway-ocelot
        target: /app/ocelot.json
```

**For this guide, we'll use Option A (bind mounts).**

### Step 6: Prepare Docker Images

**Option A: Build images on manager node and push to registry (Recommended)**

1. **On Node 1 (Manager)**, navigate to project directory:
   ```bash
   cd /path/to/Swarm
   ```

2. **Build images**:
   ```bash
   docker build -t your-registry/api-gateway:latest -f API-Gateway/Dockerfile .
   docker build -t your-registry/catalog-service:latest -f Catalog-Service/Dockerfile .
   docker build -t your-registry/order-service:latest -f Order-Service/Dockerfile .
   ```

3. **Push to registry** (Docker Hub, private registry, etc.):
   ```bash
   docker push your-registry/api-gateway:latest
   docker push your-registry/catalog-service:latest
   docker push your-registry/order-service:latest
   ```

4. **Update docker-compose.yml** to use registry images instead of build:
   ```yaml
   services:
     api-gateway:
       image: your-registry/api-gateway:latest
       # Remove build section
   ```

**Option B: Build on each node (Alternative)**

If you don't have a registry, you'll need to:
1. Copy project files to each node
2. Build images on each node
3. This is less efficient but works for testing

### Step 7: Update docker-compose.yml for Registry (If using Option A)

If you pushed images to a registry, update the compose file:

```yaml
services:
  api-gateway:
    image: your-registry/api-gateway:latest
    # Remove or comment out build section
    
  catalog-service:
    image: your-registry/catalog-service:latest
    # Remove or comment out build section
    
  order-service:
    image: your-registry/order-service:latest
    # Remove or comment out build section
```

### Step 8: Deploy the Stack

**On Node 1 (Manager):**

1. **Navigate to project directory**:
   ```bash
   cd /path/to/Swarm
   ```

2. **Deploy the stack**:
   ```bash
   docker stack deploy -c docker-compose.yml microservices
   ```
   
   Replace `microservices` with your desired stack name.

3. **Monitor deployment**:
   ```bash
   docker stack services microservices
   docker stack ps microservices
   ```

### Step 9: Verify Deployment

1. **Check service status**:
   ```bash
   docker service ls
   ```

2. **Check service details**:
   ```bash
   docker service ps api-gateway
   docker service ps catalog-service
   docker service ps order-service
   ```

3. **Verify placement**:
   ```bash
   # API Gateway should be on node1
   docker service ps api-gateway --format "table {{.Name}}\t{{.Node}}\t{{.CurrentState}}"
   
   # Catalog Service should be on node2 and node3
   docker service ps catalog-service --format "table {{.Name}}\t{{.Node}}\t{{.CurrentState}}"
   
   # Order Service should be on node4 and node5
   docker service ps order-service --format "table {{.Name}}\t{{.Node}}\t{{.CurrentState}}"
   ```

4. **Check logs**:
   ```bash
   docker service logs api-gateway
   docker service logs catalog-service
   docker service logs order-service
   ```

5. **Test API Gateway**:
   ```bash
   curl http://<NODE1_IP>:7000/health
   ```

### Step 10: Access Services

- **API Gateway**: `http://<ANY_NODE_IP>:7000`
- Services are accessible from any node in the swarm due to ingress routing

### Step 11: Monitor and Manage

**View all services:**
```bash
docker stack services microservices
```

**Scale services** (if needed):
```bash
docker service scale catalog-service=3  # Scale to 3 replicas
```

**Update service**:
```bash
docker service update --image your-registry/api-gateway:v2 api-gateway
```

**View service logs**:
```bash
docker service logs -f api-gateway
```

**Remove stack**:
```bash
docker stack rm microservices
```

## Troubleshooting

### Services not starting

1. **Check node labels**:
   ```bash
   docker node inspect node2 --pretty | grep -A 10 Labels
   ```

2. **Check hostnames**:
   ```bash
   docker node ls
   ```

3. **Check service logs**:
   ```bash
   docker service logs <service-name>
   ```

### Images not found

- Ensure images are built and available on nodes where services are scheduled
- Use a registry for centralized image management
- Or build images on each node

### Port conflicts

- Ensure port 7000 is available on nodes
- Check firewall rules allow traffic on required ports

### Network issues

- Verify overlay network is created:
  ```bash
  docker network ls
  ```
- Check network connectivity between nodes
- Ensure firewall allows Docker Swarm ports (2377, 7946, 4789)

### Placement constraints not working

- Verify node labels are set correctly
- Check hostnames match exactly (case-sensitive)
- Review service placement:
  ```bash
  docker service ps <service-name> --no-trunc
  ```

## Useful Commands Reference

```bash
# Swarm Management
docker swarm init                    # Initialize swarm
docker swarm join-token worker      # Get worker join token
docker swarm join-token manager     # Get manager join token
docker node ls                      # List all nodes
docker node inspect <node>          # Inspect node details
docker node update --label-add <key>=<value> <node>  # Add label

# Stack Management
docker stack deploy -c docker-compose.yml <stack-name>  # Deploy stack
docker stack ls                     # List stacks
docker stack services <stack-name> # List services in stack
docker stack ps <stack-name>        # List tasks in stack
docker stack rm <stack-name>        # Remove stack

# Service Management
docker service ls                   # List all services
docker service ps <service>         # List tasks for service
docker service logs <service>       # View service logs
docker service scale <service>=<n>   # Scale service
docker service update <service>     # Update service
docker service inspect <service>    # Inspect service

# Network
docker network ls                   # List networks
docker network inspect <network>    # Inspect network
```

## Next Steps

- Set up monitoring (Prometheus, Grafana)
- Configure health checks
- Set up logging aggregation
- Configure secrets management for sensitive data
- Set up rolling updates for zero-downtime deployments

