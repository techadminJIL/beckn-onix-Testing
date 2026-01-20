#!/bin/bash

echo "🚀 BECKN-ONIX Quick Start for Job Platform"
echo "==========================================="
echo ""

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Get script directory and repo root
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
cd "$REPO_ROOT"

echo -e "${YELLOW}📋 Checking prerequisites...${NC}"

# Check Docker
if ! command -v docker &> /dev/null; then
    echo -e "${RED}❌ Docker not found. Please install Docker Desktop${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Docker found${NC}"

# Check if Docker is running
if ! docker info &> /dev/null; then
    echo -e "${RED}❌ Docker is not running. Please start Docker Desktop${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Docker is running${NC}"

# Check Node.js
if ! command -v node &> /dev/null; then
    echo -e "${YELLOW}⚠️  Node.js not found (needed for mock backend)${NC}"
    echo -e "${YELLOW}   Install with: brew install node${NC}"
fi

echo ""
echo -e "${YELLOW}🔧 Starting services...${NC}"

# Start Docker services
cd install
docker compose -f docker-compose-adapter.yml up -d

# Wait for services
echo -e "${YELLOW}⏳ Waiting for services to be ready...${NC}"
sleep 5

# Check health
echo ""
echo -e "${YELLOW}🏥 Health checks:${NC}"

# Check Redis
if docker exec redis redis-cli ping &> /dev/null; then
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

# Check Adapter
if curl -s http://localhost:8081/health | grep -q "ok"; then
    echo -e "${GREEN}✅ ONIX Adapter is healthy${NC}"
else
    echo -e "${RED}❌ ONIX Adapter is not responding${NC}"
fi

cd ..

# Start mock backend if Node.js is available
if command -v node &> /dev/null; then
    echo ""
    echo -e "${YELLOW}🎭 Starting mock backend...${NC}"
    
    # Kill existing process on port 3000
    lsof -ti:3000 | xargs kill -9 2>/dev/null || true
    
    # Start backend in background
    node scripts/test-data/test-backend.js > /tmp/backend.log 2>&1 &
    BACKEND_PID=$!
    echo $BACKEND_PID > /tmp/backend_pid.txt
    
    sleep 2
    
    if ps -p $BACKEND_PID > /dev/null; then
        echo -e "${GREEN}✅ Mock backend started (PID: $BACKEND_PID)${NC}"
    else
        echo -e "${RED}❌ Failed to start mock backend${NC}"
    fi
fi

echo ""
echo "=========================================="
echo -e "${GREEN}✅ Setup Complete!${NC}"
echo "=========================================="
echo ""
echo "📍 Services running:"
echo "   • ONIX Adapter:  http://localhost:8081"
echo "   • Redis:         localhost:6379"
echo "   • Vault:         http://localhost:8200"
if command -v node &> /dev/null; then
    echo "   • Mock Backend:  http://localhost:3000"
fi
echo ""
echo "🧪 Test it:"
echo "   curl http://localhost:8081/health"
echo ""
echo "📚 Full guide:"
echo "   cat docs/01-getting-started/WORKING_SETUP_GUIDE.md"
echo ""
echo "🛑 Stop everything:"
echo "   ./scripts/setup/quick-stop.sh"
echo ""





