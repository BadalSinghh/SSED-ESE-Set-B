param(
    [string]$DockerHubUsername = "darkkenn",
    [string]$Tag = "1.0.0"
)

$ErrorActionPreference = "Stop"

Write-Host "1. Applying application namespace, ConfigMap, Secret, PVC, and workloads..." -ForegroundColor Cyan
kubectl apply -f k8s/00-namespace.yaml
kubectl apply -f k8s/01-configmap.yaml
& "$PSScriptRoot\create-secrets.ps1"
kubectl apply -f k8s/03-database-pvc.yaml
kubectl apply -f k8s/04-database.yaml
kubectl apply -f k8s/05-backend.yaml
kubectl apply -f k8s/06-frontend.yaml

Write-Host "2. Setting container images for $DockerHubUsername..." -ForegroundColor Cyan
kubectl set image deployment/backend backend="$DockerHubUsername/food-ordering-backend:$Tag" -n food-ordering
kubectl set image deployment/frontend frontend="$DockerHubUsername/food-ordering-frontend:$Tag" -n food-ordering

Write-Host "3. Deploying Prometheus in 'monitoring' namespace..." -ForegroundColor Cyan
kubectl apply -f prometheus/namespace.yaml
kubectl apply -f prometheus/configmap.yaml
kubectl apply -f prometheus/deployment.yaml
kubectl apply -f prometheus/service.yaml

Write-Host "4. Deploying Grafana in 'monitoring' namespace..." -ForegroundColor Cyan
kubectl apply -f grafana/configmap.yaml
kubectl apply -f grafana/deployment.yaml
kubectl apply -f grafana/service.yaml

Write-Host "`nDeployment manifests applied! Waiting for rollouts..." -ForegroundColor Green
kubectl rollout status deployment/mysql -n food-ordering --timeout=180s
kubectl rollout status deployment/backend -n food-ordering --timeout=180s
kubectl rollout status deployment/frontend -n food-ordering --timeout=120s
kubectl rollout status deployment/prometheus -n monitoring --timeout=120s
kubectl rollout status deployment/grafana -n monitoring --timeout=120s

Write-Host "`nAll deployments are ready!" -ForegroundColor Green
