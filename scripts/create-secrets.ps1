param(
    [string]$Namespace = "food-ordering",
    [string]$EnvFile = ".env"
)

$ErrorActionPreference = "Stop"

$DbUser = "food"
$DbPassword = "change-me"
$DbRootPassword = "change-root-me"

if (Test-Path $EnvFile) {
    Write-Host "Loading credentials from $EnvFile..." -ForegroundColor Cyan
    Get-Content $EnvFile | ForEach-Object {
        if ($_ -match '^\s*([^#][^=]+)=(.*)$') {
            $key = $matches[1].Trim()
            $val = $matches[2].Trim()
            if ($key -eq "MYSQL_USER") { $DbUser = $val }
            if ($key -eq "MYSQL_PASSWORD") { $DbPassword = $val }
            if ($key -eq "MYSQL_ROOT_PASSWORD") { $DbRootPassword = $val }
        }
    }
} else {
    Write-Host "No .env file found. Using placeholder values from .env.example (recommended to copy .env.example to .env and customize)." -ForegroundColor Yellow
}

kubectl create namespace $Namespace --dry-run=client -o yaml | kubectl apply -f -

kubectl create secret generic food-ordering-secret `
    --namespace $Namespace `
    --from-literal=MYSQL_USER="$DbUser" `
    --from-literal=MYSQL_PASSWORD="$DbPassword" `
    --from-literal=MYSQL_ROOT_PASSWORD="$DbRootPassword" `
    --dry-run=client -o yaml | kubectl apply -f -

Write-Host "Secret 'food-ordering-secret' applied in namespace '$Namespace'." -ForegroundColor Green
