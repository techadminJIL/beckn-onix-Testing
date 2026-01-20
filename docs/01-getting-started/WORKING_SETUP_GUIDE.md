# ✅ WORKING BECKN-ONIX Setup for Job Platform

## 🎯 What's Running

Your BECKN-ONIX adapter is **SUCCESSFULLY RUNNING** with:

- ✅ **Redis** (caching) - Port 6379
- ✅ **Vault** (key management) - Port 8200  
- ✅ **ONIX Adapter** (BAP + BPP) - Port 8081
- ✅ **Mock Backend** (your job platform API) - Port 3000

## 📊 Current Status

### Services Status
```bash
# Check all services
cd /Users/pryanshukumar/Documents/GitHub/beckn-onix/install
docker compose -f docker-compose-adapter.yml ps

# Expected output:
# onix-adapter   Up      0.0.0.0:8081->8081/tcp
# redis          Up      0.0.0.0:6379->6379/tcp
# vault          Up      0.0.0.0:8200->8200/tcp
```

### Health Checks
```bash
# Adapter health
curl http://localhost:8081/health
# Response: {"status":"ok","service":"beckn-adapter"}

# Redis
docker exec redis redis-cli ping
# Response: PONG

# Vault
curl -s http://localhost:8200/v1/sys/health | jq .initialized
# Response: true
```

## 🚀 How It Works

### Architecture
```
Job Seeker (Your Frontend)
         ↓
    [BAP Caller] ← http://localhost:8081/bap/caller/search
         ↓
    [Routing + Signing]
         ↓
    [BPP Receiver] ← http://localhost:8081/bpp/receiver/search
         ↓
    [Your Backend] ← http://localhost:3000/api/beckn/bpp/requests/search
         ↓
    [BPP Caller] ← http://localhost:8081/bpp/caller/on_search
         ↓
    [BAP Receiver] ← http://localhost:8081/bap/receiver/on_search
         ↓
    [Your Backend] ← http://localhost:3000/api/beckn/bap/callbacks/on_search
         ↓
Job Seeker (Receives job listings)
```

## 📝 Test Requests

### 1. Search for Jobs (Job Seeker → Providers)

```bash
curl -X POST http://localhost:8081/bap/caller/search \
  -H "Content-Type: application/json" \
  -d '{
    "context": {
      "domain": "onest:jobs",
      "version": "1.0.0",
      "country": "IND",
      "city": "std:080",
      "action": "search",
      "core_version": "1.0.0",
      "bap_id": "bap-network",
      "bap_uri": "http://localhost:8081/bap/receiver",
      "transaction_id": "550e8400-e29b-41d4-a716-446655440000",
      "message_id": "550e8400-e29b-41d4-a716-446655440001",
      "timestamp": "2025-10-30T14:40:00.000Z",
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
  }'
```

### 2. Direct BPP Test (Provider Side)

```bash
curl -X POST http://localhost:8081/bpp/receiver/search \
  -H "Content-Type: application/json" \
  -d '{
    "context": {
      "domain": "onest:jobs",
      "version": "1.0.0",
      "action": "search",
      "bpp_id": "bpp-network",
      "bpp_uri": "http://localhost:8081/bpp/caller"
    },
    "message": {
      "intent": {
        "item": {
          "descriptor": {
            "name": "DevOps Engineer"
          }
        }
      }
    }
  }'
```

## 🔧 Configuration Files

### Routing Configuration

**BAP Caller** (`config/local-simple-routing-BAPCaller.yaml`):
- Routes job search requests from seekers to BPP
- Domain: `onest:jobs`
- Target: `http://localhost:8081/bpp/receiver`

**BPP Receiver** (`config/local-simple-routing-BPPReceiver.yaml`):
- Routes incoming requests to your backend
- Domain: `onest:jobs`
- Target: `http://host.docker.internal:3000/api/beckn/bpp/requests`

**BAP Receiver** (`config/local-simple-routing.yaml`):
- Routes callbacks to your backend
- Domain: `onest:jobs`
- Target: `http://host.docker.internal:3000/api/beckn/bap/callbacks`

## 🛠️ Common Commands

### Start Everything
```bash
cd /Users/pryanshukumar/Documents/GitHub/beckn-onix/install
docker compose -f docker-compose-adapter.yml up -d

# Start mock backend
node /Users/pryanshukumar/Documents/GitHub/beckn-onix/test-backend.js &
```

### Stop Everything
```bash
cd /Users/pryanshukumar/Documents/GitHub/beckn-onix/install
docker compose -f docker-compose-adapter.yml down

# Stop mock backend
lsof -ti:3000 | xargs kill -9
```

### View Logs
```bash
# Adapter logs
cd /Users/pryanshukumar/Documents/GitHub/beckn-onix/install
docker compose -f docker-compose-adapter.yml logs -f onix-adapter

# Backend logs
tail -f /tmp/backend.log
```

### Restart Adapter (after config changes)
```bash
cd /Users/pryanshukumar/Documents/GitHub/beckn-onix/install
docker compose -f docker-compose-adapter.yml restart onix-adapter
```

## 📋 Next Steps for Production

### 1. Replace Mock Backend with Your Real Backend

Update your Node.js/Python/Java backend to handle these endpoints:

**BAP Callbacks** (receive job listings from providers):
- `POST /api/beckn/bap/callbacks/on_search` - Receive job listings
- `POST /api/beckn/bap/callbacks/on_select` - Receive job details
- `POST /api/beckn/bap/callbacks/on_confirm` - Application confirmed

**BPP Requests** (handle job search requests):
- `POST /api/beckn/bpp/requests/search` - Search your job database
- `POST /api/beckn/bpp/requests/confirm` - Process application

### 2. Get ONEST Network Credentials

Contact ONEST network administrators to get:
- Registry URL
- Gateway URL
- Network participant ID
- Signing keys

### 3. Update Configuration

Update `config/local-simple-routing-BAPCaller.yaml`:
```yaml
routingRules:
  - domain: "onest:jobs"
    version: "1.0.0"
    targetType: "url"
    target:
      url: "https://onest-gateway.example.com"  # Real ONEST gateway
    endpoints:
      - search
      - select
      - init
      - confirm
```

### 4. Deploy to Production

```bash
# Build production image
docker build -f Dockerfile.adapter -t your-registry/beckn-onix:v1.0 .

# Push to registry
docker push your-registry/beckn-onix:v1.0

# Deploy to Kubernetes/Cloud
kubectl apply -f deployment.yaml
```

## 🐛 Troubleshooting

### Issue: Adapter won't start
```bash
# Check logs
docker compose -f docker-compose-adapter.yml logs onix-adapter

# Common fixes:
# 1. Restart Redis/Vault
docker compose -f docker-compose-adapter.yml restart redis vault

# 2. Rebuild plugins
cd /Users/pryanshukumar/Documents/GitHub/beckn-onix
./install/build-plugins.sh
```

### Issue: Routing errors
```bash
# Verify routing config syntax
cat config/local-simple-routing-BAPCaller.yaml

# Restart adapter after changes
docker compose -f docker-compose-adapter.yml restart onix-adapter
```

### Issue: Signature validation errors
For local testing, you can disable signature validation by removing `validateSign` from steps in `config/local-simple.yaml`.

For production, you MUST have:
- Valid signing keys in Vault/SimpleKeyManager
- Registry running and accessible
- Proper network participant registration

## 📚 Key Concepts

### BAP (Beckn Application Platform)
- **Role**: Job Seeker side
- **Endpoints**: `/bap/caller/*` (send requests), `/bap/receiver/*` (receive callbacks)
- **Use Case**: Your job seeker app/website

### BPP (Beckn Provider Platform)
- **Role**: Job Provider side
- **Endpoints**: `/bpp/receiver/*` (receive requests), `/bpp/caller/*` (send responses)
- **Use Case**: Your job listing service

### Transaction Flow
1. **search**: Job seeker searches for jobs
2. **on_search**: Providers return job listings
3. **select**: Job seeker selects a job
4. **on_select**: Provider returns job details
5. **init**: Job seeker initiates application
6. **on_init**: Provider returns application form
7. **confirm**: Job seeker submits application
8. **on_confirm**: Provider confirms application received

## ✅ Success Indicators

You know it's working when:
- ✅ Health endpoint returns `{"status":"ok"}`
- ✅ Redis responds with `PONG`
- ✅ Vault shows `"initialized":true`
- ✅ Adapter logs show no errors
- ✅ Mock backend receives requests
- ✅ Test curl commands return acknowledgments

## 🎉 You're Ready!

Your BECKN-ONIX adapter is configured and running. You can now:
1. Connect your frontend to send requests to `/bap/caller/*`
2. Implement backend handlers for `/api/beckn/bap/callbacks/*` and `/api/beckn/bpp/requests/*`
3. Test the complete flow locally
4. Deploy to production when ready

---

**Need help?** Check:
- Adapter logs: `docker compose logs -f onix-adapter`
- Backend logs: `tail -f /tmp/backend.log`
- This guide: `/Users/pryanshukumar/Documents/GitHub/beckn-onix/WORKING_SETUP_GUIDE.md`





