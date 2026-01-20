#!/bin/bash

# Script to test backend connection

echo "🧪 Testing Backend Connection"
echo "============================="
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

# Get backend URL from config
BPP_URL=$(grep -A2 "onest:jobs" config/local-simple-routing-BPPReceiver.yaml | grep "url:" | awk -F'"' '{print $2}' | head -1)
BAP_URL=$(grep -A2 "onest:jobs" config/local-simple-routing.yaml | grep "url:" | awk -F'"' '{print $2}' | head -1)

if [ -z "$BPP_URL" ] || [ -z "$BAP_URL" ]; then
    echo -e "${RED}❌ Could not find backend URLs in config files${NC}"
    exit 1
fi

echo -e "${YELLOW}Backend URLs found:${NC}"
echo "   BPP: $BPP_URL"
echo "   BAP: $BAP_URL"
echo ""

# Extract host and port
BPP_HOST=$(echo $BPP_URL | sed 's|http://||' | cut -d'/' -f1)
BAP_HOST=$(echo $BAP_URL | sed 's|http://||' | cut -d'/' -f1)

echo -e "${YELLOW}Testing connectivity...${NC}"

# Test BPP endpoint
echo -n "   BPP endpoint: "
if curl -s -o /dev/null -w "%{http_code}" --max-time 5 "$BPP_URL/search" | grep -q "200\|404\|405"; then
    echo -e "${GREEN}✅ Reachable${NC}"
else
    echo -e "${RED}❌ Not reachable${NC}"
    echo "      Make sure your backend is running and accessible"
fi

# Test BAP endpoint
echo -n "   BAP endpoint: "
if curl -s -o /dev/null -w "%{http_code}" --max-time 5 "$BAP_URL/on_search" | grep -q "200\|404\|405"; then
    echo -e "${GREEN}✅ Reachable${NC}"
else
    echo -e "${RED}❌ Not reachable${NC}"
    echo "      Make sure your backend is running and accessible"
fi

echo ""
echo -e "${YELLOW}Testing from adapter container...${NC}"

# Test from Docker container
cd install
if docker exec onix-adapter curl -s -o /dev/null -w "%{http_code}" --max-time 5 "$BPP_URL/search" 2>/dev/null | grep -q "200\|404\|405"; then
    echo -e "${GREEN}✅ Adapter can reach BPP endpoint${NC}"
else
    echo -e "${RED}❌ Adapter cannot reach BPP endpoint${NC}"
    echo "      Try using 'host.docker.internal' instead of 'localhost'"
fi

if docker exec onix-adapter curl -s -o /dev/null -w "%{http_code}" --max-time 5 "$BAP_URL/on_search" 2>/dev/null | grep -q "200\|404\|405"; then
    echo -e "${GREEN}✅ Adapter can reach BAP endpoint${NC}"
else
    echo -e "${RED}❌ Adapter cannot reach BAP endpoint${NC}"
    echo "      Try using 'host.docker.internal' instead of 'localhost'"
fi

cd ..

echo ""
echo -e "${YELLOW}Test complete!${NC}"
echo ""
echo "If endpoints are not reachable:"
echo "1. Make sure your backend is running"
echo "2. Check the URL uses 'host.docker.internal' not 'localhost'"
echo "3. Verify the port number is correct"
echo "4. Check firewall settings"
echo ""



