#!/bin/bash

echo "🛑 Stopping BECKN-ONIX Services"
echo "================================"
echo ""

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Get script directory and repo root
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
cd "$REPO_ROOT"

# Stop Docker services
echo -e "${YELLOW}Stopping Docker services...${NC}"
cd install
docker compose -f docker-compose-adapter.yml down
cd "$REPO_ROOT"
echo -e "${GREEN}✅ Docker services stopped${NC}"

# Stop mock backend
if [ -f /tmp/backend_pid.txt ]; then
    BACKEND_PID=$(cat /tmp/backend_pid.txt)
    if ps -p $BACKEND_PID > /dev/null 2>&1; then
        echo -e "${YELLOW}Stopping mock backend (PID: $BACKEND_PID)...${NC}"
        kill $BACKEND_PID 2>/dev/null || true
        rm /tmp/backend_pid.txt
        echo -e "${GREEN}✅ Mock backend stopped${NC}"
    fi
fi

# Kill any process on port 3000
lsof -ti:3000 | xargs kill -9 2>/dev/null || true

echo ""
echo -e "${GREEN}✅ All services stopped${NC}"
echo ""





