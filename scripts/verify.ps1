$ErrorActionPreference = "Continue"

Write-Host "=== Kubernetes Pods (food-ordering) ===" -ForegroundColor Cyan
kubectl get pods -n food-ordering -o wide

Write-Host "`n=== Kubernetes Services (food-ordering) ===" -ForegroundColor Cyan
kubectl get svc -n food-ordering

Write-Host "`n=== PersistentVolumeClaims (food-ordering) ===" -ForegroundColor Cyan
kubectl get pvc -n food-ordering

Write-Host "`n=== Monitoring Pods & Services (monitoring) ===" -ForegroundColor Cyan
kubectl get pods,svc -n monitoring

Write-Host "`n=== Testing Backend /health and /api/menu via kubectl exec ===" -ForegroundColor Cyan
$backendPod = kubectl get pods -n food-ordering -l app=backend -o jsonpath="{.items[0].metadata.name}"
if ($backendPod) {
    kubectl exec -n food-ordering $backendPod -- wget -qO- http://localhost:8080/health
    Write-Host ""
    kubectl exec -n food-ordering $backendPod -- wget -qO- http://localhost:8080/api/menu
    Write-Host ""
} else {
    Write-Host "No backend pod found." -ForegroundColor Red
}
