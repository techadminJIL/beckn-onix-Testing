#!/bin/bash

# Automated Production Setup Script for BECKN-ONIX
# This script automates the production deployment process

set -e  # Exit on error

echo "🚀 BECKN-ONIX Production Setup"
echo "=============================="
echo ""

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# Get script directory and repo root
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
cd "$REPO_ROOT"

# Step 1: Check Prerequisites
echo -e "${YELLOW}Step 1: Checking prerequisites...${NC}"

if ! command -v docker &> /dev/null; then
    echo -e "${RED}❌ Docker not found. Please install Docker${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Docker found${NC}"

if ! command -v docker compose &> /dev/null && ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}❌ Docker Compose not found${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Docker Compose found${NC}"

if ! docker info &> /dev/null; then
    echo -e "${RED}❌ Docker daemon not running${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Docker daemon running${NC}"

echo ""

# Step 2: Collect Configuration
echo -e "${YELLOW}Step 2: Collecting production configuration...${NC}"
echo ""

read -p "Enter your BAP Subscriber ID (from ONEST): " BAP_SUBSCRIBER_ID
read -p "Enter your BPP Subscriber ID (from ONEST): " BPP_SUBSCRIBER_ID
read -p "Enter your Seeker Backend URL (e.g., https://api.yourdomain.com): " SEEKER_BACKEND_URL
read -p "Enter your Provider Backend URL (e.g., https://api.yourdomain.com): " PROVIDER_BACKEND_URL
read -p "Enter Redis address (default: redis:6379): " REDIS_ADDR
REDIS_ADDR=${REDIS_ADDR:-redis:6379}
read -p "Enter Redis password (or press Enter for none): " REDIS_PASSWORD
read -p "Enter Vault address (default: http://vault:8200): " VAULT_ADDR
VAULT_ADDR=${VAULT_ADDR:-http://vault:8200}
read -p "Enter RabbitMQ address (default: rabbitmq:5672): " RABBITMQ_ADDR
RABBITMQ_ADDR=${RABBITMQ_ADDR:-rabbitmq:5672}
read -p "Enter RabbitMQ username (default: admin): " RABBITMQ_USER
RABBITMQ_USER=${RABBITMQ_USER:-admin}
read -s -p "Enter RabbitMQ password: " RABBITMQ_PASS
echo ""

echo ""
echo -e "${GREEN}✅ Configuration collected${NC}"
echo ""

# Step 3: Generate Production Config
echo -e "${YELLOW}Step 3: Generating production configuration...${NC}"

# Create production config from local-simple.yaml
if [ ! -f "config/production.yaml" ]; then
    cp config/local-simple.yaml config/production.yaml
    
    # Update config for production
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS sed
        sed -i '' "s/appName:.*/appName: \"beckn-onix-prod\"/" config/production.yaml
        sed -i '' "s/level:.*/level: info/" config/production.yaml
        sed -i '' "s/networkParticipant: bap-network/networkParticipant: ${BAP_SUBSCRIBER_ID}/g" config/production.yaml
        sed -i '' "s/networkParticipant: bpp-network/networkParticipant: ${BPP_SUBSCRIBER_ID}/g" config/production.yaml
        sed -i '' "s/# - validateSign/- validateSign/g" config/production.yaml
        sed -i '' "s/# - sign/- sign/g" config/production.yaml
    else
        # Linux sed
        sed -i "s/appName:.*/appName: \"beckn-onix-prod\"/" config/production.yaml
        sed -i "s/level:.*/level: info/" config/production.yaml
        sed -i "s/networkParticipant: bap-network/networkParticipant: ${BAP_SUBSCRIBER_ID}/g" config/production.yaml
        sed -i "s/networkParticipant: bpp-network/networkParticipant: ${BPP_SUBSCRIBER_ID}/g" config/production.yaml
        sed -i "s/# - validateSign/- validateSign/g" config/production.yaml
        sed -i "s/# - sign/- sign/g" config/production.yaml
    fi
    
    echo -e "${GREEN}✅ Production config created: config/production.yaml${NC}"
else
    echo -e "${YELLOW}⚠️  Production config already exists, skipping...${NC}"
fi

# Create production routing configs
if [ ! -f "config/production-routing.yaml" ]; then
    cp config/local-simple-routing.yaml config/production-routing.yaml
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s|url:.*api/beckn/bap/callbacks|url: \"${SEEKER_BACKEND_URL}/api/beckn/bap/callbacks\"|g" config/production-routing.yaml
    else
        sed -i "s|url:.*api/beckn/bap/callbacks|url: \"${SEEKER_BACKEND_URL}/api/beckn/bap/callbacks\"|g" config/production-routing.yaml
    fi
    echo -e "${GREEN}✅ Production routing config created${NC}"
fi

if [ ! -f "config/production-routing-BPPReceiver.yaml" ]; then
    cp config/local-simple-routing-BPPReceiver.yaml config/production-routing-BPPReceiver.yaml
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s|url:.*api/beckn/bpp/requests|url: \"${PROVIDER_BACKEND_URL}/api/beckn/bpp/requests\"|g" config/production-routing-BPPReceiver.yaml
    else
        sed -i "s|url:.*api/beckn/bpp/requests|url: \"${PROVIDER_BACKEND_URL}/api/beckn/bpp/requests\"|g" config/production-routing-BPPReceiver.yaml
    fi
    echo -e "${GREEN}✅ Production BPP routing config created${NC}"
fi

# Create .env.production
cat > .env.production <<EOF
# Vault Configuration
VAULT_ADDR=${VAULT_ADDR}
VAULT_ROLE_ID=\${VAULT_ROLE_ID}
VAULT_SECRET_ID=\${VAULT_SECRET_ID}

# Redis Configuration
REDIS_ADDR=${REDIS_ADDR}
REDIS_PASSWORD=${REDIS_PASSWORD}

# RabbitMQ Configuration
RABBITMQ_ADDR=${RABBITMQ_ADDR}
RABBITMQ_USER=${RABBITMQ_USER}
RABBITMQ_PASS=${RABBITMQ_PASS}

# Application Configuration
LOG_LEVEL=info
CONFIG_FILE=/app/config/production.yaml
EOF

echo -e "${GREEN}✅ Environment file created: .env.production${NC}"
echo ""

# Step 4: Build Docker Image
echo -e "${YELLOW}Step 4: Building Docker image...${NC}"

if [ ! -f "Dockerfile.adapter-with-plugins" ]; then
    echo -e "${RED}❌ Dockerfile.adapter-with-plugins not found${NC}"
    exit 1
fi

# Build plugins first
if [ ! -d "plugins" ] || [ -z "$(ls -A plugins/*.so 2>/dev/null)" ]; then
    echo "Building plugins..."
    ./install/build-plugins.sh
fi

# Build Docker image
echo "Building Docker image (this may take a few minutes)..."
docker build -f Dockerfile.adapter-with-plugins -t beckn-onix:latest .

echo -e "${GREEN}✅ Docker image built${NC}"
echo ""

# Step 5: Create Docker Compose Production File
echo -e "${YELLOW}Step 5: Creating production Docker Compose file...${NC}"

cat > install/docker-compose-production.yml <<EOF
version: '3.8'

services:
  redis:
    image: redis:7-alpine
    container_name: redis-prod
    ports:
      - "6379:6379"
    volumes:
      - redis-data:/data
    command: redis-server --appendonly yes ${REDIS_PASSWORD:+--requirepass $REDIS_PASSWORD}
    networks:
      - beckn_network
    restart: always
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 10s
      timeout: 3s
      retries: 5

  vault:
    image: hashicorp/vault:latest
    container_name: vault-prod
    cap_add:
      - IPC_LOCK
    ports:
      - "8200:8200"
    environment:
      VAULT_DEV_ROOT_TOKEN_ID: root
      VAULT_DEV_LISTEN_ADDRESS: 0.0.0.0:8200
    command: server -dev -dev-root-token-id=root
    volumes:
      - vault-data:/vault/file
    networks:
      - beckn_network
    restart: always

  rabbitmq:
    image: rabbitmq:3-management
    container_name: rabbitmq-prod
    ports:
      - "5672:5672"
      - "15672:15672"
    environment:
      RABBITMQ_DEFAULT_USER: ${RABBITMQ_USER}
      RABBITMQ_DEFAULT_PASS: ${RABBITMQ_PASS}
    volumes:
      - rabbitmq-data:/var/lib/rabbitmq
    networks:
      - beckn_network
    restart: always
    healthcheck:
      test: rabbitmq-diagnostics -q ping
      interval: 10s
      timeout: 3s
      retries: 5

  beckn-onix:
    image: beckn-onix:latest
    container_name: onix-adapter-prod
    ports:
      - "8081:8081"
    depends_on:
      redis:
        condition: service_healthy
      vault:
        condition: service_started
      rabbitmq:
        condition: service_healthy
    environment:
      CONFIG_FILE: /app/config/production.yaml
      VAULT_ADDR: ${VAULT_ADDR}
      VAULT_TOKEN: root
      REDIS_ADDR: redis:6379
      REDIS_PASSWORD: ${REDIS_PASSWORD}
      RABBITMQ_ADDR: rabbitmq:5672
      RABBITMQ_USER: ${RABBITMQ_USER}
      RABBITMQ_PASS: ${RABBITMQ_PASS}
    volumes:
      - ../config:/app/config
      - ../schemas:/app/schemas
    networks:
      - beckn_network
    restart: always
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8081/health"]
      interval: 30s
      timeout: 10s
      retries: 3

volumes:
  redis-data:
  vault-data:
  rabbitmq-data:

networks:
  beckn_network:
    name: beckn_network
    driver: bridge
EOF

echo -e "${GREEN}✅ Docker Compose file created${NC}"
echo ""

# Step 6: Setup Vault
echo -e "${YELLOW}Step 6: Setting up Vault...${NC}"

cd install
docker compose -f docker-compose-production.yml up -d vault
sleep 5

# Setup Vault keys (if keys provided)
read -p "Do you want to setup keys in Vault now? (y/n): " SETUP_VAULT
if [ "$SETUP_VAULT" = "y" ]; then
    echo "Setting up Vault keys..."
    export VAULT_ADDR='http://localhost:8200'
    vault login token=root 2>/dev/null || true
    vault secrets enable -path=beckn kv-v2 2>/dev/null || true
    
    read -p "Enter BAP private key (base64): " BAP_PRIVATE_KEY
    read -p "Enter BAP public key (base64): " BAP_PUBLIC_KEY
    read -p "Enter BPP private key (base64): " BPP_PRIVATE_KEY
    read -p "Enter BPP public key (base64): " BPP_PUBLIC_KEY
    
    vault kv put beckn/keys/bap \
      private_key="$BAP_PRIVATE_KEY" \
      public_key="$BAP_PUBLIC_KEY"
    
    vault kv put beckn/keys/bpp \
      private_key="$BPP_PRIVATE_KEY" \
      public_key="$BPP_PUBLIC_KEY"
    
    echo -e "${GREEN}✅ Keys stored in Vault${NC}"
else
    echo -e "${YELLOW}⚠️  Skipping Vault key setup. You can do this manually later.${NC}"
fi

cd "$REPO_ROOT"
echo ""

# Step 7: Start Services
echo -e "${YELLOW}Step 7: Starting production services...${NC}"

cd install
docker compose -f docker-compose-production.yml up -d

echo ""
echo -e "${YELLOW}⏳ Waiting for services to be ready...${NC}"
sleep 10

# Step 8: Health Checks
echo ""
echo -e "${YELLOW}Step 8: Running health checks...${NC}"

# Check Redis
if docker exec redis-prod redis-cli ping &> /dev/null; then
    echo -e "${GREEN}✅ Redis is healthy${NC}"
else
    echo -e "${RED}❌ Redis is not responding${NC}"
fi

# Check Vault
if curl -s http://localhost:8200/v1/sys/health | grep -q "initialized"; then
    echo -e "${GREEN}✅ Vault is healthy${NC}"
else
    echo -e "${RED}❌ Vault is not responding${NC}"
fi

# Check RabbitMQ
if curl -s -u ${RABBITMQ_USER}:${RABBITMQ_PASS} http://localhost:15672/api/overview &> /dev/null; then
    echo -e "${GREEN}✅ RabbitMQ is healthy${NC}"
else
    echo -e "${YELLOW}⚠️  RabbitMQ health check skipped (may need time to start)${NC}"
fi

# Check Adapter
sleep 5
if curl -s http://localhost:8081/health | grep -q "ok"; then
    echo -e "${GREEN}✅ ONIX Adapter is healthy${NC}"
else
    echo -e "${RED}❌ ONIX Adapter is not responding${NC}"
    echo "Check logs: docker compose -f install/docker-compose-production.yml logs onix-adapter"
fi

cd "$REPO_ROOT"

echo ""
echo "=========================================="
echo -e "${GREEN}✅ Production Setup Complete!${NC}"
echo "=========================================="
echo ""
echo "📍 Services running:"
echo "   • ONIX Adapter:  http://localhost:8081"
echo "   • Redis:         localhost:6379"
echo "   • Vault:         http://localhost:8200"
echo "   • RabbitMQ:      http://localhost:15672"
echo ""
echo "📝 Next Steps:"
echo "   1. Review config: config/production.yaml"
echo "   2. Setup TLS certificates (for HTTPS)"
echo "   3. Configure monitoring"
echo "   4. Test with ONEST network"
echo ""
echo "📚 Documentation:"
echo "   docs/03-deployment/PRODUCTION_SETUP_SIMPLIFIED.md"
echo ""
echo "🛑 Stop services:"
echo "   cd install && docker compose -f docker-compose-production.yml down"
echo ""

