# Access TestApp Services

## Port Forwarding Commands

Run these commands in separate terminals to access services locally:

### TestApp Application
```bash
kubectl port-forward service/home-ai-service 8080:80 -n home-ai
```
Access at: http://localhost:8080

### Grafana Dashboard
```bash
kubectl port-forward service/grafana-service 3000:3000 -n home-ai
```
Access at: http://localhost:3000
- Username: admin
- Password: admin123

### Prometheus
```bash
kubectl port-forward service/prometheus-service 9090:9090 -n home-ai
```
Access at: http://localhost:9090

### Ollama AI Service
```bash
kubectl port-forward service/ollama-service 11434:11434 -n home-ai
```
Access at: http://localhost:11434

## Check Pod Status
```bash
kubectl get pods -n home-ai
```

## Check Logs
```bash
# TestApp logs
kubectl logs -f deployment/home-ai-app -n home-ai

# Grafana logs
kubectl logs -f deployment/grafana -n home-ai

# Prometheus logs
kubectl logs -f deployment/prometheus -n home-ai

# Ollama logs
kubectl logs -f deployment/ollama -n home-ai
```
