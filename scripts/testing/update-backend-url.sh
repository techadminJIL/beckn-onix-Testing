#!/bin/bash

# Script to update backend URL in routing configurations

echo "🔧 Update Backend URL in BECKN-ONIX Routing"
echo "==========================================="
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

# Get backend URL
read -p "Enter your backend URL (e.g., http://host.docker.internal:3000): " BACKEND_URL

if [ -z "$BACKEND_URL" ]; then
    echo -e "${RED}❌ Backend URL cannot be empty${NC}"
    exit 1
fi

# Remove trailing slash
BACKEND_URL="${BACKEND_URL%/}"

echo ""
echo -e "${YELLOW}Updating routing configurations...${NC}"

# Update BPP Receiver routing
if [ -f "config/local-simple-routing-BPPReceiver.yaml" ]; then
    # Use sed to update the URL (works on macOS and Linux)
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        sed -i '' "s|url:.*api/beckn/bpp/requests|url: \"${BACKEND_URL}/api/beckn/bpp/requests\"|g" config/local-simple-routing-BPPReceiver.yaml
    else
        # Linux
        sed -i "s|url:.*api/beckn/bpp/requests|url: \"${BACKEND_URL}/api/beckn/bpp/requests\"|g" config/local-simple-routing-BPPReceiver.yaml
    fi
    echo -e "${GREEN}✅ Updated BPP Receiver routing${NC}"
else
    echo -e "${RED}❌ File not found: config/local-simple-routing-BPPReceiver.yaml${NC}"
fi

# Update BAP Receiver routing
if [ -f "config/local-simple-routing.yaml" ]; then
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s|url:.*api/beckn/bap/callbacks|url: \"${BACKEND_URL}/api/beckn/bap/callbacks\"|g" config/local-simple-routing.yaml
    else
        sed -i "s|url:.*api/beckn/bap/callbacks|url: \"${BACKEND_URL}/api/beckn/bap/callbacks\"|g" config/local-simple-routing.yaml
    fi
    echo -e "${GREEN}✅ Updated BAP Receiver routing${NC}"
else
    echo -e "${RED}❌ File not found: config/local-simple-routing.yaml${NC}"
fi

echo ""
echo -e "${GREEN}✅ Configuration updated!${NC}"
echo ""
echo "Next steps:"
echo "1. Restart the adapter:"
echo "   cd install && docker compose -f docker-compose-adapter.yml restart onix-adapter"
echo ""
echo "2. Test the connection:"
echo "   curl -X POST http://localhost:8081/bpp/receiver/search -H 'Content-Type: application/json' -d '{\"context\":{\"domain\":\"onest:jobs\",\"version\":\"1.0.0\",\"action\":\"search\"},\"message\":{\"intent\":{\"item\":{\"descriptor\":{\"name\":\"test\"}}}}}'"
echo ""



