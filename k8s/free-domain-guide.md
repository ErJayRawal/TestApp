# Free Domain Setup Guide for Cloudflare Tunnel

## 🆓 Best Free Domain Providers

### 1. Freenom (Most Popular)
- **Domains**: .tk, .ml, .ga, .cf, .gq
- **Duration**: 12 months (renewable)
- **Website**: https://www.freenom.com/

### 2. EU.org
- **Domains**: yourname.eu.org
- **Duration**: Permanent
- **Website**: https://nic.eu.org/

### 3. No-IP (Dynamic DNS)
- **Domains**: yourname.ddns.net, hopto.org, etc.
- **Duration**: 30 days (renewable)
- **Website**: https://www.noip.com/

## 🚀 Recommended: Freenom + Cloudflare

### Step 1: Get Free Domain from Freenom
1. Go to https://www.freenom.com/
2. Search for available domain (try: `yourname.tk`, `yourname.ml`, etc.)
3. Click **"Get it now"**
4. Select **12 months** period
5. Complete registration (use valid email)
6. Verify email address

### Step 2: Add Domain to Cloudflare
1. Login to Cloudflare Dashboard
2. Click **"+ Add a site"**
3. Enter your free domain (e.g., `yourname.tk`)
4. Select **Free plan**
5. Cloudflare will scan your DNS records

### Step 3: Update Nameservers
1. After adding domain, Cloudflare will show nameservers like:
   - `dina.ns.cloudflare.com`
   - `josh.ns.cloudflare.com`
2. Go back to Freenom dashboard
3. Go to **Domains → Manage Domain**
4. Click **"Management Tools" → "Nameservers"**
5. Replace with Cloudflare nameservers
6. Save changes

### Step 4: Configure Tunnel
1. In Cloudflare, go to **Access → Tunnels**
2. Select your tunnel
3. Click **"Configure tunnel"**
4. Add Public Hostname:
   - **Domain**: `yourname.tk`
   - **Service**: `http://home-ai-service.home-ai.svc.cluster.local:80`

## 🎯 Alternative: Cloudflare's Temporary Domain

If you don't want to register a domain, Cloudflare provides a temporary domain:

1. In tunnel dashboard, look for **"Quick Tunnels"**
2. Or check if your tunnel has a `.trycloudflare.com` address
3. Format: `https://random-words.trycloudflare.com`

## 🔧 EU.org Alternative (More Permanent)

### Step 1: Register EU.org Domain
1. Go to https://nic.eu.org/
2. Check availability (e.g., `yourname.eu.org`)
3. Submit registration form
4. Wait for approval (usually 24-48 hours)

### Step 2: Configure with Cloudflare
Same steps as Freenom above

## 📱 Quick Test Options

### Option 1: Use Localhost (Testing Only)
```bash
# Test with port forwarding
curl -X POST http://localhost:30080/api/ai/chat \
  -H "Content-Type: application/json" \
  -d '{"sessionId":"test","message":"Hello!"}'
```

### Option 2: Use ngrok (Alternative to Cloudflare)
```bash
# Install ngrok
winget install ngrok.ngrok

# Run tunnel
ngrok http 30080
```

## 🚨 Important Notes

### Freenom Limitations:
- Must renew every 12 months
- Cannot be transferred
- Some countries have restrictions
- Use valid information during registration

### EU.org Benefits:
- Permanent domain
- No renewal required
- More professional appearance
- Longer approval time

## 🎯 Recommended Action

**For immediate testing**: Use Cloudflare's temporary domain
**For long-term use**: Get `yourname.eu.org` domain
**For quick setup**: Get `yourname.tk` from Freenom

## 🔄 Next Steps After Domain Setup

1. Update tunnel hostname in Cloudflare
2. Test your endpoint: `https://yourdomain.com/api/ai/chat`
3. Set up SSL (automatic with Cloudflare)
4. Configure firewall rules if needed
