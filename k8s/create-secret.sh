#!/bin/bash
# Replace YOUR_TUNNEL_TOKEN_HERE with your actual Cloudflare tunnel token

kubectl create secret generic cloudflare-secret \
  --from-literal=token=YOUR_TUNNEL_TOKEN_HERE \
  -n home-ai

echo "Secret created successfully!"
kubectl get secret cloudflare-secret -n home-ai
