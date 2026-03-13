# Cloudflare Tunnel Setup Instructions

## Prerequisites
- Cloudflare account
- Domain added to Cloudflare
- cloudflared CLI installed

## Step 1: Install cloudflared
```bash
# Windows
winget install --id Cloudflare.cloudflared

# Or download from: https://github.com/cloudflare/cloudflared/releases/latest
```

## Step 2: Login and Create Tunnel
```bash
# Login to Cloudflare
cloudflared tunnel login

# Create tunnel
cloudflared tunnel create home-ai-tunnel

# Get tunnel token
cloudflared tunnel token home-ai-tunnel
```

## Step 3: Configure Tunnel
Create a config file `config.yml`:
```yaml
tunnel: home-ai-tunnel
credentials-file: /path/to/credentials.json

ingress:
  - hostname: your-domain.com
    service: http://home-ai-service.home-ai.svc.cluster.local:80
  - service: http_status:404
```

## Step 4: Get Token for Kubernetes
```bash
# This token will be used in Kubernetes
cloudflared tunnel token home-ai-tunnel
```

## Step 5: Update Kubernetes
```bash
# Create secret with your token
kubectl create secret generic cloudflare-secret \
  --from-literal=token=YOUR_TUNNEL_TOKEN_HERE \
  -n home-ai

# Deploy tunnel
kubectl apply -f k8s/setup-cloudflare-tunnel.yml
```
