param(
    [string]$DockerHubUsername = "darkkenn",
    [string]$Tag = "1.0.0"
)

$ErrorActionPreference = "Stop"

$BackendImage = "$DockerHubUsername/food-ordering-backend:$Tag"
$FrontendImage = "$DockerHubUsername/food-ordering-frontend:$Tag"

Write-Host "Building backend image: $BackendImage" -ForegroundColor Cyan
docker build -t $BackendImage ./backend

Write-Host "Building frontend image: $FrontendImage" -ForegroundColor Cyan
docker build -t $FrontendImage ./frontend

Write-Host "`nBuilt images:" -ForegroundColor Green
docker images | Select-String "food-ordering-"

Write-Host "`nNext steps to push to Docker Hub:" -ForegroundColor Yellow
Write-Host "  docker login"
Write-Host "  docker push $BackendImage"
Write-Host "  docker push $FrontendImage"
