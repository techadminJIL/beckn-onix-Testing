#!/usr/bin/env node

const http = require('http');
const url = require('url');

const PORT = 3000;

// Simple request logger
function logRequest(req, body) {
  console.log('\n' + '='.repeat(60));
  console.log(`📥 ${req.method} ${req.url}`);
  console.log('Time:', new Date().toISOString());
  if (body) {
    try {
      const parsed = JSON.parse(body);
      console.log('Transaction ID:', parsed.context?.transaction_id);
      console.log('Action:', parsed.context?.action);
      console.log('Domain:', parsed.context?.domain);
    } catch (e) {
      console.log('Body:', body.substring(0, 200));
    }
  }
  console.log('='.repeat(60));
}

// Create HTTP server
const server = http.createServer((req, res) => {
  let body = '';
  
  req.on('data', chunk => {
    body += chunk.toString();
  });
  
  req.on('end', () => {
    logRequest(req, body);
    
    const parsedUrl = url.parse(req.url, true);
    const pathname = parsedUrl.pathname;
    
    // Set CORS headers
    res.setHeader('Content-Type', 'application/json');
    res.setHeader('Access-Control-Allow-Origin', '*');
    
    try {
      const requestData = body ? JSON.parse(body) : {};
      
      // BAP Callbacks - Receive responses from job providers
      if (pathname === '/api/beckn/bap/callbacks/on_search') {
        console.log('✅ BAP: Received job listings from providers');
        const providers = requestData.message?.catalog?.providers || [];
        console.log(`   Found ${providers.length} provider(s)`);
        providers.forEach((p, i) => {
          console.log(`   Provider ${i + 1}: ${p.descriptor?.name} (${p.items?.length || 0} jobs)`);
        });
        
        res.writeHead(200);
        res.end(JSON.stringify({ message: { ack: { status: "ACK" } } }));
        return;
      }
      
      if (pathname === '/api/beckn/bap/callbacks/on_select') {
        console.log('✅ BAP: Received job details');
        res.writeHead(200);
        res.end(JSON.stringify({ message: { ack: { status: "ACK" } } }));
        return;
      }
      
      if (pathname === '/api/beckn/bap/callbacks/on_confirm') {
        console.log('✅ BAP: Application confirmed');
        const orderId = requestData.message?.order?.id;
        console.log(`   Application ID: ${orderId}`);
        res.writeHead(200);
        res.end(JSON.stringify({ message: { ack: { status: "ACK" } } }));
        return;
      }
      
      // BPP Requests - Handle incoming job search requests
      if (pathname === '/api/beckn/bpp/requests/search') {
        console.log('✅ BPP: Received search request');
        const searchTerm = requestData.message?.intent?.item?.descriptor?.name;
        console.log(`   Searching for: ${searchTerm}`);
        
        // Mock job catalog
        const mockResponse = {
          context: {
            ...requestData.context,
            action: 'on_search',
            bpp_id: 'your-job-platform.com',
            bpp_uri: 'http://localhost:8081/bpp/caller'
          },
          message: {
            catalog: {
              providers: [
                {
                  id: 'PROVIDER_1',
                  descriptor: {
                    name: 'Tech Company India',
                    short_desc: 'Leading software company',
                    images: [{ url: 'https://example.com/logo.png' }]
                  },
                  items: [
                    {
                      id: 'JOB_001',
                      descriptor: {
                        name: 'Senior Software Engineer',
                        long_desc: 'Looking for experienced engineer with Python, React, AWS'
                      },
                      price: {
                        currency: 'INR',
                        value: '1500000',
                        offered_value: '1800000'
                      },
                      tags: [
                        {
                          descriptor: { name: 'job_requirements' },
                          list: [
                            { descriptor: { name: 'experience_years' }, value: '3-5' },
                            { descriptor: { name: 'skills' }, value: 'Python, React, AWS' },
                            { descriptor: { name: 'qualification' }, value: 'B.Tech/M.Tech' }
                          ]
                        }
                      ],
                      location_ids: ['LOC1']
                    },
                    {
                      id: 'JOB_002',
                      descriptor: {
                        name: 'DevOps Engineer',
                        long_desc: 'Kubernetes, Docker, CI/CD expert needed'
                      },
                      price: {
                        currency: 'INR',
                        value: '1200000',
                        offered_value: '1500000'
                      },
                      tags: [
                        {
                          descriptor: { name: 'job_requirements' },
                          list: [
                            { descriptor: { name: 'experience_years' }, value: '2-4' },
                            { descriptor: { name: 'skills' }, value: 'Kubernetes, Docker, Jenkins' }
                          ]
                        }
                      ],
                      location_ids: ['LOC1']
                    }
                  ],
                  locations: [
                    {
                      id: 'LOC1',
                      city: { name: 'Bangalore' },
                      address: 'MG Road, Bangalore, Karnataka'
                    }
                  ]
                }
              ]
            }
          }
        };
        
        // Send response back through BPP Caller
        console.log('   📤 Sending job listings back via BPP Caller...');
        sendToBecknAdapter('http://localhost:8081/bpp/caller/on_search', mockResponse);
        
        res.writeHead(200);
        res.end(JSON.stringify({ message: { ack: { status: "ACK" } } }));
        return;
      }
      
      if (pathname === '/api/beckn/bpp/requests/confirm') {
        console.log('✅ BPP: Received job application');
        const applicant = requestData.message?.order?.fulfillments?.[0]?.customer?.person?.name;
        console.log(`   Applicant: ${applicant}`);
        
        const confirmResponse = {
          context: {
            ...requestData.context,
            action: 'on_confirm'
          },
          message: {
            order: {
              id: 'APP_' + Date.now(),
              state: 'SUBMITTED',
              ...requestData.message.order,
              created_at: new Date().toISOString(),
              updated_at: new Date().toISOString()
            }
          }
        };
        
        console.log('   📤 Sending confirmation back via BPP Caller...');
        sendToBecknAdapter('http://localhost:8081/bpp/caller/on_confirm', confirmResponse);
        
        res.writeHead(200);
        res.end(JSON.stringify({ message: { ack: { status: "ACK" } } }));
        return;
      }
      
      // Default response
      res.writeHead(404);
      res.end(JSON.stringify({ 
        error: 'Endpoint not found',
        available_endpoints: [
          '/api/beckn/bap/callbacks/on_search',
          '/api/beckn/bap/callbacks/on_select',
          '/api/beckn/bap/callbacks/on_confirm',
          '/api/beckn/bpp/requests/search',
          '/api/beckn/bpp/requests/confirm'
        ]
      }));
      
    } catch (error) {
      console.error('❌ Error:', error.message);
      res.writeHead(500);
      res.end(JSON.stringify({ error: error.message }));
    }
  });
});

// Helper to send requests to BECKN adapter
function sendToBecknAdapter(endpoint, data) {
  const postData = JSON.stringify(data);
  const urlObj = new URL(endpoint);
  
  const options = {
    hostname: urlObj.hostname,
    port: urlObj.port,
    path: urlObj.pathname,
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Content-Length': Buffer.byteLength(postData)
    }
  };
  
  const req = http.request(options, (res) => {
    let responseBody = '';
    res.on('data', (chunk) => { responseBody += chunk; });
    res.on('end', () => {
      if (res.statusCode === 200) {
        console.log('   ✅ Successfully sent to BECKN adapter');
      } else {
        console.log(`   ⚠️  BECKN adapter responded with: ${res.statusCode}`);
        console.log('   Response:', responseBody);
      }
    });
  });
  
  req.on('error', (error) => {
    console.error('   ❌ Error sending to BECKN adapter:', error.message);
  });
  
  req.write(postData);
  req.end();
}

// Start server
server.listen(PORT, () => {
  console.log('\n' + '🚀'.repeat(30));
  console.log('Mock Job Platform Backend Started');
  console.log('🚀'.repeat(30));
  console.log(`\n📍 Running on: http://localhost:${PORT}`);
  console.log('\n📋 Available Endpoints:');
  console.log('   BAP Callbacks (receive from providers):');
  console.log('   - POST /api/beckn/bap/callbacks/on_search');
  console.log('   - POST /api/beckn/bap/callbacks/on_select');
  console.log('   - POST /api/beckn/bap/callbacks/on_confirm');
  console.log('\n   BPP Requests (handle from seekers):');
  console.log('   - POST /api/beckn/bpp/requests/search');
  console.log('   - POST /api/beckn/bpp/requests/confirm');
  console.log('\n💡 Waiting for requests...\n');
});





