#!/bin/bash

echo "🧪 Testing Complete BECKN Flow: BAP ↔ BPP"
echo "=========================================="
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

# Generate unique IDs
TX_ID="test-txn-$(date +%s)"
MSG_ID="test-msg-$(date +%s)"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%S.000Z")

echo "📋 Test Parameters:"
echo "   Transaction ID: $TX_ID"
echo "   Message ID: $MSG_ID"
echo "   Timestamp: $TIMESTAMP"
echo ""

# Test 1: Health Check
echo -e "${YELLOW}1️⃣ Health Check:${NC}"
HEALTH=$(curl -s http://localhost:8081/health)
if echo "$HEALTH" | grep -q "ok"; then
    echo -e "${GREEN}   ✅ BECKN-ONIX is healthy${NC}"
else
    echo -e "${RED}   ❌ BECKN-ONIX is not responding${NC}"
    exit 1
fi
echo ""

# Test 2: Check Backend Connectivity
echo -e "${YELLOW}2️⃣ Backend Connectivity:${NC}"
echo -n "   Seeker Backend (4001): "
if curl -s -o /dev/null -w "%{http_code}" --max-time 2 "http://localhost:4001/api/beckn/bap/callbacks/on_search" 2>/dev/null | grep -q "200\|404\|405"; then
    echo -e "${GREEN}✅ Reachable${NC}"
else
    echo -e "${RED}❌ Not reachable${NC}"
fi

echo -n "   Provider Backend (4002): "
if curl -s -o /dev/null -w "%{http_code}" --max-time 2 "http://localhost:4002/api/beckn/bpp/requests/search" 2>/dev/null | grep -q "200\|404\|405"; then
    echo -e "${GREEN}✅ Reachable${NC}"
else
    echo -e "${RED}❌ Not reachable${NC}"
fi
echo ""

# Test 3: Complete Flow Test
echo -e "${YELLOW}3️⃣ Testing Complete Flow (BAP → BPP → BAP):${NC}"
echo "   Sending search request from BAP..."
echo ""

SEARCH_PAYLOAD=$(cat <<EOF
{
  "context": {
    "domain": "onest:jobs",
    "version": "1.0.0",
    "country": "IND",
    "city": "std:080",
    "action": "search",
    "core_version": "1.0.0",
    "bap_id": "bap-network",
    "bap_uri": "http://localhost:8081/bap/receiver",
    "transaction_id": "$TX_ID",
    "message_id": "$MSG_ID",
    "timestamp": "$TIMESTAMP",
    "ttl": "PT30S"
  },
  "message": {
    "intent": {
      "item": {
        "descriptor": {
          "name": "Software Engineer"
        }
      },
      "fulfillment": {
        "location": {
          "city": {
            "name": "Bangalore"
          }
        }
      }
    }
  }
}
EOF
)

RESPONSE=$(curl -s -X POST http://localhost:8081/bap/caller/search \
  -H "Content-Type: application/json" \
  -d "$SEARCH_PAYLOAD")

echo "   Response from BECKN-ONIX:"
echo "$RESPONSE" | jq . 2>/dev/null || echo "$RESPONSE"
echo ""

# Wait a bit for async processing
echo -e "${YELLOW}4️⃣ Waiting for async processing...${NC}"
sleep 3
echo ""

# Test 4: Check Adapter Logs
echo -e "${YELLOW}5️⃣ Checking Adapter Logs:${NC}"
cd /Users/pryanshukumar/Documents/GitHub/beckn-onix/install
RECENT_LOGS=$(docker compose -f docker-compose-adapter.yml logs --tail=50 onix-adapter | grep -E "$TX_ID|$MSG_ID|onest|jobs|4001|4002|Forwarding|routing" | tail -20)

if [ -n "$RECENT_LOGS" ]; then
    echo "$RECENT_LOGS"
else
    echo "   No matching logs found (this is OK if request is still processing)"
fi
echo ""

# Summary
echo "=========================================="
echo -e "${GREEN}✅ Test Complete!${NC}"
echo "=========================================="
echo ""
echo "📊 What to Check:"
echo "   1. Check your Seeker Backend logs (port 4001)"
echo "      Look for: POST /api/beckn/bap/callbacks/on_search"
echo ""
echo "   2. Check your Provider Backend logs (port 4002)"
echo "      Look for: POST /api/beckn/bpp/requests/search"
echo ""
echo "   3. Check BECKN-ONIX logs:"
echo "      cd install && docker compose -f docker-compose-adapter.yml logs -f onix-adapter"
echo ""



