# ⚡ BECKN-ONIX Quick Reference

Quick commands and links for common tasks.

## 📚 Documentation

All documentation is organized in the `docs/` folder:

- **Getting Started**: `docs/01-getting-started/` - Setup guides
- **Backend Integration**: `docs/02-backend-integration/` - Connect your backend
- **Deployment**: `docs/03-deployment/` - Production deployment
- **Testing**: `docs/04-testing/` - Testing guides

**👉 Start here**: `docs/01-getting-started/WORKING_SETUP_GUIDE.md`

## 🛠️ Quick Commands

### Start Everything
```bash
./scripts/setup/quick-start.sh
```

### Stop Everything
```bash
./scripts/setup/quick-stop.sh
```

### Check Status
```bash
cd install && docker compose -f docker-compose-adapter.yml ps
```

### View Logs
```bash
cd install && docker compose -f docker-compose-adapter.yml logs -f onix-adapter
```

### Health Check
```bash
curl http://localhost:8081/health
```

## 🚀 Production Deployment

### Automated Production Setup
```bash
./scripts/deployment/setup-production.sh
```

### Check Ports
```bash
./scripts/deployment/check-ports.sh
```

## 🧪 Testing

### Test Complete Flow
```bash
./scripts/testing/test-complete-flow.sh
```

### Test Backend Connection
```bash
./scripts/testing/test-backend-connection.sh
```

### Update Backend URL
```bash
./scripts/testing/update-backend-url.sh
```

## 📍 Service Ports

- **ONIX Adapter**: `http://localhost:8081`
- **Redis**: `localhost:6379`
- **Vault**: `http://localhost:8200`
- **Seeker Backend**: `http://localhost:4001` (your backend)
- **Provider Backend**: `http://localhost:4002` (your backend)

## 🔧 Configuration Files

- **Adapter Config**: `config/local-simple.yaml`
- **BAP Receiver Routing**: `config/local-simple-routing.yaml`
- **BPP Receiver Routing**: `config/local-simple-routing-BPPReceiver.yaml`
- **BAP Caller Routing**: `config/local-simple-routing-BAPCaller.yaml`

## 📝 Test Data

- **Mock Backend**: `scripts/test-data/test-backend.js`
- **Sample Request**: `scripts/test-data/test-search-request.json`

## 🚨 Common Issues

### "subscriberID not set" Error
- **Solution**: Signing is disabled for local testing. See `docs/01-getting-started/LOCAL_TESTING_FIXED.md`

### Backend Not Reachable
- **Solution**: Use `host.docker.internal` instead of `localhost` in routing configs
- **Test**: Run `./scripts/testing/test-backend-connection.sh`

### Port Already in Use
- **Solution**: Stop existing containers: `./scripts/setup/quick-stop.sh`

## 📖 Full Documentation

See `docs/README.md` for complete documentation index.

