#!/bin/bash

# Check if required ports are available for production

echo "🔍 Checking Port Availability"
echo "=============================="
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

PORTS=(6379 8200 5672 15672 8081)

for port in "${PORTS[@]}"; do
    if lsof -Pi :$port -sTCP:LISTEN -t >/dev/null 2>&1 ; then
        echo -e "${RED}❌ Port $port is already in use${NC}"
        lsof -Pi :$port -sTCP:LISTEN
    else
        echo -e "${GREEN}✅ Port $port is available${NC}"
    fi
done

echo ""
echo "Ports required:"
echo "  • 6379  - Redis"
echo "  • 8200  - Vault"
echo "  • 5672  - RabbitMQ"
echo "  • 15672 - RabbitMQ Management"
echo "  • 8081  - ONIX Adapter"
echo ""

