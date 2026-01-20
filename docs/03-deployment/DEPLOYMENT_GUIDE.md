# 🚀 BECKN-ONIX Deployment Guide

## 📋 Current Status

### ✅ What's Working (BECKN-ONIX Adapter)
- ✅ All routing configured correctly
- ✅ Messages flowing BAP ↔ BPP
- ✅ Adapter healthy and running locally
- ✅ Configuration files ready

### ⏳ What You Need to Do

1. **Backend Implementation** (Your responsibility)
   - ✅ BAP Backend (port 4001): Implement callback endpoints
   - ✅ BPP Backend (port 4002): Implement request endpoints

2. **Deployment** (Your responsibility)
   - ✅ Deploy BECKN-ONIX adapter on your infrastructure
   - ✅ Deploy Redis (for caching)
   - ✅ Deploy Vault (for key management) - OR use production key manager
   - ✅ Configure production settings

---

## 🏗️ Deployment Architecture

### Option 1: Docker Compose (Recommended for Start)

```
┌─────────────────────────────────────────┐
│         Your Server/Instance             │
│                                         │
│  ┌──────────────┐  ┌──────────────┐   │
│  │   Redis      │  │   Vault      │   │
│  │  (Port 6379) │  │  (Port 8200) │   │
│  └──────────────┘  └──────────────┘   │
│                                         │
│  ┌──────────────────────────────────┐  │
│  │   BECKN-ONIX Adapter            │  │
│  │   (Port 8081)                   │  │
│  └──────────────────────────────────┘  │
│                                         │
│  ┌──────────────┐  ┌──────────────┐   │
│  │ BAP Backend  │  │ BPP Backend  │   │
│  │  (Port 4001) │  │  (Port 4002) │   │
│  └──────────────┘  └──────────────┘   │
└─────────────────────────────────────────┘
```

### Option 2: Kubernetes (For Production Scale)

```
┌─────────────────────────────────────────┐
│         Kubernetes Cluster              │
│                                         │
│  ┌──────────────┐  ┌──────────────┐   │
│  │   Redis      │  │   Vault       │   │
│  │   Service    │  │   Service     │   │
│  └──────────────┘  └──────────────┘   │
│                                         │
│  ┌──────────────────────────────────┐  │
│  │   BECKN-ONIX Adapter Deployment  │  │
│  │   (Service + ConfigMap)         │  │
│  └──────────────────────────────────┘  │
│                                         │
│  ┌──────────────┐  ┌──────────────┐   │
│  │ BAP Backend  │  │ BPP Backend  │   │
│  │  Deployment  │  │  Deployment  │   │
│  └──────────────┘  └──────────────┘   │
└─────────────────────────────────────────┘
```

---

## 📦 Deployment Steps

### Step 1: Prepare Your Server

**Requirements:**
- Linux server (Ubuntu 20.04+ recommended)
- Docker & Docker Compose installed
- At least 2GB RAM
- Ports available: 8081 (adapter), 6379 (Redis), 8200 (Vault)

**Install Docker:**
```bash
# Ubuntu/Debian
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
```

---

### Step 2: Clone and Setup BECKN-ONIX

```bash
# Clone the repository
git clone <your-beckn-onix-repo-url>
cd beckn-onix

# Build the adapter
go build -o onix-adapter ./cmd/adapter

# Or use the pre-built binary if available
```

---

### Step 3: Create Production Configuration

Create `config/production.yaml`:

```yaml
appName: "onix-production"
log:
  level: info  # Use 'info' for production, 'debug' for troubleshooting
  destinations:
    - type: stdout
  contextKeys:
    - transaction_id
    - message_id
    - subscriber_id
    - module_id

http:
  port: 8081
  timeout:
    read: 30
    write: 30
    idle: 30

pluginManager:
  root: ./plugins

modules:
  - name: bapTxnReceiver
    path: /bap/receiver/
    handler:
      type: std
      role: bap
      httpClientConfig:
        maxIdleConns: 1000
        maxIdleConnsPerHost: 200
        idleConnTimeout: 300s
        responseHeaderTimeout: 5s
      plugins:
        registry:
          id: registry
          config:
            url: http://YOUR_REGISTRY_URL:3030/subscribers  # Update with your registry
            retry_max: 3
            retry_wait_min: 100ms
            retry_wait_max: 500ms
        keyManager:
          id: simplekeymanager  # Or use vaultkeymanager for production
          config:
            networkParticipant: YOUR_BAP_ID  # Your actual BAP network ID
            keyId: YOUR_BAP_KEY_ID
            signingPrivateKey: YOUR_PRIVATE_KEY
            signingPublicKey: YOUR_PUBLIC_KEY
            encrPrivateKey: YOUR_ENCR_PRIVATE_KEY
            encrPublicKey: YOUR_ENCR_PUBLIC_KEY
        cache:
          id: cache
          config:
            addr: redis:6379  # Use service name in Docker, or IP in bare metal
        schemaValidator:
          id: schemavalidator
          config:
            schemaDir: ./schemas
        signValidator:
          id: signvalidator
        router:
          id: router
          config:
            routingConfig: ./config/production-routing.yaml
        middleware:
          - id: reqpreprocessor
            config:
              uuidKeys: transaction_id,message_id
              role: bap
      steps:
        - addRoute
        - validateSign  # Enable for production

  # ... (similar for other modules: bapTxnCaller, bppTxnReceiver, bppTxnCaller)
```

---

### Step 4: Create Production Routing Files

**`config/production-routing.yaml`** (BAP Receiver):
```yaml
routingRules:
  - domain: "onest:jobs"
    version: "1.0.0"
    targetType: "url"
    target:
      url: "http://YOUR_BAP_BACKEND_IP:4001/api/beckn/bap/callbacks"
    endpoints:
      - on_search
      - on_select
      - on_init
      - on_confirm
      - on_status
      - on_cancel
      - on_update
```

**`config/production-routing-BAPCaller.yaml`**:
```yaml
routingRules:
  - domain: "onest:jobs"
    version: "1.0.0"
    targetType: "url"
    target:
      url: "http://YOUR_BPP_ADAPTER_IP:8081/bpp/receiver"  # Or gateway URL
    endpoints:
      - search
      - select
      - init
      - confirm
      - status
      - cancel
      - update
```

**`config/production-routing-BPPReceiver.yaml`**:
```yaml
routingRules:
  - domain: "onest:jobs"
    version: "1.0.0"
    targetType: "url"
    target:
      url: "http://YOUR_BPP_BACKEND_IP:4002/api/beckn/bpp/requests"
    endpoints:
      - search
      - select
      - init
      - confirm
      - status
      - cancel
      - update
```

---

### Step 5: Create Docker Compose for Production

**`docker-compose-production.yml`**:

```yaml
version: '3.8'

services:
  redis:
    image: redis:7-alpine
    container_name: redis-beckn
    ports:
      - "6379:6379"
    volumes:
      - redis-data:/data
    command: redis-server --appendonly yes
    restart: unless-stopped
    networks:
      - beckn_network

  vault:
    image: hashicorp/vault:latest
    container_name: vault-beckn
    ports:
      - "8200:8200"
    environment:
      VAULT_DEV_ROOT_TOKEN_ID: "your-root-token"  # Change in production!
      VAULT_DEV_LISTEN_ADDRESS: "0.0.0.0:8200"
    cap_add:
      - IPC_LOCK
    volumes:
      - vault-data:/vault/file
    restart: unless-stopped
    networks:
      - beckn_network

  onix-adapter:
    build:
      context: .
      dockerfile: Dockerfile.adapter
    container_name: onix-adapter
    ports:
      - "8081:8081"
    volumes:
      - ./config:/app/config:ro
      - ./plugins:/app/plugins:ro
      - ./schemas:/app/schemas:ro
    environment:
      - CONFIG_PATH=/app/config/production.yaml
    depends_on:
      - redis
      - vault
    restart: unless-stopped
    networks:
      - beckn_network

volumes:
  redis-data:
  vault-data:

networks:
  beckn_network:
    driver: bridge
```

---

### Step 6: Deploy

```bash
# Start all services
docker compose -f docker-compose-production.yml up -d

# Check logs
docker compose -f docker-compose-production.yml logs -f onix-adapter

# Check health
curl http://localhost:8081/health
```

---

## 🔐 Production Security Checklist

- [ ] Change default Vault root token
- [ ] Use production key manager (Vault or secure key storage)
- [ ] Enable SSL/TLS for all services
- [ ] Configure firewall rules
- [ ] Set up monitoring and logging
- [ ] Configure backup for Redis and Vault
- [ ] Use environment variables for sensitive config
- [ ] Enable signature validation
- [ ] Configure proper network participant IDs
- [ ] Set up rate limiting
- [ ] Configure CORS if needed

---

## 🌐 Network Configuration

### Internal Network (Docker)
- Services communicate via service names: `redis`, `vault`
- Adapter can reach backends via `host.docker.internal` or backend IP

### External Access
- **BECKN-ONIX Adapter**: Expose port 8081 (or use reverse proxy)
- **Your Backends**: Expose ports 4001 (BAP) and 4002 (BPP)
- **Registry**: If self-hosting, expose registry port

### Reverse Proxy (Recommended)

Use Nginx or Traefik:

```nginx
# /etc/nginx/sites-available/beckn-onix
server {
    listen 80;
    server_name your-domain.com;

    location / {
        proxy_pass http://localhost:8081;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
```

---

## 📊 Monitoring

### Health Checks
```bash
# Adapter health
curl http://localhost:8081/health

# Redis health
redis-cli ping

# Vault health
curl http://localhost:8200/v1/sys/health
```

### Logs
```bash
# Adapter logs
docker logs -f onix-adapter

# All services
docker compose -f docker-compose-production.yml logs -f
```

---

## 🔄 Updates and Maintenance

### Update BECKN-ONIX
```bash
# Pull latest code
git pull

# Rebuild
go build -o onix-adapter ./cmd/adapter

# Restart
docker compose -f docker-compose-production.yml restart onix-adapter
```

### Backup
```bash
# Backup Redis
docker exec redis-beckn redis-cli SAVE
docker cp redis-beckn:/data/dump.rdb ./backup/

# Backup Vault
docker exec vault-beckn vault operator unseal
# Then backup vault data volume
```

---

## 🆘 Troubleshooting

### Adapter won't start
- Check logs: `docker logs onix-adapter`
- Verify config file path
- Check Redis and Vault are running

### Can't reach backends
- Verify backend URLs in routing config
- Check network connectivity
- Use `host.docker.internal` for Docker → Host communication

### Signature validation fails
- Verify keys are correct
- Check registry is accessible
- Ensure subscriber IDs match

---

## 📚 Additional Resources

- **Setup Guide**: `WORKING_SETUP_GUIDE.md`
- **Backend Integration**: `BACKEND_INTEGRATION_GUIDE.md`
- **BPP Provider Guide**: `BPP_PROVIDER_BACKEND_GUIDE.md`
- **Official Docs**: Check BECKN-ONIX repository documentation

---

## ✅ Summary

**Yes, you need to deploy BECKN-ONIX on your infrastructure!**

1. ✅ **Adapter is working** - Routing configured correctly
2. ⏳ **Backends need implementation** - Your BAP/BPP backends need endpoints
3. ⏳ **Deployment needed** - Deploy adapter, Redis, Vault on your server

**Recommended Approach:**
1. First: Implement backend endpoints locally
2. Then: Deploy BECKN-ONIX on your server
3. Finally: Connect everything and test end-to-end

Good luck! 🚀



