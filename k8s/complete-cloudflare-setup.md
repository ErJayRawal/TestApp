# Complete Cloudflare Tunnel Setup for TestApp

## Prerequisites
- Cloudflare account with a domain
- kubectl access to your cluster

## Step 1: Create Cloudflare Tunnel

### Option A: Via Cloudflare Dashboard (Easiest)
1. Login to [Cloudflare Dashboard](https://dash.cloudflare.com/)
2. Go to **Access → Tunnels**
3. Click **"Create tunnel"**
4. Name it: `home-ai-tunnel`
5. Select **"Kubernetes"** as environment
6. **Copy the tunnel token** (looks like: `eyJhIjoi...`)

### Option B: Via CLI
```bash
# Install cloudflared
winget install --id Cloudflare.cloudflared

# Login
cloudflared tunnel login

# Create tunnel
cloudflared tunnel create home-ai-tunnel

# Get token
cloudflared tunnel token home-ai-tunnel
```

## Step 2: Configure Tunnel in Cloudflare Dashboard

After creating the tunnel, you need to configure the routing:

1. In the tunnel setup, click **"Configure tunnel"**
2. Add a **Public Hostname**:
   - **Domain**: `your-domain.com` (or `api.your-domain.com`)
   - **Service**: `http://home-ai-service.home-ai.svc.cluster.local:80`
   - **Path**: `/api/*` (optional, for API routes only)

3. Alternative configuration for full access:
   - **Domain**: `your-domain.com`
   - **Service**: `http://home-ai-service.home-ai.svc.cluster.local:80`

## Step 3: Deploy to Kubernetes

```bash
# 1. Create the secret with your token
kubectl create secret generic cloudflare-secret \
  --from-literal=token=YOUR_COPIED_TUNNEL_TOKEN \
  -n home-ai

# 2. Deploy the tunnel
kubectl apply -f k8s/setup-cloudflare-tunnel.yml

# 3. Verify deployment
kubectl get pods -n home-ai | grep cloudflare
kubectl logs -n home-ai deployment/cloudflare-tunnel
```

## Step 4: Test the Setup

```bash
# Check tunnel status
kubectl logs -n home-ai deployment/cloudflare-tunnel -f

# Test your endpoint
curl -X POST https://your-domain.com/api/ai/chat \
  -H "Content-Type: application/json" \
  -d '{"sessionId":"test","message":"Hello from Cloudflare!"}'
```

## Step 5: Optional - Add Custom Domain Routing

For more advanced routing, create a ConfigMap:

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: cloudflare-config
  namespace: home-ai
data:
  config.yml: |
    tunnel: home-ai-tunnel
    credentials-file: /etc/cloudflared/creds/credentials.json
    
    ingress:
      - hostname: api.your-domain.com
        service: http://home-ai-service.home-ai.svc.cluster.local:80
      - service: http_status:404
```

## Troubleshooting

### Common Issues:
1. **Tunnel not connecting**: Check the token is correct
2. **502 Bad Gateway**: Verify service name and namespace
3. **DNS not resolving**: Ensure DNS is configured in Cloudflare

### Debug Commands:
```bash
# Check tunnel logs
kubectl logs -n home-ai deployment/cloudflare-tunnel

# Check service connectivity
kubectl exec -n home-ai deployment/cloudflare-tunnel -- \
  curl http://home-ai-service.home-ai.svc.cluster.local:80/actuator/health

# Check secret
kubectl get secret cloudflare-secret -n home-ai -o yaml
```

## Security Benefits
- ✅ HTTPS automatically enforced
- ✅ DDoS protection
- ✅ No exposed ports on your machine
- ✅ Web Application Firewall (WAF) available
- ✅ Access control and authentication options

## Next Steps
1. Set up custom domain
2. Configure WAF rules
3. Set up access policies if needed
4. Monitor tunnel usage in Cloudflare dashboard
