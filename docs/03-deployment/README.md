# 🚀 Deployment Guide

This folder contains guides for deploying BECKN-ONIX to production.

## 📋 Documentation

### **[PRODUCTION_SETUP_SIMPLIFIED.md](./PRODUCTION_SETUP_SIMPLIFIED.md)** ⭐ **START HERE**
**Simplified, automated production setup guide** with one-command deployment.

**Features:**
- ✅ Automated setup script
- ✅ Step-by-step instructions
- ✅ Production config generation
- ✅ Security checklist
- ✅ Monitoring setup

### **[DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md)** 📖 DETAILED GUIDE
Complete deployment guide covering:
- Production prerequisites
- Docker deployment
- Kubernetes deployment
- Environment configuration
- Security considerations
- Monitoring and logging

## 🎯 Deployment Options

### 1. Docker Compose (Recommended for small-medium scale)
- Use `../../install/docker-compose-adapter.yml`
- Includes Redis, Vault, and ONIX Adapter
- Easy to manage and scale

### 2. Kubernetes (Recommended for production)
- Use manifests from `../../Deployment/`
- Supports horizontal scaling
- Production-ready configuration

### 3. Manual Deployment
- Follow the guide for step-by-step instructions
- Full control over each component

## ⚙️ Production Checklist

Before deploying:
- [ ] Enable signing and validation (disable local testing configs)
- [ ] Configure proper registry service
- [ ] Set up production Redis cluster
- [ ] Configure HashiCorp Vault with proper secrets
- [ ] Update routing configs with production URLs
- [ ] Set up monitoring and logging
- [ ] Configure SSL/TLS certificates
- [ ] Set up backup and disaster recovery

## 🔒 Security Notes

**Important for Production:**
- Never use `local-simple.yaml` config in production
- Always enable signature validation
- Use proper key management (Vault)
- Secure all API endpoints
- Enable rate limiting
- Set up proper network isolation

## 📚 Related Documentation

- Setup: `../01-getting-started/`
- Backend Integration: `../02-backend-integration/`
- Testing: `../04-testing/`

