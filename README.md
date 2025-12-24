# Microservices API Gateway with Docker Swarm

A microservices architecture demonstration using .NET 10.0, Ocelot API Gateway, and Docker Swarm for orchestration. This project showcases how to build a distributed system with automatic service discovery, load balancing, rate limiting, and aggregated Swagger documentation.

## Architecture

```
┌─────────────┐
│   Client    │
└──────┬──────┘
       │
       ▼
┌─────────────────┐
│  API Gateway    │  (Ocelot + SwaggerForOcelot)
│  Port: 7000     │
│  Swagger UI     │
└────────┬────────┘
         │
         ├─────────────────┐
         │                 │
         ▼                 ▼
┌──────────────┐   ┌──────────────┐
│Order Service │   │Catalog      │
│Port: 5000    │   │Service      │
│(2 replicas) │   │Port: 5000   │
│              │   │(2 replicas) │
└──────────────┘   └──────────────┘
         │                 │
         └────────┬────────┘
                  │
                  ▼
         ┌────────────────┐
         │ Docker Swarm   │
         │ Orchestration  │
         │ (Single Node)  │
         └────────────────┘
```

## 📦 Components

### 1. **API Gateway** (`API-Gateway`)
- **Technology**: Ocelot API Gateway with SwaggerForOcelot
- **Port**: 7000
- **Features**:
  - Aggregated Swagger documentation from downstream services
  - Round-robin load balancing
  - Global rate limiting (100 requests/second)
  - Routes requests to downstream services
  - Swagger UI at `http://localhost:7000/swagger`

### 2. **Order Service** (`Order-Service`)
- **Port**: 5000
- **Replicas**: 2 (configured in Docker Swarm)
- **Endpoints**:
  - `POST /api/order` - Create a new order
  - `GET /health` - Health check endpoint
  - `GET /swagger` - Swagger UI (non-production)

### 3. **Catalog Service** (`Catalog-Service`)
- **Port**: 5000
- **Replicas**: 2 (configured in Docker Swarm)
- **Endpoints**:
  - `GET /api/product/{id}` - Get product by ID
  - `GET /health` - Health check endpoint
  - `GET /swagger` - Swagger UI (non-production)

## 🚀 Prerequisites

- **.NET SDK 10.0** or later
- **Docker Desktop** (for Windows/Mac) or **Docker Engine** (for Linux)
- **Docker Swarm** (included with Docker)
- **PowerShell** (for Windows) or **Bash** (for Linux/Mac)

## 📋 Quick Start

### Automated Setup (Recommended)

The easiest way to get started is using the automated setup script:

**Windows (PowerShell):**
```powershell
.\run-app.ps1
```

**Linux/Mac (Bash):**
```bash
./run-app.sh
```

This script will:
1. ✅ Check if Docker is installed and running
2. ✅ Initialize Docker Swarm (if not already initialized)
3. ✅ Label the host node with service labels
4. ✅ Build all Docker images
5. ✅ Deploy the stack as "swarm-test"

### Manual Setup

If you prefer to set up manually:

1. **Initialize Docker Swarm:**
   ```bash
   docker swarm init
   ```

2. **Label the host node:**
   ```powershell
   # Windows
   .\label-host-node.ps1
   ```
   ```bash
   # Linux/Mac
   ./label-host-node.sh
   ```

3. **Build Docker images:**
   ```powershell
   # Windows
   .\build-images.ps1
   ```
   ```bash
   # Linux/Mac
   docker build -t api-gateway:latest -f API-Gateway/Dockerfile .
   docker build -t catalog-service:latest -f Catalog-Service/Dockerfile .
   docker build -t order-service:latest -f Order-Service/Dockerfile .
   ```

4. **Deploy the stack:**
   ```bash
   docker stack deploy -c docker-compose.yml swarm-test
   ```

## 🔌 API Endpoints

### Through API Gateway (Port 7000)

#### Order Service Routes
- **Create Order**: `POST http://localhost:7000/api/order`
  ```json
  {
    "Items": [
      { "ProductId": "1", "Quantity": 2 },
      { "ProductId": "2", "Quantity": 1 }
    ]
  }
  ```

#### Catalog Service Routes
- **Get Product**: `GET http://localhost:7000/api/catalog/product/{id}`
  - Example: `GET http://localhost:7000/api/catalog/product/1`

#### Swagger Documentation
- **Swagger UI**: `http://localhost:7000/swagger`
  - Aggregated documentation from all downstream services
  - Select service from dropdown to view specific API docs

### Direct Service Access (In Swarm Network)

Services are accessible via service names within the Docker Swarm network:
- Order Service: `http://order-service:5000`
- Catalog Service: `http://catalog-service:5000`

## ⚙️ Configuration

### Docker Swarm Node Labels

The host node is labeled with:
- `order_service=true` - For Order Service placement
- `catalog_service=true` - For Catalog Service placement
- `api_gateway=true` - For API Gateway placement

### API Gateway Configuration (`API-Gateway/ocelot.json`)

- **Load Balancing**: Round-robin algorithm
- **Rate Limiting**: 100 requests per second globally
- **Routes**:
  - `/api/order/*` → OrderService (2 replicas)
  - `/api/catalog/*` → CatalogService (2 replicas)
- **Swagger Integration**: SwaggerForOcelot aggregates Swagger docs from downstream services

### Service Deployment (`docker-compose.yml`)

- **API Gateway**: 1 replica on node with `api_gateway=true` label
- **Order Service**: 2 replicas on nodes with `order_service=true` label
- **Catalog Service**: 2 replicas on nodes with `catalog_service=true` label
- **Network**: Overlay network for service communication

## 🧪 Testing

### Test Order Creation
```bash
curl -X POST http://localhost:7000/api/order \
  -H "Content-Type: application/json" \
  -d '{
    "Items": [
      {"ProductId": "1", "Quantity": 2},
      {"ProductId": "2", "Quantity": 1}
    ]
  }'
```

### Test Product Retrieval
```bash
curl http://localhost:7000/api/catalog/product/1
```

### Check Service Health
```bash
# Through API Gateway (if health endpoints are routed)
curl http://localhost:7000/health

# Direct service access (within Swarm network)
docker exec <container-id> curl http://localhost:5000/health
```

### View Swagger Documentation
- Open browser: `http://localhost:7000/swagger`
- Select service from dropdown to view API documentation

## 🔍 Monitoring & Debugging

### Docker Swarm Commands

**View stack services:**
```bash
docker stack services swarm-test
```

**View stack tasks:**
```bash
docker stack ps swarm-test
```

**View service logs:**
```bash
docker service logs swarm-test_api-gateway
docker service logs swarm-test_order-service
docker service logs swarm-test_catalog-service
```

**View service logs (follow):**
```bash
docker service logs -f swarm-test_api-gateway
```

**Scale services:**
```bash
docker service scale swarm-test_catalog-service=3
```

**Remove stack:**
```bash
docker stack rm swarm-test
```

### Check Node Labels
```bash
docker node inspect self --pretty
```

### View Service Placement
```bash
docker service ps swarm-test_api-gateway --no-trunc
docker service ps swarm-test_order-service --no-trunc
docker service ps swarm-test_catalog-service --no-trunc
```

## 🛠️ Key Features

1. **Docker Swarm Orchestration**: High availability with service replication
2. **Service Discovery**: Automatic service discovery via Docker Swarm DNS
3. **Load Balancing**: Round-robin algorithm for distributing requests
4. **Rate Limiting**: Global rate limit of 100 requests/second
5. **Health Checks**: Automatic health monitoring and service restart
6. **Swagger Aggregation**: Unified Swagger documentation via SwaggerForOcelot
7. **Node Placement**: Services placed on specific nodes using labels
8. **Automated Setup**: One-command deployment with `run-app` scripts

## 📁 Project Structure

```
.
├── API-Gateway/              # Ocelot API Gateway
│   ├── ocelot.json          # Gateway routing configuration
│   ├── Program.cs           # Gateway startup
│   ├── Dockerfile
│   └── appsettings.json
├── Order-Service/            # Order microservice
│   ├── Program.cs
│   ├── models/              # Request/Response models
│   ├── appsettings.json
│   └── Dockerfile
├── Catalog-Service/          # Catalog microservice
│   ├── Program.cs
│   ├── appsettings.json
│   └── Dockerfile
├── docker-compose.yml        # Docker Swarm configuration
├── run-app.ps1              # PowerShell setup script
├── run-app.sh               # Bash setup script
├── label-host-node.ps1      # PowerShell node labeling script
├── label-host-node.sh       # Bash node labeling script
├── build-images.ps1         # PowerShell image build script
├── SWARM-SETUP.md           # Detailed Swarm setup guide
└── SWARM-QUICK-START.md     # Quick reference guide
```

## 📜 Available Scripts

### `run-app.ps1` / `run-app.sh`
Complete automated setup script that:
- Checks Docker installation
- Initializes Docker Swarm
- Labels the host node
- Builds Docker images
- Deploys the stack

### `label-host-node.ps1` / `label-host-node.sh`
Labels the current Docker Swarm node with:
- `order_service=true`
- `catalog_service=true`
- `api_gateway=true`

### `build-images.ps1`
Builds all required Docker images:
- `api-gateway:latest`
- `catalog-service:latest`
- `order-service:latest`

## 🐛 Troubleshooting

### Services not starting
- Check node labels: `docker node inspect self --pretty`
- Verify images are built: `docker images`
- Check service logs: `docker service logs <service-name>`

### Images not found
- Build images first: `.\build-images.ps1` or manually build each image
- Ensure images are tagged correctly (e.g., `api-gateway:latest`)

### Port conflicts
- Ensure port 7000 is available for API Gateway
- Check if other services are using the same ports

### Swagger not loading
- Verify downstream services have Swagger enabled
- Check that services are accessible: `docker service ps swarm-test_<service>`
- View API Gateway logs: `docker service logs swarm-test_api-gateway`

### Placement constraints not working
- Verify node labels are set: `docker node inspect self --pretty`
- Check service placement: `docker service ps <service-name> --no-trunc`

## 📚 Technologies Used

- **.NET 10.0**: Application framework
- **Ocelot 24.0.1**: API Gateway
- **MMLib.SwaggerForOcelot 9.0.0**: Swagger aggregation for Ocelot
- **Swashbuckle.AspNetCore 10.0.1**: Swagger/OpenAPI documentation
- **Docker Swarm**: Container orchestration
- **Docker Compose**: Service definition

## 📝 Notes

- All services run on port 5000 internally (except API Gateway on 7000)
- Services are accessible via service names within Docker Swarm network
- Swagger UI is available in non-production environments
- Rate limiting applies globally to all requests through the API Gateway
- Services automatically restart on failure (configured in docker-compose.yml)

## 🔗 Useful Links

- [Ocelot Documentation](https://ocelot.readthedocs.io/)
- [Docker Swarm Documentation](https://docs.docker.com/engine/swarm/)
- [SwaggerForOcelot GitHub](https://github.com/Burgyn/MMLib.SwaggerForOcelot)
- [Docker Compose Documentation](https://docs.docker.com/compose/)

## 📖 Additional Documentation

- **SWARM-SETUP.md**: Detailed step-by-step guide for Docker Swarm setup
- **SWARM-QUICK-START.md**: Quick reference checklist for deployment

---

**Happy Coding! 🚀**
