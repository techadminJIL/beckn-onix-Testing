# 🚀 Getting Started with BECKN-ONIX

This folder contains all the guides you need to set up BECKN-ONIX from scratch.

## 📋 Documentation Order

### 1. **[WORKING_SETUP_GUIDE.md](./WORKING_SETUP_GUIDE.md)** ⭐ START HERE
Complete step-by-step guide to get BECKN-ONIX running locally. This is the most comprehensive setup guide.

**What you'll learn:**
- Prerequisites (Docker, Go, etc.)
- Starting Redis, Vault, and ONIX Adapter
- Configuration setup
- Health checks
- How the architecture works

### 2. **[SETUP_COMPLETE.md](./SETUP_COMPLETE.md)**
Summary document showing what's running after successful setup.

**Use this to:**
- Verify your setup is complete
- Check service status
- Understand what's running on which ports

### 3. **[QUICK_BACKEND_SETUP.md](./QUICK_BACKEND_SETUP.md)**
Quick 5-step guide to connect your backend to BECKN-ONIX.

**Use this when:**
- You have BECKN-ONIX running
- You want to quickly connect your backend
- You need a fast reference

### 4. **[LOCAL_TESTING_FIXED.md](./LOCAL_TESTING_FIXED.md)**
Configuration for local testing without signing/validation.

**Use this when:**
- You're testing locally without a registry
- You're getting "subscriberID not set" errors
- You want to disable signing temporarily

### 5. **[SUBSCRIBER_ID_GUIDE.md](./SUBSCRIBER_ID_GUIDE.md)** 🔑
Complete guide for getting and configuring subscriber ID for ONEST network.

**Use this when:**
- ONEST team asks for your subscriber ID
- You need to register with ONEST network
- You need to configure subscriber ID in BECKN-ONIX
- You're moving from local testing to production

## 🛠️ Quick Commands

After reading the guides, use these scripts:

```bash
# Start everything
../scripts/setup/quick-start.sh

# Stop everything
../scripts/setup/quick-stop.sh

# Check status
cd ../install && docker compose -f docker-compose-adapter.yml ps
```

## 📚 Next Steps

Once you've completed setup:
1. Move to **[../02-backend-integration/](../02-backend-integration/)** for backend connection
2. Use **[../scripts/testing/](../scripts/testing/)** for testing
3. Check **[../03-deployment/](../03-deployment/)** for production deployment

