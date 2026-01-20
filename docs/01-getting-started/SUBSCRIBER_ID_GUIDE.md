# 🔑 Subscriber ID Guide for ONEST Network

## What is a Subscriber ID?

A **Subscriber ID** is your unique identifier in the BECKN/ONEST network. It's like your "username" that identifies your platform to other participants in the network.

- **For BAP (Job Seeker Platform)**: Your BAP subscriber ID
- **For BPP (Job Provider Platform)**: Your BPP subscriber ID

## How to Get Your Subscriber ID

### Step 1: Register with ONEST Network

Contact the ONEST team to register your platform. They will:

1. **Provide you with a Subscriber ID** (or ask you to generate one)
2. **Register your platform** in the ONEST registry
3. **Provide network configuration** details

**What ONEST team needs from you:**
- Your platform name
- Your platform URL/domain
- Your public key (for signing)
- Your callback URLs (where you receive BECKN callbacks)

### Step 2: Generate Keys (If Not Provided)

If ONEST asks you to generate your own subscriber ID and keys:

```bash
# Generate Ed25519 key pair (recommended for BECKN)
openssl genpkey -algorithm ed25519 -out private_key.pem
openssl pkey -in private_key.pem -pubout -out public_key.pem

# Extract keys in base64 format (for simplekeymanager)
PRIVATE_KEY=$(openssl pkey -in private_key.pem -outform DER | tail -c +13 | head -c 32 | base64)
PUBLIC_KEY=$(openssl pkey -in private_key.pem -pubout -outform DER | tail -c +13 | head -c 32 | base64)

echo "Private Key (base64): $PRIVATE_KEY"
echo "Public Key (base64): $PUBLIC_KEY"
```

**Send to ONEST:**
- Your chosen subscriber ID (e.g., `my-job-platform.com`)
- Your public key (base64 format)

### Step 3: Configure in BECKN-ONIX

Once you have your subscriber ID from ONEST, update your configuration:

#### For BAP (Job Seeker Platform)

Edit `config/local-simple.yaml`:

```yaml
modules:
  - name: bapTxnReceiver
    handler:
      plugins:
        keyManager:
          id: simplekeymanager
          config:
            networkParticipant: YOUR_BAP_SUBSCRIBER_ID  # ← Update this
            keyId: bap-key
            signingPrivateKey: YOUR_PRIVATE_KEY_BASE64
            signingPublicKey: YOUR_PUBLIC_KEY_BASE64
            # ... rest of config

  - name: bapTxnCaller
    handler:
      plugins:
        keyManager:
          id: simplekeymanager
          config:
            networkParticipant: YOUR_BAP_SUBSCRIBER_ID  # ← Update this
            keyId: bap-key
            signingPrivateKey: YOUR_PRIVATE_KEY_BASE64
            signingPublicKey: YOUR_PUBLIC_KEY_BASE64
            # ... rest of config
```

#### For BPP (Job Provider Platform)

Edit `config/local-simple.yaml`:

```yaml
modules:
  - name: bppTxnReceiver
    handler:
      plugins:
        keyManager:
          id: simplekeymanager
          config:
            networkParticipant: YOUR_BPP_SUBSCRIBER_ID  # ← Update this
            keyId: bpp-key
            signingPrivateKey: YOUR_PRIVATE_KEY_BASE64
            signingPublicKey: YOUR_PUBLIC_KEY_BASE64
            # ... rest of config

  - name: bppTxnCaller
    handler:
      plugins:
        keyManager:
          id: simplekeymanager
          config:
            networkParticipant: YOUR_BPP_SUBSCRIBER_ID  # ← Update this
            keyId: bpp-key
            signingPrivateKey: YOUR_PRIVATE_KEY_BASE64
            signingPublicKey: YOUR_PUBLIC_KEY_BASE64
            # ... rest of config
```

### Step 4: Update Request Payloads

When sending requests, use your subscriber ID in the `bap_id` or `bpp_id` field:

**BAP Search Request:**
```json
{
  "context": {
    "domain": "onest:jobs",
    "version": "1.0.0",
    "action": "search",
    "bap_id": "YOUR_BAP_SUBSCRIBER_ID",  // ← Use your subscriber ID
    "bap_uri": "https://your-platform.com/beckn",
    // ... rest of context
  }
}
```

**BPP Response:**
```json
{
  "context": {
    "domain": "onest:jobs",
    "version": "1.0.0",
    "action": "on_search",
    "bpp_id": "YOUR_BPP_SUBSCRIBER_ID",  // ← Use your subscriber ID
    "bpp_uri": "https://your-platform.com/beckn",
    // ... rest of context
  }
}
```

## Current Configuration (Local Testing)

Currently, for local testing without ONEST registration, we're using:

- **BAP**: `bap-network` (in `networkParticipant`)
- **BPP**: `bpp-network` (in `networkParticipant`)

These are **placeholder values** for local testing only.

## Production Configuration

For production with ONEST:

1. **Replace** `bap-network` with your actual BAP subscriber ID
2. **Replace** `bpp-network` with your actual BPP subscriber ID
3. **Use the keys** provided by ONEST (or the ones you generated and registered)
4. **Enable signing** (remove the `# - sign` comments in config)
5. **Enable signature validation** (remove the `# validateSign` comments)

## Example: Complete Setup

### 1. Get Subscriber ID from ONEST
```
BAP Subscriber ID: job-seeker-platform.onest.network
BPP Subscriber ID: job-provider-platform.onest.network
```

### 2. Update Config
```yaml
# BAP module
keyManager:
  id: simplekeymanager
  config:
    networkParticipant: job-seeker-platform.onest.network  # ← Your BAP ID
    keyId: bap-onest-key
    signingPrivateKey: <your-private-key>
    signingPublicKey: <your-public-key>

# BPP module
keyManager:
  id: simplekeymanager
  config:
    networkParticipant: job-provider-platform.onest.network  # ← Your BPP ID
    keyId: bpp-onest-key
    signingPrivateKey: <your-private-key>
    signingPublicKey: <your-public-key>
```

### 3. Restart Adapter
```bash
cd install
docker compose -f docker-compose-adapter.yml restart onix-adapter
```

## Important Notes

1. **Subscriber ID Format**: Usually follows domain format (e.g., `platform.onest.network` or `platform.com`)

2. **Keys Must Match**: The keys in your config must match the public key you registered with ONEST

3. **One Subscriber ID per Role**: 
   - If you're only BAP → use one subscriber ID
   - If you're only BPP → use one subscriber ID
   - If you're both → use two different subscriber IDs

4. **Registry Lookup**: ONEST network uses a registry to look up subscriber IDs and their public keys for signature validation

5. **Testing**: For local testing, you can use placeholder IDs (`bap-network`, `bpp-network`), but for production, you MUST use your registered subscriber IDs

## Troubleshooting

### Error: "subscriberID not set"
- **Cause**: Subscriber ID not configured in keyManager
- **Fix**: Update `networkParticipant` in your config

### Error: "signature validation failed"
- **Cause**: Public key mismatch or wrong subscriber ID
- **Fix**: Verify your public key matches what's registered with ONEST

### Error: "keyset not found"
- **Cause**: Subscriber ID not found in registry
- **Fix**: Ensure you're registered with ONEST and using the correct subscriber ID

## Next Steps

1. ✅ Contact ONEST team to register
2. ✅ Get your subscriber IDs
3. ✅ Update `config/local-simple.yaml` with your subscriber IDs
4. ✅ Update keys if provided by ONEST
5. ✅ Test with ONEST network
6. ✅ Enable signing and validation for production

---

**Questions?** Contact ONEST support or check the main [BACKEND_INTEGRATION_GUIDE.md](../02-backend-integration/BACKEND_INTEGRATION_GUIDE.md)

