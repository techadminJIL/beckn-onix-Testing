# ⚡ Quick Backend Integration - 5 Steps

## 🎯 Goal
Connect your actual backend to BECKN-ONIX adapter.

---

## Step 1: Update Routing Configs (2 minutes)

### Option A: Use the helper script
```bash
cd /Users/pryanshukumar/Documents/GitHub/beckn-onix
./update-backend-url.sh
# Enter your backend URL when prompted (e.g., http://host.docker.internal:3000)
```

### Option B: Manual update

**Edit `config/local-simple-routing-BPPReceiver.yaml`:**
```yaml
routingRules:
  - domain: "onest:jobs"
    version: "1.0.0"
    targetType: "url"
    target:
      url: "http://host.docker.internal:YOUR_PORT/api/beckn/bpp/requests"  # ← Change YOUR_PORT
    endpoints:
      - search
      - confirm
```

**Edit `config/local-simple-routing.yaml`:**
```yaml
routingRules:
  - domain: "onest:jobs"
    version: "1.0.0"
    targetType: "url"
    target:
      url: "http://host.docker.internal:YOUR_PORT/api/beckn/bap/callbacks"  # ← Change YOUR_PORT
    endpoints:
      - on_search
      - on_confirm
```

**Important:** 
- Use `host.docker.internal` (not `localhost`) if backend is on same machine
- Use your actual backend port (e.g., 3000, 5000, 8000)

---

## Step 2: Implement Backend Endpoints (15-30 minutes)

Your backend needs these 4 endpoints:

### 1. BPP: Search Jobs
```javascript
POST /api/beckn/bpp/requests/search

// Extract search term
const searchTerm = req.body.message.intent.item.descriptor.name;

// Query your database
const jobs = await db.jobs.find({ title: searchTerm });

// Format as BECKN catalog
const catalog = {
  providers: [{
    id: 'YOUR_COMPANY_ID',
    descriptor: { name: 'Your Company' },
    items: jobs.map(job => ({
      id: job.id,
      descriptor: { name: job.title, long_desc: job.description },
      price: { currency: 'INR', value: job.salary.toString() }
    }))
  }]
};

// Send back via BPP Caller
await axios.post('http://localhost:8081/bpp/caller/on_search', {
  context: { ...req.body.context, action: 'on_search' },
  message: { catalog }
});

// Acknowledge
res.json({ message: { ack: { status: "ACK" } } });
```

### 2. BPP: Process Application
```javascript
POST /api/beckn/bpp/requests/confirm

// Extract application data
const applicant = req.body.message.order.fulfillments[0].customer;

// Save to database
await db.applications.create({
  name: applicant.person.name,
  email: applicant.contact.email,
  // ... other fields
});

// Send confirmation back
await axios.post('http://localhost:8081/bpp/caller/on_confirm', {
  context: { ...req.body.context, action: 'on_confirm' },
  message: {
    order: {
      id: applicationId,
      state: 'SUBMITTED',
      ...req.body.message.order
    }
  }
});

res.json({ message: { ack: { status: "ACK" } } });
```

### 3. BAP: Receive Job Listings
```javascript
POST /api/beckn/bap/callbacks/on_search

// Extract job listings
const providers = req.body.message.catalog.providers;

// Process each provider's jobs
for (const provider of providers) {
  for (const job of provider.items) {
    // Save to database or notify frontend
    await db.job_listings.create({
      external_id: job.id,
      provider_name: provider.descriptor.name,
      title: job.descriptor.name,
      // ... other fields
    });
  }
}

res.json({ message: { ack: { status: "ACK" } } });
```

### 4. BAP: Application Confirmed
```javascript
POST /api/beckn/bap/callbacks/on_confirm

// Update application status
await db.applications.update({
  where: { transaction_id: req.body.context.transaction_id },
  data: { status: 'CONFIRMED' }
});

res.json({ message: { ack: { status: "ACK" } } });
```

**Full example:** See `BACKEND_INTEGRATION_GUIDE.md` for complete code.

---

## Step 3: Restart Adapter (1 minute)

```bash
cd /Users/pryanshukumar/Documents/GitHub/beckn-onix/install
docker compose -f docker-compose-adapter.yml restart onix-adapter

# Wait a few seconds
sleep 5

# Verify it's running
curl http://localhost:8081/health
```

---

## Step 4: Test Connection (2 minutes)

### Test 1: Check if adapter can reach your backend
```bash
cd /Users/pryanshukumar/Documents/GitHub/beckn-onix
./test-backend-connection.sh
```

### Test 2: Send a test request
```bash
curl -X POST http://localhost:8081/bpp/receiver/search \
  -H "Content-Type: application/json" \
  -d '{
    "context": {
      "domain": "onest:jobs",
      "version": "1.0.0",
      "action": "search"
    },
    "message": {
      "intent": {
        "item": {
          "descriptor": {
            "name": "Software Engineer"
          }
        }
      }
    }
  }'
```

**What to check:**
- ✅ Your backend receives the request (check backend logs)
- ✅ Your backend sends response via `/bpp/caller/on_search`
- ✅ No errors in adapter logs

---

## Step 5: Verify Everything Works (2 minutes)

```bash
# Check adapter logs
cd install
docker compose -f docker-compose-adapter.yml logs --tail=50 onix-adapter

# Check your backend logs
# (depends on your backend - check your application logs)

# Test complete flow
curl -X POST http://localhost:8081/bap/caller/search \
  -H "Content-Type: application/json" \
  -d @test-search-request.json
```

---

## ✅ Checklist

- [ ] Routing configs updated with your backend URL
- [ ] Backend endpoints implemented
- [ ] Backend is running and accessible
- [ ] Adapter restarted
- [ ] Test request reaches your backend
- [ ] Response sent back successfully
- [ ] No errors in logs

---

## 🐛 Common Issues

### Issue: "Connection refused"
**Solution:** 
- Use `host.docker.internal` instead of `localhost`
- Check your backend is running
- Verify port number is correct

### Issue: "404 Not Found"
**Solution:**
- Check endpoint path matches exactly: `/api/beckn/bpp/requests/search`
- Verify your backend route is correct

### Issue: "Timeout"
**Solution:**
- Increase timeout in `config/local-simple.yaml`
- Check your backend responds quickly

---

## 📚 Full Documentation

For detailed implementation examples, see:
- **`BACKEND_INTEGRATION_GUIDE.md`** - Complete guide with code examples
- **`WORKING_SETUP_GUIDE.md`** - General setup guide

---

## 🎯 Quick Commands Reference

```bash
# Update backend URL
./update-backend-url.sh

# Test connection
./test-backend-connection.sh

# Restart adapter
cd install && docker compose -f docker-compose-adapter.yml restart onix-adapter

# View logs
cd install && docker compose -f docker-compose-adapter.yml logs -f onix-adapter
```

---

**That's it! Your backend should now be connected to BECKN-ONIX.** 🎉



