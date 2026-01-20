#!/bin/bash

echo "🔍 Detailed Complete Flow Test"
echo "==============================="
echo ""

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# Get script directory and repo root
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
cd "$REPO_ROOT"

TX_ID="full-test-$(date +%s)"
MSG_ID="full-msg-$(date +%s)"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%S.000Z")

echo -e "${BLUE}📋 Test Flow:${NC}"
echo "   1. BAP Caller → BPP Receiver → Provider Backend (4002)"
echo "   2. Provider Backend → BPP Caller → BAP Receiver → Seeker Backend (4001)"
echo ""

# Step 1: Send search from BAP
echo -e "${YELLOW}Step 1: Sending search request from BAP...${NC}"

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

echo "   Sending to: POST http://localhost:8081/bap/caller/search"
RESPONSE=$(curl -s -X POST http://localhost:8081/bap/caller/search \
  -H "Content-Type: application/json" \
  -d "$SEARCH_PAYLOAD")

if echo "$RESPONSE" | grep -q "ACK"; then
    echo -e "${GREEN}   ✅ BAP Caller accepted request${NC}"
else
    echo -e "${RED}   ❌ BAP Caller error${NC}"
    echo "$RESPONSE"
    exit 1
fi
echo ""

# Wait for processing
echo -e "${YELLOW}Step 2: Waiting for async processing (5 seconds)...${NC}"
sleep 5
echo ""

# Step 3: Check logs
echo -e "${YELLOW}Step 3: Checking adapter logs for flow...${NC}"
cd /Users/pryanshukumar/Documents/GitHub/beckn-onix/install

echo -e "${BLUE}   📤 BAP Caller → BPP Receiver:${NC}"
docker compose -f docker-compose-adapter.yml logs --tail=100 onix-adapter | \
  grep -E "bapTxnCaller.*Forwarding.*bpp/receiver|bppTxnReceiver.*search" | \
  grep "$TX_ID\|$MSG_ID" | tail -3

echo ""
echo -e "${BLUE}   📥 BPP Receiver → Provider Backend (4002):${NC}"
docker compose -f docker-compose-adapter.yml logs --tail=100 onix-adapter | \
  grep -E "bppTxnReceiver.*Forwarding.*4002|bppTxnReceiver.*host.docker.internal:4002" | \
  grep "$TX_ID\|$MSG_ID" | tail -3

echo ""
echo -e "${BLUE}   📤 BPP Caller → BAP Receiver:${NC}"
docker compose -f docker-compose-adapter.yml logs --tail=100 onix-adapter | \
  grep -E "bppTxnCaller.*on_search|bapTxnReceiver.*on_search" | \
  grep "$TX_ID\|$MSG_ID" | tail -3

echo ""
echo -e "${BLUE}   📥 BAP Receiver → Seeker Backend (4001):${NC}"
docker compose -f docker-compose-adapter.yml logs --tail=100 onix-adapter | \
  grep -E "bapTxnReceiver.*Forwarding.*4001|bapTxnReceiver.*host.docker.internal:4001" | \
  grep "$TX_ID\|$MSG_ID" | tail -3

echo ""

# Step 4: Summary
echo "=========================================="
echo -e "${GREEN}✅ Flow Test Complete!${NC}"
echo "=========================================="
echo ""
echo "📊 Expected Flow:"
echo "   1. ✅ BAP Caller received search"
echo "   2. ✅ BPP Receiver forwarded to Provider Backend (4002)"
echo "   3. ⏳ Provider Backend should send response via BPP Caller"
echo "   4. ⏳ BPP Caller should forward to BAP Receiver"
echo "   5. ⏳ BAP Receiver should forward to Seeker Backend (4001)"
echo ""
echo "🔍 To verify complete flow:"
echo "   • Check Provider Backend logs (port 4002) - should receive search"
echo "   • Check if Provider Backend sends response to: http://localhost:8081/bpp/caller/on_search"
echo "   • Check Seeker Backend logs (port 4001) - should receive on_search"
echo ""



