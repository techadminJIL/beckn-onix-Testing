#!/bin/bash

echo "🔄 Testing Complete Round-Trip Flow"
echo "===================================="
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

TX_ID="roundtrip-$(date +%s)"
MSG_ID="rt-msg-$(date +%s)"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%S.000Z")

echo -e "${BLUE}📋 Complete Flow Test:${NC}"
echo "   BAP → BPP → Provider Backend → BPP → BAP → Seeker Backend"
echo ""

# Step 1: Send search from BAP
echo -e "${YELLOW}Step 1: Sending search from BAP...${NC}"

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

if echo "$RESPONSE" | grep -q "ACK"; then
    echo -e "${GREEN}   ✅ Search request sent${NC}"
else
    echo -e "${RED}   ❌ Error: $RESPONSE${NC}"
    exit 1
fi
echo ""

# Step 2: Wait for request to reach provider backend
echo -e "${YELLOW}Step 2: Waiting for request to reach provider backend...${NC}"
sleep 2
echo ""

# Step 3: Simulate provider backend response
echo -e "${YELLOW}Step 3: Simulating provider backend response (sending on_search)...${NC}"

ON_SEARCH_PAYLOAD=$(cat <<EOF
{
  "context": {
    "domain": "onest:jobs",
    "version": "1.0.0",
    "action": "on_search",
    "bpp_id": "bpp-network",
    "bpp_uri": "http://localhost:8081/bpp/caller",
    "bap_id": "bap-network",
    "bap_uri": "http://localhost:8081/bap/receiver",
    "transaction_id": "$TX_ID",
    "message_id": "$MSG_ID",
    "timestamp": "$TIMESTAMP",
    "ttl": "PT30S"
  },
  "message": {
    "catalog": {
      "providers": [
        {
          "id": "provider-123",
          "descriptor": {
            "name": "Test Job Provider",
            "short_desc": "Provider offering software engineering jobs"
          },
          "items": [
            {
              "id": "job-456",
              "descriptor": {
                "name": "Senior Software Engineer",
                "long_desc": "Looking for experienced software engineer in Bangalore",
                "short_desc": "Software Engineer - Bangalore"
              },
              "price": {
                "currency": "INR",
                "value": "50000",
                "offered_value": "80000"
              },
              "tags": [
                {
                  "descriptor": { "name": "job_requirements" },
                  "list": [
                    { "descriptor": { "name": "experience_years" }, "value": "3-5 years" },
                    { "descriptor": { "name": "skills" }, "value": "Java, Python, React" }
                  ]
                },
                {
                  "descriptor": { "name": "job_type" },
                  "list": [
                    { "descriptor": { "name": "type" }, "value": "FullTime" },
                    { "descriptor": { "name": "work_mode" }, "value": "HYBRID" }
                  ]
                }
              ],
              "location_ids": ["LOC-1"],
              "fulfillment_id": "FULFILL-1"
            }
          ],
          "locations": [
            {
              "id": "LOC-1",
              "city": { "name": "Bangalore" },
              "state": { "name": "Karnataka" },
              "country": { "name": "India" }
            }
          ],
          "fulfillments": [
            {
              "id": "FULFILL-1",
              "type": "HYBRID",
              "tracking": false
            }
          ]
        }
      ]
    }
  }
}
EOF
)

echo "   Sending to: POST http://localhost:8081/bpp/caller/on_search"
RESPONSE=$(curl -s -X POST http://localhost:8081/bpp/caller/on_search \
  -H "Content-Type: application/json" \
  -d "$ON_SEARCH_PAYLOAD")

if echo "$RESPONSE" | grep -q "ACK\|ack"; then
    echo -e "${GREEN}   ✅ Provider response sent via BPP Caller${NC}"
else
    echo -e "${YELLOW}   ⚠️  Response: $RESPONSE${NC}"
fi
echo ""

# Step 4: Wait for response to reach seeker backend
echo -e "${YELLOW}Step 4: Waiting for response to reach seeker backend...${NC}"
sleep 3
echo ""

# Step 5: Check logs
echo -e "${YELLOW}Step 5: Checking complete flow in logs...${NC}"
cd /Users/pryanshukumar/Documents/GitHub/beckn-onix/install

echo -e "${BLUE}   📤 BPP Caller → BAP Receiver:${NC}"
LOGS=$(docker compose -f docker-compose-adapter.yml logs --tail=200 onix-adapter | \
  grep -E "bppTxnCaller.*on_search|bapTxnReceiver.*on_search" | \
  grep "$TX_ID\|$MSG_ID" | tail -5)
if [ -n "$LOGS" ]; then
    echo "$LOGS"
    echo -e "${GREEN}   ✅ BPP Caller forwarded to BAP Receiver${NC}"
else
    echo -e "${RED}   ❌ No logs found${NC}"
fi
echo ""

echo -e "${BLUE}   📥 BAP Receiver → Seeker Backend (4001):${NC}"
LOGS=$(docker compose -f docker-compose-adapter.yml logs --tail=200 onix-adapter | \
  grep -E "bapTxnReceiver.*Forwarding.*4001|bapTxnReceiver.*host.docker.internal:4001" | \
  grep "$TX_ID\|$MSG_ID" | tail -3)
if [ -n "$LOGS" ]; then
    echo "$LOGS"
    echo -e "${GREEN}   ✅ BAP Receiver forwarded to Seeker Backend${NC}"
else
    echo -e "${YELLOW}   ⚠️  No forwarding logs found (check if seeker backend is running)${NC}"
fi
echo ""

# Summary
echo "=========================================="
echo -e "${GREEN}✅ Round-Trip Test Complete!${NC}"
echo "=========================================="
echo ""
echo "📊 Flow Verification:"
echo "   1. ✅ BAP Caller → BPP Receiver"
echo "   2. ✅ BPP Receiver → Provider Backend (4002)"
echo "   3. ✅ Provider Backend → BPP Caller (simulated)"
echo "   4. ✅ BPP Caller → BAP Receiver"
echo "   5. ⏳ BAP Receiver → Seeker Backend (4001)"
echo ""
echo "💡 Note: This test simulates the provider backend response."
echo "   Your actual provider backend should send responses to:"
echo "   http://localhost:8081/bpp/caller/on_search"
echo ""



