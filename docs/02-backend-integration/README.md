# 🔌 Backend Integration Guides

This folder contains comprehensive guides for connecting your actual backend to BECKN-ONIX.

## 📋 Documentation

### 1. **[BACKEND_INTEGRATION_GUIDE.md](./BACKEND_INTEGRATION_GUIDE.md)** ⭐ MAIN GUIDE
Complete guide with code examples for integrating your backend.

**Covers:**
- BAP (seeker) backend endpoints
- BPP (provider) backend endpoints
- Request/response formats
- Error handling
- Code examples in Node.js/Express

### 2. **[BPP_PROVIDER_BACKEND_GUIDE.md](./BPP_PROVIDER_BACKEND_GUIDE.md)**
Specific guide for implementing BPP (provider) backend.

**Focuses on:**
- Provider-side endpoints
- Job listing responses
- Search, select, init, confirm flows
- Response formatting

### 3. **[BPP_SETUP_GUIDE.md](./BPP_SETUP_GUIDE.md)**
BPP setup and configuration guide.

**Covers:**
- BPP module configuration
- Routing setup
- Provider-specific settings

## 🎯 Quick Reference

### BAP Backend Endpoints (Seeker Side)
Your backend should implement:
- `POST /api/beckn/bap/callbacks/on_search`
- `POST /api/beckn/bap/callbacks/on_select`
- `POST /api/beckn/bap/callbacks/on_init`
- `POST /api/beckn/bap/callbacks/on_confirm`
- `POST /api/beckn/bap/callbacks/on_status`
- `POST /api/beckn/bap/callbacks/on_cancel`
- `POST /api/beckn/bap/callbacks/on_update`

### BPP Backend Endpoints (Provider Side)
Your backend should implement:
- `POST /api/beckn/bpp/requests/search`
- `POST /api/beckn/bpp/requests/select`
- `POST /api/beckn/bpp/requests/init`
- `POST /api/beckn/bpp/requests/confirm`
- `POST /api/beckn/bpp/requests/status`
- `POST /api/beckn/bpp/requests/cancel`
- `POST /api/beckn/bpp/requests/update`

## 🛠️ Helper Scripts

Use these scripts from `../../scripts/testing/`:

```bash
# Update backend URLs in config
../../scripts/testing/update-backend-url.sh

# Test backend connection
../../scripts/testing/test-backend-connection.sh
```

## 📝 Test Data

Sample requests and mock backend:
- `../../scripts/test-data/test-backend.js` - Mock backend server
- `../../scripts/test-data/test-search-request.json` - Sample search request

## 🔗 Configuration Files

Update these config files for your backend:
- `../../config/local-simple-routing.yaml` - BAP receiver routing
- `../../config/local-simple-routing-BPPReceiver.yaml` - BPP receiver routing

## 📚 Next Steps

1. Implement endpoints in your backend
2. Update routing configs
3. Test with scripts from `../../scripts/testing/`
4. Check results in `../04-testing/`

