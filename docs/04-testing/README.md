# 🧪 Testing Documentation

This folder contains testing guides and results.

## 📋 Documentation

### **[COMPLETE_FLOW_TEST_RESULTS.md](./COMPLETE_FLOW_TEST_RESULTS.md)**
Complete end-to-end flow test results showing:
- Test scenarios
- Request/response flows
- Expected vs actual results
- Troubleshooting tips

## 🛠️ Testing Scripts

All testing scripts are in `../../scripts/testing/`:

### 1. **test-complete-flow.sh**
Tests the complete BAP → BPP → BAP flow.

```bash
../../scripts/testing/test-complete-flow.sh
```

### 2. **test-complete-roundtrip.sh**
Tests complete round-trip with simulated backend responses.

```bash
../../scripts/testing/test-complete-roundtrip.sh
```

### 3. **test-full-flow-detailed.sh**
Detailed flow test with verbose output.

```bash
../../scripts/testing/test-full-flow-detailed.sh
```

### 4. **test-backend-connection.sh**
Tests if adapter can reach your backend.

```bash
../../scripts/testing/test-backend-connection.sh
```

### 5. **update-backend-url.sh**
Helper script to update backend URLs in config.

```bash
../../scripts/testing/update-backend-url.sh
```

## 📝 Test Data

Sample test data in `../../scripts/test-data/`:
- `test-backend.js` - Mock backend server for testing
- `test-search-request.json` - Sample search request payload

## 🧪 Running Tests

### Quick Test
```bash
# Start everything
../../scripts/setup/quick-start.sh

# Run complete flow test
../../scripts/testing/test-complete-flow.sh
```

### Manual Testing
```bash
# Test BAP Caller (search request)
curl -X POST http://localhost:8081/bap/caller/search \
  -H "Content-Type: application/json" \
  -d @../../scripts/test-data/test-search-request.json

# Check adapter logs
cd ../../install && docker compose -f docker-compose-adapter.yml logs -f onix-adapter
```

## ✅ Test Checklist

- [ ] Adapter health check passes
- [ ] Redis connection works
- [ ] Vault connection works
- [ ] BAP Caller can send requests
- [ ] BPP Receiver receives requests
- [ ] BPP Caller can send responses
- [ ] BAP Receiver receives callbacks
- [ ] Complete flow works end-to-end

## 📚 Related Documentation

- Setup: `../01-getting-started/`
- Backend Integration: `../02-backend-integration/`
- Deployment: `../03-deployment/`

