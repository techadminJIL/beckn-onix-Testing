# 📚 BECKN-ONIX Complete Documentation

Welcome! This folder contains all the documentation you need to set up, integrate, deploy, and test BECKN-ONIX for your job platform.

## 🗂️ Documentation Structure

### [01 - Getting Started](./01-getting-started/)
**Start here if you're new!** Complete setup guides from scratch.

- **[WORKING_SETUP_GUIDE.md](./01-getting-started/WORKING_SETUP_GUIDE.md)** - ✅ **START HERE** - Complete working setup guide
- **[SETUP_COMPLETE.md](./01-getting-started/SETUP_COMPLETE.md)** - Summary of completed setup
- **[QUICK_BACKEND_SETUP.md](./01-getting-started/QUICK_BACKEND_SETUP.md)** - Quick 5-step backend integration
- **[LOCAL_TESTING_FIXED.md](./01-getting-started/LOCAL_TESTING_FIXED.md)** - Local testing configuration (signing disabled)
- **[SUBSCRIBER_ID_GUIDE.md](./01-getting-started/SUBSCRIBER_ID_GUIDE.md)** - 🔑 How to get and configure subscriber ID for ONEST network

### [02 - Backend Integration](./02-backend-integration/)
Guides for connecting your actual backend to BECKN-ONIX.

- **[BACKEND_INTEGRATION_GUIDE.md](./02-backend-integration/BACKEND_INTEGRATION_GUIDE.md)** - Complete backend integration guide with code examples
- **[BPP_PROVIDER_BACKEND_GUIDE.md](./02-backend-integration/BPP_PROVIDER_BACKEND_GUIDE.md)** - BPP (provider) backend implementation guide
- **[BPP_SETUP_GUIDE.md](./02-backend-integration/BPP_SETUP_GUIDE.md)** - BPP setup and configuration

### [03 - Deployment](./03-deployment/)
Production deployment guides.

- **[DEPLOYMENT_GUIDE.md](./03-deployment/DEPLOYMENT_GUIDE.md)** - Complete deployment guide for production

### [04 - Testing](./04-testing/)
Testing guides and results.

- **[COMPLETE_FLOW_TEST_RESULTS.md](./04-testing/COMPLETE_FLOW_TEST_RESULTS.md)** - End-to-end flow test results

## 🚀 Quick Start Path

### For First-Time Setup:
1. Read **[01-getting-started/WORKING_SETUP_GUIDE.md](./01-getting-started/WORKING_SETUP_GUIDE.md)**
2. Run setup scripts from `../scripts/setup/`
3. Follow **[02-backend-integration/BACKEND_INTEGRATION_GUIDE.md](./02-backend-integration/BACKEND_INTEGRATION_GUIDE.md)** to connect your backend

### For Backend Integration:
1. Read **[01-getting-started/QUICK_BACKEND_SETUP.md](./01-getting-started/QUICK_BACKEND_SETUP.md)** (5 steps)
2. Or detailed guide: **[02-backend-integration/BACKEND_INTEGRATION_GUIDE.md](./02-backend-integration/BACKEND_INTEGRATION_GUIDE.md)**

### For Testing:
1. Use scripts from `../scripts/testing/`
2. Check results in **[04-testing/COMPLETE_FLOW_TEST_RESULTS.md](./04-testing/COMPLETE_FLOW_TEST_RESULTS.md)**

## 📝 Scripts Location

All scripts are organized in the `../scripts/` folder:
- **Setup scripts**: `../scripts/setup/` (quick-start.sh, quick-stop.sh)
- **Testing scripts**: `../scripts/testing/` (test-complete-flow.sh, etc.)
- **Test data**: `../scripts/test-data/` (test-backend.js, test-search-request.json)

## 🔗 Related Files

- **Main README**: `../README.md` - Project overview
- **Original SETUP**: `../SETUP.md` - Official setup guide
- **Configuration**: `../config/` - All configuration files

## ❓ Need Help?

1. Check the **Getting Started** section first
2. Review **Backend Integration** guides for connection issues
3. Check **Testing** section for flow verification
4. Review adapter logs: `docker compose -f install/docker-compose-adapter.yml logs -f onix-adapter`

---

**Last Updated**: November 2025
**Version**: BECKN-ONIX Plugin Framework (August 2025)

