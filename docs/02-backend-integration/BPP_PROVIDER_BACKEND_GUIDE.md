# 🔧 BPP Provider Backend Setup - Quick Guide

## ✅ Configuration Complete!

**Your Provider Backend URL**: `http://host.docker.internal:4002/api/beckn/bpp/requests`

**BECKN-ONIX Adapter**: Running and configured ✅

---

## 📋 What Your Provider Backend Needs to Implement

### Required Endpoints:

Your backend on **port 4002** needs these endpoints:

| Endpoint | Purpose | Priority |
|----------|---------|----------|
| `POST /api/beckn/bpp/requests/search` | Return job listings | **REQUIRED** |
| `POST /api/beckn/bpp/requests/confirm` | Process applications | **REQUIRED** |
| `POST /api/beckn/bpp/requests/select` | Get job details | Recommended |
| `POST /api/beckn/bpp/requests/init` | Initialize application | Recommended |

---

## 🎯 Endpoint 1: Search Jobs (REQUIRED)

### Endpoint: `POST /api/beckn/bpp/requests/search`

**What happens:**
1. Job seeker searches for jobs
2. BECKN-ONIX routes request to your backend
3. You query your job database
4. You send job listings back via BPP Caller

### Request Format:
```json
{
  "context": {
    "domain": "onest:jobs",
    "version": "1.0.0",
    "action": "search",
    "transaction_id": "...",
    "message_id": "..."
  },
  "message": {
    "intent": {
      "item": {
        "descriptor": {
          "name": "Software Engineer"  // Search term
        }
      },
      "fulfillment": {
        "location": {
          "city": {
            "name": "Bangalore"  // Location
          }
        }
      }
    }
  }
}
```

### Your Response:
```json
{
  "message": {
    "ack": {
      "status": "ACK"
    }
  }
}
```

### Implementation Example:

```javascript
const express = require('express');
const axios = require('axios');
const app = express();

app.use(express.json());

app.post('/api/beckn/bpp/requests/search', async (req, res) => {
  try {
    const { context, message } = req.body;
    
    // 1. Extract search parameters
    const searchTerm = message.intent?.item?.descriptor?.name || '';
    const location = message.intent?.fulfillment?.location?.city?.name || '';
    
    console.log(`🔍 BPP: Searching for "${searchTerm}" in ${location}`);
    
    // 2. Query your job database
    const jobs = await db.jobs.find({
      $or: [
        { title: { $regex: searchTerm, $options: 'i' } },
        { description: { $regex: searchTerm, $options: 'i' } }
      ],
      location: location || { $exists: true },
      status: 'active'
    });
    
    // 3. Format as BECKN catalog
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
    
    // 4. Send response back via BPP Caller
    const response = {
      context: {
        ...context,
        action: 'on_search',
        bpp_id: 'YOUR_BPP_ID',  // Your BPP ID (e.g., 'bpp-network' for testing)
        bpp_uri: 'http://localhost:8081/bpp/caller'
      },
      message: {
        catalog: catalog
      }
    };
    
    // Send to BECKN adapter
    await axios.post('http://localhost:8081/bpp/caller/on_search', response);
    
    console.log(`✅ Sent ${jobs.length} jobs back`);
    
    // 5. Acknowledge receipt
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

const PORT = 4002;
app.listen(PORT, () => {
  console.log(`🚀 Provider Backend running on port ${PORT}`);
  console.log(`📋 BPP endpoints: /api/beckn/bpp/requests/*`);
});
```

---

## 🎯 Endpoint 2: Confirm Application (REQUIRED)

### Endpoint: `POST /api/beckn/bpp/requests/confirm`

**What happens:**
1. Job seeker submits application
2. BECKN-ONIX routes to your backend
3. You save the application
4. You send confirmation back via BPP Caller

### Request Format:
```json
{
  "context": {
    "domain": "onest:jobs",
    "action": "confirm",
    "transaction_id": "...",
    "message_id": "..."
  },
  "message": {
    "order": {
      "provider": {
        "id": "YOUR_COMPANY_ID"
      },
      "items": [
        {
          "id": "job-123"  // Job ID
        }
      ],
      "fulfillments": [
        {
          "customer": {
            "person": {
              "name": "John Doe",
              "age": "28"
            },
            "contact": {
              "phone": "+91-9876543210",
              "email": "john@example.com"
            },
            "docs": [
              {
                "descriptor": { "name": "Resume" },
                "url": "https://example.com/resume.pdf"
              }
            ]
          }
        }
      ]
    }
  }
}
```

### Implementation Example:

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

---

## 🔄 Complete Flow

```
Job Seeker searches
    ↓
POST /bap/caller/search (BECKN-ONIX)
    ↓
POST /bpp/receiver/search (BECKN-ONIX)
    ↓
POST http://host.docker.internal:4002/api/beckn/bpp/requests/search
    ↓
Your Provider Backend:
  1. Queries job database
  2. Formats as BECKN catalog
  3. Sends via POST http://localhost:8081/bpp/caller/on_search
    ↓
POST /bap/receiver/on_search (BECKN-ONIX)
    ↓
POST http://host.docker.internal:4001/api/beckn/bap/callbacks/on_search
    ↓
Seeker Backend receives job listings ✅
```

---

## 🧪 Testing

### Test 1: Check if BECKN-ONIX can reach your backend

```bash
# From your machine
curl -X POST http://localhost:4002/api/beckn/bpp/requests/search \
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

### Test 2: Test through BECKN-ONIX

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
            "name": "DevOps Engineer"
          }
        }
      }
    }
  }'
```

**What to check:**
- ✅ Your backend receives the request (check logs)
- ✅ Your backend sends response via `http://localhost:8081/bpp/caller/on_search`
- ✅ No errors in adapter logs

---

## 📋 Quick Checklist

- [ ] Backend running on port 4002
- [ ] Endpoint `POST /api/beckn/bpp/requests/search` implemented
- [ ] Endpoint `POST /api/beckn/bpp/requests/confirm` implemented
- [ ] Backend can reach `http://localhost:8081/bpp/caller/on_search`
- [ ] Test request reaches your backend
- [ ] Response sent back successfully

---

## 🔗 Important URLs

| Service | URL | Purpose |
|---------|-----|---------|
| **Your Provider Backend** | `http://localhost:4002` | Your backend server |
| **BECKN-ONIX Adapter** | `http://localhost:8081` | BECKN middleware |
| **BPP Caller** | `http://localhost:8081/bpp/caller/on_search` | Send responses back |

---

## ⚠️ Important Notes

1. **Always send response back via BPP Caller**
   - After processing, send response to: `http://localhost:8081/bpp/caller/on_search`
   - This routes the job listings back to the seeker

2. **Acknowledge immediately**
   - Return `{"message": {"ack": {"status": "ACK"}}}` quickly
   - Then process and send response asynchronously if needed

3. **BPP ID for testing**
   - Use `bpp-network` as `bpp_id` in responses (matches config)
   - Or update config with your actual BPP ID

---

## ✅ Configuration Summary

- **BPP Routing**: `http://host.docker.internal:4002/api/beckn/bpp/requests`
- **BECKN-ONIX**: Running on port 8081
- **Status**: Ready for implementation

---

**Your provider backend team can now implement the endpoints and test!** 🚀



