# 🚀 Simplified Production Setup Guide

This guide provides **simplified, automated steps** for deploying BECKN-ONIX to production.

## 📋 Quick Checklist

- [ ] Prerequisites installed
- [ ] Subscriber IDs from ONEST
- [ ] Keys generated/registered
- [ ] Production config created
- [ ] Services deployed
- [ ] Health checks passing
- [ ] Monitoring configured

## ⚡ Automated Setup (Recommended)

### Option 1: Docker Compose (Simplest)

**One command setup:**

```bash
# Run the automated production setup script
./scripts/deployment/setup-production.sh
```

This script will:
1. ✅ Check prerequisites
2. ✅ Generate production config
3. ✅ Setup Vault with keys
4. ✅ Deploy all services
5. ✅ Run health checks

### Option 2: Manual Step-by-Step

Follow the steps below if you prefer manual control.

---

## 📝 Step-by-Step Setup

### Step 1: Prerequisites (5 minutes)

```bash
# Check Docker
docker --version  # Should be 20.10+

# Check Docker Compose
docker compose version  # Should be 2.0+

# Check if ports are available
./scripts/deployment/check-ports.sh
```

### Step 2: Generate Production Config (2 minutes)

```bash
# Use the config generator
./scripts/deployment/generate-production-config.sh

# This creates:
# - config/production.yaml
# - config/production-routing.yaml
# - .env.production
```

**What you'll need to provide:**
- Your BAP subscriber ID (from ONEST)
- Your BPP subscriber ID (from ONEST)
- Your backend URLs
- Redis/Vault/RabbitMQ addresses

### Step 3: Setup Keys in Vault (3 minutes)

```bash
# Automated Vault setup
./scripts/deployment/setup-vault-production.sh

# This will:
# - Start Vault container
# - Configure AppRole auth
# - Store your keys
# - Generate credentials
```

**Or manually:**

```bash
# Start Vault
docker run -d \
  --name vault-prod \
  --cap-add=IPC_LOCK \
  -p 8200:8200 \
  -e 'VAULT_DEV_ROOT_TOKEN_ID=root' \
  hashicorp/vault:latest

# Wait for Vault
sleep 5

# Setup keys
export VAULT_ADDR='http://localhost:8200'
vault login token=root
vault secrets enable -path=beckn kv-v2

# Store your keys (replace with actual keys)
vault kv put beckn/keys/bap \
  private_key="YOUR_BAP_PRIVATE_KEY" \
  public_key="YOUR_BAP_PUBLIC_KEY"

vault kv put beckn/keys/bpp \
  private_key="YOUR_BPP_PRIVATE_KEY" \
  public_key="YOUR_BPP_PUBLIC_KEY"
```

### Step 4: Deploy Services (2 minutes)

```bash
# Build and deploy
cd install
docker compose -f docker-compose-production.yml up -d

# Check status
docker compose -f docker-compose-production.yml ps
```

### Step 5: Verify (1 minute)

```bash
# Health check
curl http://localhost:8081/health

# Check logs
docker compose -f install/docker-compose-production.yml logs -f onix-adapter
```

---

## 🔧 Configuration Files

### Production Config Template

The script generates `config/production.yaml` with:

```yaml
appName: "beckn-onix-prod"
log:
  level: info
  destinations:
    - type: file
      config:
        filename: /var/log/beckn-onix/app.log
        maxSize: 100
        maxBackups: 10
        maxAge: 30
    - type: stdout
http:
  port: 8081
  tls:
    enabled: true  # Enable for production
    certFile: /etc/ssl/certs/server.crt
    keyFile: /etc/ssl/private/server.key
modules:
  # Your modules with production settings
  - name: bapTxnReceiver
    handler:
      plugins:
        keyManager:
          id: keymanager  # Use keymanager (not simplekeymanager)
          config:
            vaultAddr: ${VAULT_ADDR}
            kvVersion: v2
        cache:
          id: cache
          config:
            addr: ${REDIS_ADDR}
            password: ${REDIS_PASSWORD}
      steps:
        - validateSign  # Enable for production
        - addRoute
        - validateSchema
        - cache
```

### Environment Variables

`.env.production` template:

```bash
# Vault
VAULT_ADDR=https://vault.yourdomain.com:8200
VAULT_ROLE_ID=your-role-id
VAULT_SECRET_ID=your-secret-id

# Redis
REDIS_ADDR=redis.yourdomain.com:6379
REDIS_PASSWORD=your-redis-password

# RabbitMQ (optional)
RABBITMQ_ADDR=rabbitmq.yourdomain.com:5671
RABBITMQ_USER=beckn_user
RABBITMQ_PASS=your-rabbitmq-password

# Application
LOG_LEVEL=info
CONFIG_FILE=/app/config/production.yaml
```

---

## 🐳 Docker Compose Production

The script generates `install/docker-compose-production.yml`:

```yaml
version: '3.8'

services:
  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"
    volumes:
      - redis-data:/data
    command: redis-server --appendonly yes --requirepass ${REDIS_PASSWORD}

  vault:
    image: hashicorp/vault:latest
    ports:
      - "8200:8200"
    cap_add:
      - IPC_LOCK
    environment:
      VAULT_DEV_ROOT_TOKEN_ID: root
    volumes:
      - vault-data:/vault/file

  rabbitmq:
    image: rabbitmq:3-management
    ports:
      - "5672:5672"
      - "15672:15672"
    environment:
      RABBITMQ_DEFAULT_USER: ${RABBITMQ_USER}
      RABBITMQ_DEFAULT_PASS: ${RABBITMQ_PASS}
    volumes:
      - rabbitmq-data:/var/lib/rabbitmq

  beckn-onix:
    image: beckn-onix:latest
    build:
      context: ..
      dockerfile: Dockerfile.adapter-with-plugins
    ports:
      - "8081:8081"
    depends_on:
      - redis
      - vault
      - rabbitmq
    environment:
      CONFIG_FILE: /app/config/production.yaml
      VAULT_ADDR: http://vault:8200
      VAULT_ROLE_ID: ${VAULT_ROLE_ID}
      VAULT_SECRET_ID: ${VAULT_SECRET_ID}
      REDIS_ADDR: redis:6379
      REDIS_PASSWORD: ${REDIS_PASSWORD}
      RABBITMQ_ADDR: rabbitmq:5672
      RABBITMQ_USER: ${RABBITMQ_USER}
      RABBITMQ_PASS: ${RABBITMQ_PASS}
    volumes:
      - ../config:/app/config
      - ../schemas:/app/schemas
    restart: always

volumes:
  redis-data:
  vault-data:
  rabbitmq-data:
```

---

## 🔐 Security Checklist

Before going live:

- [ ] **TLS Enabled**: HTTPS with valid certificates
- [ ] **Vault Secured**: Production Vault (not dev mode)
- [ ] **Redis Password**: Strong password set
- [ ] **RabbitMQ Password**: Strong password set
- [ ] **Keys Secured**: Keys stored in Vault (not config files)
- [ ] **Signing Enabled**: All signing steps enabled
- [ ] **Validation Enabled**: Schema and signature validation enabled
- [ ] **Firewall**: Only necessary ports exposed
- [ ] **Monitoring**: Logging and metrics configured
- [ ] **Backup**: Backup strategy for Redis/Vault

---

## 📊 Monitoring

### Health Checks

```bash
# Adapter health
curl https://your-domain.com/health

# Redis
docker exec redis redis-cli ping

# Vault
curl https://vault.yourdomain.com/v1/sys/health
```

### Logs

```bash
# View logs
docker compose -f install/docker-compose-production.yml logs -f onix-adapter

# Follow specific service
docker logs -f onix-adapter
```

### Metrics (Optional)

Configure Prometheus/Grafana for:
- Request rates
- Error rates
- Response times
- Resource usage

---

## 🔄 Updates & Maintenance

### Update Configuration

```bash
# Edit config
vim config/production.yaml

# Restart adapter
docker compose -f install/docker-compose-production.yml restart onix-adapter
```

### Update Application

```bash
# Pull latest code
git pull

# Rebuild
docker compose -f install/docker-compose-production.yml build

# Restart
docker compose -f install/docker-compose-production.yml up -d
```

### Backup

```bash
# Backup Redis
docker exec redis redis-cli --rdb /data/dump.rdb

# Backup Vault
vault operator unseal
vault read -format=json secret/data/beckn/keys > vault-backup.json
```

---

## 🚨 Troubleshooting

### Service Not Starting

```bash
# Check logs
docker compose -f install/docker-compose-production.yml logs onix-adapter

# Check status
docker compose -f install/docker-compose-production.yml ps

# Restart
docker compose -f install/docker-compose-production.yml restart onix-adapter
```

### Vault Connection Issues

```bash
# Check Vault
curl http://localhost:8200/v1/sys/health

# Verify credentials
vault login -method=approle \
  role_id=${VAULT_ROLE_ID} \
  secret_id=${VAULT_SECRET_ID}
```

### Redis Connection Issues

```bash
# Test connection
docker exec redis redis-cli -a ${REDIS_PASSWORD} ping

# Check password
docker compose -f install/docker-compose-production.yml exec redis redis-cli CONFIG GET requirepass
```

---

## 📚 Next Steps

1. ✅ Complete production setup
2. ✅ Test with ONEST network
3. ✅ Configure monitoring
4. ✅ Setup backups
5. ✅ Document runbooks

---

## 🆘 Need Help?

- Check logs: `docker compose logs -f onix-adapter`
- Review config: `config/production.yaml`
- Test health: `curl http://localhost:8081/health`
- See troubleshooting: `docs/03-deployment/DEPLOYMENT_GUIDE.md`

---

**Last Updated**: November 2025  
**Status**: Production Ready ✅

