# 🛠️ BECKN-ONIX Scripts

This folder contains all helper scripts organized by purpose.

## 📁 Folder Structure

### [setup/](./setup/)
Scripts for starting and stopping BECKN-ONIX services.

- **quick-start.sh** - Start Redis, Vault, and ONIX Adapter
- **quick-stop.sh** - Stop all services and clean up

### [deployment/](./deployment/)
Scripts for production deployment.

- **setup-production.sh** - ⭐ **Automated production setup** (one command)
- **check-ports.sh** - Check if required ports are available

### [testing/](./testing/)
Scripts for testing the BECKN-ONIX adapter and flows.

- **test-complete-flow.sh** - Test complete BAP → BPP → BAP flow
- **test-complete-roundtrip.sh** - Test round-trip with backend simulation
- **test-full-flow-detailed.sh** - Detailed flow test with verbose output
- **test-backend-connection.sh** - Test if adapter can reach your backend
- **update-backend-url.sh** - Update backend URLs in routing configs

### [test-data/](./test-data/)
Test data files and mock servers.

- **test-backend.js** - Mock Node.js backend server for testing
- **test-search-request.json** - Sample search request payload

## 🚀 Quick Start

### Start Everything
```bash
./setup/quick-start.sh
```

### Stop Everything
```bash
./setup/quick-stop.sh
```

### Test Complete Flow
```bash
./testing/test-complete-flow.sh
```

## 📝 Usage Examples

### Update Backend URL
```bash
cd testing
./update-backend-url.sh
# Follow prompts to enter your backend URL
```

### Test Backend Connection
```bash
cd testing
./test-backend-connection.sh
```

### Run Mock Backend
```bash
cd test-data
node test-backend.js
```

## ⚙️ Script Requirements

Most scripts require:
- Docker and Docker Compose
- `curl` command
- `jq` for JSON parsing (optional but recommended)
- Node.js (for test-backend.js)

## 🔧 Customization

All scripts use relative paths and should work from the repository root. If you need to customize:
1. Check script paths at the top of each file
2. Update paths to match your setup
3. Modify configuration file paths if needed

## 📚 Related Documentation

See `../docs/` for complete documentation:
- Setup: `../docs/01-getting-started/`
- Backend Integration: `../docs/02-backend-integration/`
- Testing: `../docs/04-testing/`

