# Online Food Ordering System — Kubernetes, Prometheus & Grafana (Set B Practical)

## 1. Project Overview

This repository contains the complete containerized, Kubernetes-deployed, and Prometheus/Grafana-monitored **Online Food Ordering System ("Campus Eats")** for the **SSED (AI316B) Set B Practical Examination**.

Customers can browse the menu (`/api/menu`) and place demo orders (`/api/orders`) through an Angular 18 frontend served by Nginx, backed by a Java 17 Spring Boot 3.3.5 REST API connected to MySQL 8.0, with full observability via Spring Boot Actuator, Micrometer Prometheus metrics, Prometheus scraping, a provisioned Grafana dashboard, and latency alerting.

---

## 2. Architecture Explanation

```text
User Browser
   │
   ▼  (NodePort 30080 / minikube service / port-forward)
[Frontend Service (NodePort :80)] ──► [Angular 18 + Nginx Pods (replicas: 2)]
                                             │
                                             │  /api/* & /actuator/* (Nginx reverse proxy)
                                             ▼
                                   [Backend Service (ClusterIP :8080)]
                                             │
                                             ▼
                                   [Spring Boot 3.3.5 Pod (:8080)]
                                      ├── /health (Liveness & Readiness)
                                      ├── /api/menu, /api/orders, /api/slow
                                      └── /actuator/prometheus (Micrometer)
                                             │
                                             │  JDBC (mysql.food-ordering.svc.cluster.local:3306)
                                             ▼
                                   [MySQL Service (ClusterIP :3306)] ──► [MySQL 8.0 Pod] ──► [PVC: mysql-pvc (1Gi)]

Monitoring Namespace (`monitoring`):
[Prometheus (:9090, NodePort 30090)] ──(scrapes every 15s)──► backend.food-ordering.svc.cluster.local:8080/actuator/prometheus
   ▲
   │  PromQL Datasource
[Grafana (:3000, NodePort 30300)]
   ├── Dashboard: "Food Ordering Application Performance" (4 panels)
   └── Alert Rule: "High Backend 95th Percentile Latency" (p95 > 1s for 2m, min traffic > 0.05 req/s)
```

---

## 3. Technologies Used

- **Frontend:** Angular `^18.2.0`, TypeScript `~5.5.4`, Nginx `1.27-alpine`
- **Backend:** Java 17 (`eclipse-temurin:17-jre-alpine`), Spring Boot `3.3.5`, Spring Web, Spring JDBC, Spring Boot Actuator, Micrometer Prometheus Registry
- **Database:** MySQL `8.0` with Kubernetes `PersistentVolumeClaim`
- **Containerization:** Docker multi-stage builds (`maven:3.9.9-eclipse-temurin-17-alpine`, `node:20-alpine`)
- **Orchestration:** Kubernetes (Minikube `1.39.0`, `kubectl 1.36.1`)
- **Monitoring & Alerting:** Prometheus `v2.53.1`, Grafana `11.1.0`

---

## 4. Prerequisites

Verified target environment:
- Windows 11 Home with WSL 2 (Ubuntu)
- Docker Desktop (`4.99.0` / Engine `29.9.3`)
- Minikube (`1.39.0`, driver: `docker`, CPUs: `2`, memory: `3072 MB`)
- `kubectl` (`1.36.1`)
- Docker Hub account (`darkkenn`)

Start Minikube (if not already running):
```powershell
minikube start --driver=docker --cpus=2 --memory=3072
```

---

## 5. Repository Structure

```text
SSED-ESE-Set-B/
├── backend/
│   ├── src/
│   ├── Dockerfile
│   ├── .dockerignore
│   └── pom.xml
├── frontend/
│   ├── src/
│   ├── angular.json
│   ├── nginx.conf
│   ├── Dockerfile
│   ├── .dockerignore
│   └── package.json
├── k8s/
│   ├── 00-namespace.yaml
│   ├── 01-configmap.yaml
│   ├── 02-secret.yaml
│   ├── 03-database-pvc.yaml
│   ├── 04-database.yaml
│   ├── 05-backend.yaml
│   ├── 06-frontend.yaml
│   └── 07-ingress.yaml
├── prometheus/
│   ├── prometheus.yml
│   ├── namespace.yaml
│   ├── configmap.yaml
│   ├── deployment.yaml
│   └── service.yaml
├── grafana/
│   ├── provisioning/
│   │   ├── datasources/datasource.yaml
│   │   ├── dashboards/dashboard.yaml
│   │   └── alerting/alert-rules.yaml
│   ├── dashboards/food-ordering-performance.json
│   ├── configmap.yaml
│   ├── deployment.yaml
│   └── service.yaml
├── scripts/
│   ├── build-images.ps1
│   ├── create-secrets.ps1
│   ├── deploy.ps1
│   └── verify.ps1
├── documentation/
│   └── implementation-report.md
├── .env.example
├── .gitignore
├── docker-compose.yml
└── README.md
```

---

## 6. Docker Image Build Instructions

Docker Hub images:
- Backend: `darkkenn/food-ordering-backend:1.0.0`
- Frontend: `darkkenn/food-ordering-frontend:1.0.0`

### Option A: Using PowerShell helper script
```powershell
.\scripts\build-images.ps1
```

### Option B: Manual Docker commands (PowerShell or Ubuntu WSL)
```powershell
# Build backend
docker build -t darkkenn/food-ordering-backend:1.0.0 ./backend

# Build frontend
docker build -t darkkenn/food-ordering-frontend:1.0.0 ./frontend

# Verify built images
docker images | Select-String "food-ordering-"
```

*(Note: If you build locally without pushing to Docker Hub and want Minikube to use local images directly, run `& minikube -p minikube docker-env --shell powershell | Invoke-Expression` before `docker build`, or run `minikube image load darkkenn/food-ordering-backend:1.0.0` and `minikube image load darkkenn/food-ordering-frontend:1.0.0`.)*

---

## 7. Docker Hub Push Instructions

```powershell
# 1. Log in to Docker Hub (enter your username and password/token when prompted)
docker login

# 2. Push backend image
docker push darkkenn/food-ordering-backend:1.0.0

# 3. Push frontend image
docker push darkkenn/food-ordering-frontend:1.0.0
```

Expected output: `1.0.0: digest: sha256:... size: ...` for both images.

---

## 8. Secret Creation Instructions

Do **not** commit real passwords to Git. Create a local `.env` file from `.env.example` (`.env` is gitignored):

```powershell
Copy-Item .env.example .env
# Edit .env with your chosen local passwords if desired
.\scripts\create-secrets.ps1
```

Or create the Secret directly with `kubectl`:
```powershell
kubectl create namespace food-ordering --dry-run=client -o yaml | kubectl apply -f -
kubectl create secret generic food-ordering-secret `
  --namespace food-ordering `
  --from-literal=MYSQL_USER=food `
  --from-literal=MYSQL_PASSWORD=change-me `
  --from-literal=MYSQL_ROOT_PASSWORD=change-root-me `
  --dry-run=client -o yaml | kubectl apply -f -
```

---

## 9. Kubernetes Deployment Instructions

### Option A: Automated PowerShell script
```powershell
.\scripts\deploy.ps1
```

### Option B: Step-by-step `kubectl apply`
```powershell
# 1. Application namespace, config, secrets, storage, and workloads
kubectl apply -f k8s/00-namespace.yaml
kubectl apply -f k8s/01-configmap.yaml
.\scripts\create-secrets.ps1
kubectl apply -f k8s/03-database-pvc.yaml
kubectl apply -f k8s/04-database.yaml
kubectl apply -f k8s/05-backend.yaml
kubectl apply -f k8s/06-frontend.yaml

# 2. Confirm deployments use your Docker Hub images (already set in k8s/05-backend.yaml and k8s/06-frontend.yaml)
kubectl set image deployment/backend backend=darkkenn/food-ordering-backend:1.0.0 -n food-ordering
kubectl set image deployment/frontend frontend=darkkenn/food-ordering-frontend:1.0.0 -n food-ordering

# 3. Deploy Prometheus
kubectl apply -f prometheus/namespace.yaml
kubectl apply -f prometheus/configmap.yaml
kubectl apply -f prometheus/deployment.yaml
kubectl apply -f prometheus/service.yaml

# 4. Deploy Grafana (with provisioned datasource, dashboard, and alert rule)
kubectl apply -f grafana/configmap.yaml
kubectl apply -f grafana/deployment.yaml
kubectl apply -f grafana/service.yaml
```

*(Optional Ingress: If you enable `minikube addons enable ingress`, you can also run `kubectl apply -f k8s/07-ingress.yaml` and map `food-ordering.local` in your hosts file. NodePort + `minikube service` / `port-forward` works without Ingress.)*

---

## 10. Verification Commands

Run `.\scripts\verify.ps1` or execute individually:

```powershell
kubectl get pods -n food-ordering
```
Expected output:
```text
NAME                        READY   STATUS    RESTARTS   AGE
backend-xxxxxxxxxx-xxxxx    1/1     Running   0          1m
frontend-xxxxxxxxxx-xxxxx   1/1     Running   0          1m
frontend-xxxxxxxxxx-xxxxx   1/1     Running   0          1m
mysql-xxxxxxxxxx-xxxxx      1/1     Running   0          1m
```

```powershell
kubectl get svc -n food-ordering
```
Expected output: `mysql` (`ClusterIP`, `3306/TCP`), `backend` (`ClusterIP`, `8080/TCP`), `frontend` (`NodePort`, `80:30080/TCP`).

```powershell
kubectl get pvc -n food-ordering
```
Expected output: `mysql-pvc` with `STATUS: Bound`, `CAPACITY: 1Gi`, `STORAGECLASS: standard`.

```powershell
kubectl get pods,svc -n monitoring
```
Expected output: `prometheus` and `grafana` pods `1/1 Running`, services `prometheus` (`30090`) and `grafana` (`30300`).

---

## 11. Application Access URL

### Method 1: Minikube Service (Recommended on Windows + Docker driver)
```powershell
minikube service frontend -n food-ordering
```
This opens the **Campus Eats** Angular UI in your default browser.

### Method 2: Port Forwarding
```powershell
kubectl port-forward svc/frontend -n food-ordering 8081:80
```
Then open: `http://localhost:8081`

---

## 12. API Testing Instructions

With `kubectl port-forward svc/frontend -n food-ordering 8081:80` running:

1. **Health Check:**
   ```powershell
   curl.exe -s http://localhost:8081/api/health
   ```
   Expected: `{"status":"ok"}`

2. **Retrieve Menu:**
   ```powershell
   curl.exe -s http://localhost:8081/api/menu
   ```
   Expected: JSON array with Margherita Pizza (`249`), Veg Burger (`129`), Pasta Alfredo (`199`).

3. **Submit Demo Order:**
   ```powershell
   curl.exe -s -X POST http://localhost:8081/api/orders -H "Content-Type: application/json" -d '{"items":[{"id":1,"name":"Margherita Pizza","price":249}]}'
   ```
   Expected: `{"message":"Demo order received","orderId":"FOOD-...","items":[...]}`

4. **Check Prometheus Metrics Endpoint (via backend port-forward or frontend proxy):**
   ```powershell
   curl.exe -s http://localhost:8081/actuator/prometheus | Select-String "http_server_requests_seconds"
   ```

---

## 13. Prometheus Access URL

```powershell
minikube service prometheus -n monitoring
# OR
kubectl port-forward svc/prometheus -n monitoring 9090:9090
```
Open `http://localhost:9090`.
- Go to **Status → Targets** and verify `food-ordering-spring` (`http://backend.food-ordering.svc.cluster.local:8080/actuator/prometheus`) is **UP**.

---

## 14. Grafana Access URL

```powershell
minikube service grafana -n monitoring
# OR
kubectl port-forward svc/grafana -n monitoring 3000:3000
```
Open `http://localhost:3000`.
- **Username:** `admin`
- **Password:** `admin`
- Navigate to **Dashboards → Food Ordering → Food Ordering Application Performance**.

---

## 15. Required PromQL Queries

1. **HTTP Request Rate (requests/sec over 5m):**
   ```promql
   sum(rate(http_server_requests_seconds_count[5m]))
   ```
   *Explanation:* Computes the total per-second rate of all HTTP requests handled by Spring Boot across all endpoints and status codes.

2. **95th Percentile HTTP Response Latency (seconds):**
   ```promql
   histogram_quantile(
     0.95,
     sum by (le) (
       rate(http_server_requests_seconds_bucket[5m])
     )
   )
   ```
   *Explanation:* Aggregates Micrometer's `http_server_requests_seconds_bucket` histogram (enabled via `management.metrics.distribution.percentiles-histogram.http.server.requests=true`) across all instances/URIs and calculates the 95th percentile response time in seconds.

3. **HTTP 5xx Response Rate (errors/sec over 5m):**
   ```promql
   sum(rate(http_server_requests_seconds_count{status=~"5.."}[5m]))
   ```
   *Explanation:* Filters `http_server_requests_seconds_count` for HTTP 5xx server error status codes and computes the per-second error rate.

---

## 16. Dashboard Explanation

The provisioned dashboard **`Food Ordering Application Performance`** (`grafana/dashboards/food-ordering-performance.json`) refreshes every `10s` and includes 4 panels:
1. **HTTP Request Rate** (`timeseries`, unit `reqps`) — monitors overall API traffic.
2. **95th Percentile HTTP Response Latency** (`timeseries`, unit `s`, red threshold at `1s`) — monitors tail latency against the 1s SLA.
3. **HTTP 5xx Response Rate** (`timeseries`, unit `reqps`) — tracks server-side failures.
4. **Backend Pod Availability / Readiness** (`stat`, `up{job="food-ordering-spring"}`) — displays `UP / READY` (`1`) or `DOWN` (`0`). *(Note: `kube-state-metrics` is not deployed by default in this lightweight Minikube stack; if `kube-state-metrics` is added, `kube_pod_status_ready{namespace="food-ordering", pod=~"backend.*"}` can be used as documented in the panel description.)*

---

## 17. Alert Rule Explanation

Provisioned in `grafana/provisioning/alerting/alert-rules.yaml`:
- **Rule Name:** `High Backend 95th Percentile Latency`
- **Evaluation Interval:** `30s`
- **Pending Duration (`for`):** `2m` (2 consecutive minutes)
- **Condition:** `($A > 1) && ($B > 0.05)` where:
  - `$A` = `histogram_quantile(0.95, sum by (le) (rate(http_server_requests_seconds_bucket[5m])))`
  - `$B` = `sum(rate(http_server_requests_seconds_count[5m]))` (minimum traffic guard: > 0.05 req/s to prevent false alerts during idle periods)
  - `noDataState: OK`, `execErrState: OK`

### Demonstrating the Alert Rule
With `kubectl port-forward svc/frontend -n food-ordering 8081:80` running, send slow requests (`1.5s` each) for ~3 minutes:
```powershell
1..120 | ForEach-Object { curl.exe -s "http://localhost:8081/api/slow?delayMs=1500" > $null; Start-Sleep -Seconds 1 }
```
Then open Grafana → **Alerting → Alert rules** and expand **High Backend 95th Percentile Latency** to observe its state transition from `Normal` → `Pending` → `Firing`.

---

## 18. Troubleshooting

- **Backend pod stuck in `Init:0/1`:** MySQL is still initializing or `mysql` Service is not ready. Check `kubectl logs -n food-ordering -l app=mysql`.
- **`ErrImagePull` / `ImagePullBackOff`:** Ensure you pushed `darkkenn/food-ordering-backend:1.0.0` and `darkkenn/food-ordering-frontend:1.0.0` to Docker Hub (`docker push ...`).
- **`mysql-pvc` stuck in `Pending`:** Verify Minikube default storageclass exists (`kubectl get storageclass`).
- **Prometheus target `DOWN`:** Check `kubectl get endpoints backend -n food-ordering` and verify `curl` to `/actuator/prometheus` works.
- **No data in Grafana p95 panel:** Generate traffic (`GET /api/menu` or `POST /api/orders`) and wait 15–30 seconds for Prometheus to scrape.

---

## 19. Cleanup Instructions

Only run when you are finished with your examination and have captured all screenshots:
```powershell
kubectl delete -f grafana/
kubectl delete -f prometheus/
kubectl delete -f k8s/
```

---

## 20. Screenshot Checklist for Examination Evidence

Save screenshots in `documentation/screenshots/` (or attach to your Moodle submission):
1. `01-docker-images.png` — `docker images` showing both `food-ordering-backend:1.0.0` and `food-ordering-frontend:1.0.0`.
2. `02-dockerhub-repos.png` — Docker Hub repository page showing both pushed `1.0.0` tags.
3. `03-k8s-pods-svc-pvc.png` — `kubectl get pods,svc,pvc -n food-ordering` showing Running/Ready pods and `Bound` PVC.
4. `04-app-ui-order.png` — Browser showing **Campus Eats** menu loaded and `"Demo order received — FOOD-..."` message.
5. `05-actuator-prometheus.png` — `/actuator/prometheus` output showing `http_server_requests_seconds_bucket` metrics.
6. `06-prometheus-targets.png` — Prometheus **Targets** page showing `food-ordering-spring` as `UP`.
7. `07-promql-queries.png` — Prometheus Graph/Table showing the 3 required PromQL queries returning values.
8. `08-grafana-dashboard.png` — Grafana **Food Ordering Application Performance** dashboard showing all 4 panels with live data.
9. `09-grafana-alert-firing.png` — Grafana **Alert rules** page showing `High Backend 95th Percentile Latency` in `Pending`/`Firing` state.
10. `10-github-pr.png` — GitHub Pull Request from your fork to the instructor's original repository.
