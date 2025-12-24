# Docker Swarm Quick Start Checklist

## Pre-Deployment Checklist

- [ ] Docker Engine 20.10+ installed on all 5 nodes
- [ ] Network connectivity between all nodes verified
- [ ] SSH/access to all nodes configured
- [ ] Node hostnames set correctly (node1, node2, node3, node4, node5)

## Deployment Steps

### 1. Initialize Swarm
```bash
# On Node 1 (Manager)
docker swarm init --advertise-addr <NODE1_IP>
```

### 2. Join Worker Nodes
```bash
# On Node 2, 3, 4, 5
docker swarm join --token <WORKER_TOKEN> <MANAGER_IP>:2377
```

### 3. Label Nodes
```bash
# On Node 1 (Manager)
docker node update --label-add catalog=true node2
docker node update --label-add catalog=true node3
docker node update --label-add order=true node4
docker node update --label-add order=true node5
```

### 4. Copy Configuration Files
- [ ] Copy `API-Gateway/appsettings.json` and `ocelot.json` to Node 1
- [ ] Copy `Catalog-Service/appsettings.json` to Node 2 and Node 3
- [ ] Copy `Order-Service/appsettings.json` to Node 4 and Node 5
- [ ] Verify file paths match docker-compose.yml

### 5. Build and Push Images (or build on each node)
```bash
# Option A: Build and push to registry
docker build -t registry/api-gateway:latest -f API-Gateway/Dockerfile .
docker build -t registry/catalog-service:latest -f Catalog-Service/Dockerfile .
docker build -t registry/order-service:latest -f Order-Service/Dockerfile .
docker push registry/api-gateway:latest
docker push registry/catalog-service:latest
docker push registry/order-service:latest
```

### 6. Deploy Stack
```bash
# On Node 1 (Manager)
cd /path/to/Swarm
docker stack deploy -c docker-compose.yml microservices
```

### 7. Verify Deployment
```bash
# Check services
docker service ls

# Check placement
docker service ps api-gateway
docker service ps catalog-service
docker service ps order-service

# Check logs
docker service logs api-gateway
```

## Verification Commands

```bash
# List all nodes
docker node ls

# List all services
docker service ls

# Check service placement
docker service ps <service-name>

# View service logs
docker service logs -f <service-name>

# Test API Gateway
curl http://<NODE_IP>:7000/health
```

## Common Issues

| Issue | Solution |
|-------|----------|
| Service not starting | Check node labels: `docker node inspect <node> --pretty` |
| Image not found | Build images or push to registry accessible by all nodes |
| Volume mount error | Ensure config files exist on target nodes |
| Port conflict | Check if port 7000 is available |
| Placement constraint failed | Verify hostnames and labels match exactly |

## Quick Reference

```bash
# Swarm
docker swarm init
docker swarm join-token worker
docker node ls
docker node update --label-add <key>=<value> <node>

# Stack
docker stack deploy -c docker-compose.yml <name>
docker stack ls
docker stack services <name>
docker stack ps <name>
docker stack rm <name>

# Service
docker service ls
docker service ps <service>
docker service logs <service>
docker service scale <service>=<n>
docker service update <service>
```

