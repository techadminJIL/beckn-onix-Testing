# 🔧 BPP (Provider) Setup Guide

## 🎯 What is BPP?

**BPP (Beckn Provider Platform)** = **Job Provider Side**

When someone searches for jobs, your BPP backend receives the search request and returns your job listings.

---

## 📋 BPP Setup Steps

### Step 1: Update BPP Receiver Routing

**File**: `config/local-simple-routing-BPPReceiver.yaml`

Currently points to:
```yaml
url: "http://host.docker.internal:3000/api/beckn/bpp/requests"
```

**Update to your provider backend URL:**
```yaml
url: "http://host.docker.internal:YOUR_PORT/api/beckn/bpp/requests"
```

**Replace `YOUR_PORT` with your provider backend port** (e.g., 4002, 5000, 8000)

---

### Step 2: Implement BPP Backend Endpoints

Your provider backend needs these endpoints:

#### 1. Search Jobs Endpoint

**Endpoint**: `POST /api/beckn/bpp/requests/search`

**What it does**: When someone searches for jobs, this endpoint is called. You need to:
1. Extract search parameters
2. Query your job database
3. Format results as BECKN catalog
4. Send response back via BPP Caller

**Example Implementation**:

```javascript
app.post('/api/beckn/bpp/requests/search', async (req, res) => {
  try {
    const { context, message } = req.body;
    
    // Extract search parameters
    const searchTerm = message.intent?.item?.descriptor?.name || '';
    const location = message.intent?.fulfillment?.location?.city?.name || '';
    
    console.log(`🔍 BPP: Searching for "${searchTerm}" in ${location}`);
    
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
        id: 'YOUR_COMPANY_ID',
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
```

#### 2. Confirm Application Endpoint

**Endpoint**: `POST /api/beckn/bpp/requests/confirm`

```javascript
app.post('/api/beckn/bpp/requests/confirm', async (req, res) => {
  try {
    const { context, message } = req.body;
    
    // Extract application data
    const order = message.order;
    const jobId = order.items[0]?.id;
    const applicant = order.fulfillments[0]?.customer;
    
    console.log(`📝 BPP: Processing application for job ${jobId}`);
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

#### 3. Other Endpoints (Optional but Recommended)

- `POST /api/beckn/bpp/requests/select` - Get specific job details
- `POST /api/beckn/bpp/requests/init` - Initialize application
- `POST /api/beckn/bpp/requests/status` - Check application status
- `POST /api/beckn/bpp/requests/cancel` - Cancel application
- `POST /api/beckn/bpp/requests/update` - Update application

---

## 🔄 Complete BPP Flow

```
Job Seeker searches
    ↓
POST /bap/caller/search
    ↓
[Routing]
    ↓
POST /bpp/receiver/search
    ↓
[Routes to Your Provider Backend]
    ↓
POST http://host.docker.internal:YOUR_PORT/api/beckn/bpp/requests/search
    ↓
Your Backend:
  1. Queries job database
  2. Formats as BECKN catalog
  3. Sends response via BPP Caller
    ↓
POST /bpp/caller/on_search
    ↓
[Routes back to Seeker]
    ↓
POST /bap/receiver/on_search
    ↓
POST http://host.docker.internal:4001/api/beckn/bap/callbacks/on_search
    ↓
Seeker Backend receives job listings ✅
```

---

## 🧪 Testing BPP

### Test 1: Direct BPP Receiver Test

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
2. ONIX routes it to your provider backend
3. Your backend processes and sends response via `/bpp/caller/on_search`
4. Check your backend logs to see the request

### Test 2: Complete Flow (Seeker → Provider)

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
      "timestamp": "2025-11-11T18:00:00.000Z"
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
1. Seeker sends search request
2. Routes to your provider backend
3. Provider backend returns jobs
4. Jobs route back to seeker backend
5. Both backends receive their respective requests

---

## 📋 Configuration Checklist

- [ ] Update `config/local-simple-routing-BPPReceiver.yaml` with your provider backend URL
- [ ] Implement `POST /api/beckn/bpp/requests/search` endpoint
- [ ] Implement `POST /api/beckn/bpp/requests/confirm` endpoint
- [ ] Test that your backend can reach `http://localhost:8081/bpp/caller/on_search`
- [ ] Restart adapter after config changes
- [ ] Test complete flow end-to-end

---

## 🔧 Quick Setup

### Option 1: Use Helper Script

```bash
# Update BPP routing URL
./update-backend-url.sh
# When prompted, enter your provider backend URL
```

### Option 2: Manual Update

Edit `config/local-simple-routing-BPPReceiver.yaml`:

```yaml
routingRules:
  - domain: "onest:jobs"
    version: "1.0.0"
    targetType: "url"
    target:
      url: "http://host.docker.internal:YOUR_PORT/api/beckn/bpp/requests"
    endpoints:
      - search
      - confirm
      # ... other endpoints
```

Then restart:
```bash
cd install
docker compose -f docker-compose-adapter.yml restart onix-adapter
```

---

## 🎯 Summary

**BPP Setup = Provider Backend Setup**

1. **Update routing** to point to your provider backend
2. **Implement endpoints** to handle search requests
3. **Send responses** back via BPP Caller
4. **Test** the complete flow

**Your provider backend will:**
- Receive job search requests
- Query your job database
- Return job listings in BECKN format
- Process job applications

---

*Ready to set up BPP? Tell me your provider backend port and I'll update the config!*



