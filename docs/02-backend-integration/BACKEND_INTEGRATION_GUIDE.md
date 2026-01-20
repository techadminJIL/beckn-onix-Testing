# 🔌 Step-by-Step: Connect Your Actual Backend to BECKN-ONIX

## 📋 Overview

This guide will help you replace the mock backend with your real backend API. Your backend needs to handle two types of requests:

1. **BAP Callbacks** - Receive job listings from other providers (when users search)
2. **BPP Requests** - Handle job search requests from seekers (when they search your jobs)

---

## 🎯 Step 1: Understand What Your Backend Needs to Handle

### A. BAP Callbacks (Job Seeker Side)

When a job seeker searches, your backend receives callbacks with job listings from various providers:

| Endpoint | Purpose | When Called |
|----------|---------|-------------|
| `POST /api/beckn/bap/callbacks/on_search` | Receive job listings | After user searches |
| `POST /api/beckn/bap/callbacks/on_select` | Receive job details | After user selects a job |
| `POST /api/beckn/bap/callbacks/on_confirm` | Application confirmed | After user applies |

### B. BPP Requests (Job Provider Side)

When someone searches for jobs, your backend receives requests to return your job listings:

| Endpoint | Purpose | When Called |
|----------|---------|-------------|
| `POST /api/beckn/bpp/requests/search` | Search your job database | When someone searches |
| `POST /api/beckn/bpp/requests/select` | Get specific job details | When someone views a job |
| `POST /api/beckn/bpp/requests/confirm` | Process application | When someone applies |

---

## 🚀 Step 2: Update Routing Configuration

### 2.1 Find Your Backend URL

Your backend URL should be accessible from the Docker container. Use one of these:

- **If backend is on same machine**: `http://host.docker.internal:YOUR_PORT`
- **If backend is on different machine**: `http://YOUR_IP:YOUR_PORT`
- **If backend is in Docker**: `http://YOUR_CONTAINER_NAME:YOUR_PORT`

### 2.2 Update BPP Receiver Routing

Edit `config/local-simple-routing-BPPReceiver.yaml`:

```yaml
routingRules:
  # ONEST Jobs domain - routes to YOUR backend
  - domain: "onest:jobs"
    version: "1.0.0"
    targetType: "url"
    target:
      url: "http://host.docker.internal:YOUR_BACKEND_PORT/api/beckn/bpp/requests"
    endpoints:
      - search
      - select
      - init
      - confirm
      - status
      - cancel
      - update
```

**Replace `YOUR_BACKEND_PORT` with your actual port (e.g., 5000, 8000, 3000)**

### 2.3 Update BAP Receiver Routing

Edit `config/local-simple-routing.yaml`:

```yaml
routingRules:
  # ONEST Jobs domain - routes BAP callbacks to YOUR backend
  - domain: "onest:jobs"
    version: "1.0.0"
    targetType: "url"
    target:
      url: "http://host.docker.internal:YOUR_BACKEND_PORT/api/beckn/bap/callbacks"
    endpoints:
      - on_search
      - on_select
      - on_init
      - on_confirm
      - on_status
      - on_cancel
      - on_update
```

**Replace `YOUR_BACKEND_PORT` with your actual port**

---

## 💻 Step 3: Implement Backend Endpoints

### 3.1 BPP Request Handler: Search Jobs

**Endpoint**: `POST /api/beckn/bpp/requests/search`

**What it does**: When someone searches for jobs, this endpoint is called. You need to:
1. Extract search parameters from the request
2. Query your job database
3. Format results as BECKN catalog
4. Send response back via BPP Caller

**Example Implementation** (Node.js/Express):

```javascript
const express = require('express');
const axios = require('axios');
const app = express();

app.use(express.json());

app.post('/api/beckn/bpp/requests/search', async (req, res) => {
  try {
    const { context, message } = req.body;
    
    // Extract search parameters
    const searchTerm = message.intent?.item?.descriptor?.name || '';
    const location = message.intent?.fulfillment?.location?.city?.name || '';
    const skills = extractSkills(message.intent?.item?.tags);
    
    console.log(`🔍 Searching for: ${searchTerm} in ${location}`);
    
    // Query your job database
    const jobs = await db.jobs.find({
      $or: [
        { title: { $regex: searchTerm, $options: 'i' } },
        { description: { $regex: searchTerm, $options: 'i' } }
      ],
      location: location || { $exists: true },
      status: 'active'
    });
    
    // Format as BECKN catalog
    const catalog = {
      providers: [{
        id: 'YOUR_COMPANY_ID',  // Your company/employer ID
        descriptor: {
          name: 'Your Company Name',
          short_desc: 'Your company description',
          images: [{ url: 'https://yourcompany.com/logo.png' }]
        },
        items: jobs.map(job => ({
          id: job.id.toString(),
          descriptor: {
            name: job.title,
            long_desc: job.description,
            images: job.images || []
          },
          price: {
            currency: 'INR',
            value: job.salary_min?.toString() || '0',
            offered_value: job.salary_max?.toString() || job.salary_min?.toString() || '0'
          },
          tags: [
            {
              descriptor: { name: 'job_requirements' },
              list: [
                { descriptor: { name: 'experience_years' }, value: job.experience_required || '0' },
                { descriptor: { name: 'skills' }, value: job.skills?.join(', ') || '' },
                { descriptor: { name: 'qualification' }, value: job.qualification || '' }
              ]
            },
            {
              descriptor: { name: 'job_type' },
              list: [
                { descriptor: { name: 'type' }, value: job.job_type || 'FULL_TIME' }
              ]
            }
          ],
          location_ids: [job.location_id || 'LOC1']
        })),
        locations: jobs.map(job => ({
          id: job.location_id || 'LOC1',
          city: { name: job.city || location },
          address: job.address || ''
        })),
        fulfillments: [{
          id: 'F1',
          type: job.work_mode || 'HYBRID',  // REMOTE, ON_SITE, HYBRID
          tracking: false
        }]
      }]
    };
    
    // Send response back via BPP Caller
    const response = {
      context: {
        ...context,
        action: 'on_search',
        bpp_id: 'YOUR_BPP_ID',  // Your BPP ID
        bpp_uri: 'http://localhost:8081/bpp/caller'
      },
      message: {
        catalog: catalog
      }
    };
    
    // Send to BECKN adapter
    await axios.post('http://localhost:8081/bpp/caller/on_search', response);
    
    console.log(`✅ Sent ${jobs.length} jobs back`);
    
    // Acknowledge receipt
    res.json({ 
      message: { 
        ack: { status: "ACK" } 
      } 
    });
    
  } catch (error) {
    console.error('❌ Error in search:', error);
    res.status(500).json({ 
      message: { 
        ack: { status: "NACK" },
        error: { message: error.message }
      } 
    });
  }
});

// Helper function to extract skills
function extractSkills(tags) {
  if (!tags) return [];
  const skillsTag = tags.find(t => t.descriptor?.name === 'skills');
  return skillsTag?.list?.map(item => item.value) || [];
}
```

### 3.2 BPP Request Handler: Confirm Application

**Endpoint**: `POST /api/beckn/bpp/requests/confirm`

**What it does**: When someone applies for a job, this endpoint processes the application.

```javascript
app.post('/api/beckn/bpp/requests/confirm', async (req, res) => {
  try {
    const { context, message } = req.body;
    
    // Extract application data
    const order = message.order;
    const jobId = order.items[0]?.id;
    const applicant = order.fulfillments[0]?.customer;
    
    console.log(`📝 Processing application for job ${jobId}`);
    console.log(`   Applicant: ${applicant?.person?.name}`);
    
    // Save application to your database
    const application = await db.applications.create({
      job_id: jobId,
      applicant_name: applicant.person.name,
      applicant_email: applicant.contact.email,
      applicant_phone: applicant.contact.phone,
      resume_url: applicant.docs?.find(d => d.descriptor.name === 'Resume')?.url,
      status: 'SUBMITTED',
      transaction_id: context.transaction_id,
      created_at: new Date()
    });
    
    // Send confirmation back via BPP Caller
    const confirmResponse = {
      context: {
        ...context,
        action: 'on_confirm'
      },
      message: {
        order: {
          id: application.id.toString(),
          state: 'SUBMITTED',
          ...order,
          created_at: new Date().toISOString(),
          updated_at: new Date().toISOString()
        }
      }
    };
    
    await axios.post('http://localhost:8081/bpp/caller/on_confirm', confirmResponse);
    
    console.log(`✅ Application ${application.id} confirmed`);
    
    res.json({ 
      message: { 
        ack: { status: "ACK" } 
      } 
    });
    
  } catch (error) {
    console.error('❌ Error in confirm:', error);
    res.status(500).json({ 
      message: { 
        ack: { status: "NACK" },
        error: { message: error.message }
      } 
    });
  }
});
```

### 3.3 BAP Callback Handler: Receive Job Listings

**Endpoint**: `POST /api/beckn/bap/callbacks/on_search`

**What it does**: When a user searches, you receive job listings from various providers.

```javascript
app.post('/api/beckn/bap/callbacks/on_search', async (req, res) => {
  try {
    const { context, message } = req.body;
    
    // Extract job listings from BECKN catalog
    const providers = message.catalog?.providers || [];
    
    console.log(`📥 Received ${providers.length} provider(s) with job listings`);
    
    // Process each provider's jobs
    for (const provider of providers) {
      const jobs = provider.items || [];
      
      console.log(`   Provider: ${provider.descriptor.name} (${jobs.length} jobs)`);
      
      // Save or process jobs
      for (const job of jobs) {
        await db.job_listings.create({
          external_id: job.id,
          provider_id: provider.id,
          provider_name: provider.descriptor.name,
          title: job.descriptor.name,
          description: job.descriptor.long_desc,
          salary_min: parseInt(job.price.value),
          salary_max: parseInt(job.price.offered_value),
          currency: job.price.currency,
          location: provider.locations?.find(l => job.location_ids?.includes(l.id)),
          skills: extractJobSkills(job.tags),
          transaction_id: context.transaction_id,
          created_at: new Date()
        });
      }
    }
    
    // Notify your frontend (via WebSocket, SSE, or polling)
    // io.emit(`search_results:${context.transaction_id}`, { providers });
    
    res.json({ 
      message: { 
        ack: { status: "ACK" } 
      } 
    });
    
  } catch (error) {
    console.error('❌ Error in on_search callback:', error);
    res.status(500).json({ 
      message: { 
        ack: { status: "NACK" },
        error: { message: error.message }
      } 
    });
  }
});

// Helper function
function extractJobSkills(tags) {
  if (!tags) return [];
  const reqTag = tags.find(t => t.descriptor?.name === 'job_requirements');
  const skillsItem = reqTag?.list?.find(item => item.descriptor?.name === 'skills');
  return skillsItem?.value?.split(', ') || [];
}
```

### 3.4 BAP Callback Handler: Application Confirmation

**Endpoint**: `POST /api/beckn/bap/callbacks/on_confirm`

```javascript
app.post('/api/beckn/bap/callbacks/on_confirm', async (req, res) => {
  try {
    const { context, message } = req.body;
    
    const order = message.order;
    const applicationId = order.id;
    
    console.log(`✅ Application confirmed: ${applicationId}`);
    
    // Update application status in your database
    await db.applications.update({
      where: { transaction_id: context.transaction_id },
      data: {
        status: 'CONFIRMED',
        application_id: applicationId,
        confirmed_at: new Date()
      }
    });
    
    // Notify user
    // io.emit(`application:${context.transaction_id}`, { status: 'confirmed', id: applicationId });
    
    res.json({ 
      message: { 
        ack: { status: "ACK" } 
      } 
    });
    
  } catch (error) {
    console.error('❌ Error in on_confirm callback:', error);
    res.status(500).json({ 
      message: { 
        ack: { status: "NACK" } 
      } 
    });
  }
});
```

---

## 🔧 Step 4: Update Your Backend Server

### 4.1 Make Sure Your Backend is Running

```bash
# Start your backend (example for Node.js)
node server.js
# or
npm start
# or
python app.py
# etc.
```

### 4.2 Test Your Backend Directly

```bash
# Test BPP search endpoint
curl -X POST http://localhost:YOUR_PORT/api/beckn/bpp/requests/search \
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

# Should return: {"message": {"ack": {"status": "ACK"}}}
```

---

## 🔄 Step 5: Restart BECKN-ONIX Adapter

After updating routing configs, restart the adapter:

```bash
cd /Users/pryanshukumar/Documents/GitHub/beckn-onix/install
docker compose -f docker-compose-adapter.yml restart onix-adapter

# Wait a few seconds
sleep 5

# Check it's running
curl http://localhost:8081/health
```

---

## 🧪 Step 6: Test the Complete Flow

### 6.1 Test BPP Side (Your Jobs)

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
            "name": "Software Engineer"
          }
        }
      }
    }
  }'
```

**What should happen:**
1. Request goes to `/bpp/receiver/search`
2. ONIX routes it to `http://host.docker.internal:YOUR_PORT/api/beckn/bpp/requests/search`
3. Your backend processes it and sends response via `/bpp/caller/on_search`
4. Check your backend logs to see the request

### 6.2 Test BAP Side (Searching Jobs)

```bash
curl -X POST http://localhost:8081/bap/caller/search \
  -H "Content-Type: application/json" \
  -d '{
    "context": {
      "domain": "onest:jobs",
      "version": "1.0.0",
      "action": "search",
      "bap_id": "bap-network",
      "bap_uri": "http://localhost:8081/bap/receiver",
      "transaction_id": "test-001",
      "message_id": "msg-001",
      "timestamp": "2025-10-30T15:00:00.000Z"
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

**What should happen:**
1. Request goes to `/bap/caller/search`
2. ONIX routes it to BPP (or network)
3. BPP responds with jobs
4. Response comes to `/bap/receiver/on_search`
5. ONIX routes it to `http://host.docker.internal:YOUR_PORT/api/beckn/bap/callbacks/on_search`
6. Check your backend logs to see the callback

---

## 🐛 Step 7: Troubleshooting

### Problem: Backend not receiving requests

**Check 1: Is your backend running?**
```bash
curl http://localhost:YOUR_PORT/health
# or
curl http://localhost:YOUR_PORT/api/beckn/bpp/requests/search
```

**Check 2: Is the URL correct in routing config?**
```bash
# Check BPP receiver routing
cat config/local-simple-routing-BPPReceiver.yaml

# Make sure it uses:
# - host.docker.internal (if backend on same machine)
# - Correct port number
# - Correct path (/api/beckn/bpp/requests)
```

**Check 3: Can Docker reach your backend?**
```bash
# From inside the adapter container
docker exec onix-adapter curl http://host.docker.internal:YOUR_PORT/health
```

**Check 4: Check adapter logs**
```bash
cd install
docker compose -f docker-compose-adapter.yml logs -f onix-adapter | grep -i "error\|route\|backend"
```

### Problem: CORS errors

Add CORS headers to your backend:

```javascript
// Node.js/Express example
const cors = require('cors');
app.use(cors());

// Or manually
app.use((req, res, next) => {
  res.header('Access-Control-Allow-Origin', '*');
  res.header('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE');
  res.header('Access-Control-Allow-Headers', 'Content-Type, Authorization');
  next();
});
```

### Problem: Timeout errors

Increase timeout in your backend or adapter config:

```yaml
# In config/local-simple.yaml
http:
  timeout:
    read: 60  # Increase from 30
    write: 60
```

---

## 📝 Step 8: Complete Backend Example

Here's a complete minimal backend example:

```javascript
// server.js
const express = require('express');
const axios = require('axios');
const app = express();

app.use(express.json());

// BPP: Handle search requests
app.post('/api/beckn/bpp/requests/search', async (req, res) => {
  console.log('🔍 BPP: Search request received');
  
  const { context, message } = req.body;
  const searchTerm = message.intent?.item?.descriptor?.name || '';
  
  // TODO: Query your database
  const jobs = []; // Your database query here
  
  // Format response
  const response = {
    context: {
      ...context,
      action: 'on_search',
      bpp_id: 'YOUR_BPP_ID',
      bpp_uri: 'http://localhost:8081/bpp/caller'
    },
    message: {
      catalog: {
        providers: [{
          id: 'YOUR_COMPANY_ID',
          descriptor: { name: 'Your Company' },
          items: jobs.map(job => ({
            id: job.id,
            descriptor: { name: job.title, long_desc: job.description },
            price: { currency: 'INR', value: job.salary.toString() }
          }))
        }]
      }
    }
  };
  
  // Send back
  await axios.post('http://localhost:8081/bpp/caller/on_search', response);
  
  res.json({ message: { ack: { status: "ACK" } } });
});

// BAP: Receive job listings
app.post('/api/beckn/bap/callbacks/on_search', async (req, res) => {
  console.log('📥 BAP: Job listings received');
  
  const { context, message } = req.body;
  const providers = message.catalog?.providers || [];
  
  // TODO: Save to database or notify frontend
  console.log(`Received ${providers.length} providers`);
  
  res.json({ message: { ack: { status: "ACK" } } });
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`🚀 Backend running on port ${PORT}`);
  console.log(`📋 BPP endpoints: /api/beckn/bpp/requests/*`);
  console.log(`📋 BAP endpoints: /api/beckn/bap/callbacks/*`);
});
```

---

## ✅ Step 9: Verification Checklist

- [ ] Backend is running and accessible
- [ ] Routing configs updated with correct URL and port
- [ ] Adapter restarted after config changes
- [ ] BPP endpoint `/api/beckn/bpp/requests/search` implemented
- [ ] BAP endpoint `/api/beckn/bap/callbacks/on_search` implemented
- [ ] Test request reaches your backend (check logs)
- [ ] Response sent back via BPP Caller
- [ ] No errors in adapter logs
- [ ] No errors in backend logs

---

## 🎯 Quick Reference

### Your Backend Endpoints

```
POST /api/beckn/bpp/requests/search      → Search your jobs
POST /api/beckn/bpp/requests/confirm    → Process application
POST /api/beckn/bap/callbacks/on_search → Receive job listings
POST /api/beckn/bap/callbacks/on_confirm → Application confirmed
```

### BECKN-ONIX Endpoints

```
POST /bap/caller/search    → Send search (from your frontend)
POST /bap/receiver/on_search → Receive listings (routes to your backend)
POST /bpp/receiver/search   → Receive search (routes to your backend)
POST /bpp/caller/on_search  → Send listings (from your backend)
```

### Configuration Files

```
config/local-simple-routing-BPPReceiver.yaml  → BPP → Your Backend
config/local-simple-routing.yaml              → BAP → Your Backend
```

---

## 🚀 Next Steps

1. ✅ Implement the endpoints above
2. ✅ Update routing configs
3. ✅ Test with curl commands
4. ✅ Connect your frontend to `/bap/caller/*` endpoints
5. ✅ Deploy to production

---

**Need help?** Check the logs:
- Adapter: `docker compose logs -f onix-adapter`
- Your backend: Check your application logs



