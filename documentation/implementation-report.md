# Set B DevOps Practical — Implementation Report

## 1. What Was Already Present

Before any changes, the repository (`SSED-ESE-Set-B` on branch `master`, commit `6a84d00`) contained:
- **Backend (`backend/`):**
  - `pom.xml`: Spring Boot `3.3.5`, Java `17`, `spring-boot-starter-web`, `spring-boot-starter-actuator`, `micrometer-registry-prometheus`, `spring-boot-starter-jdbc`, `mysql-connector-j`.
  - `FoodApiApplication.java` and `MenuController.java`: REST endpoints `/api/menu`, `/api/orders`, `/api/health`, and `/health`.
  - `application.properties`: Port `8080`, Actuator exposure (`health,info,prometheus`), MySQL datasource defaults (`jdbc:mysql://mysql:3306/food`).
  - `backend/Dockerfile`: Empty (`0` bytes).
- **Frontend (`frontend/`):**
  - Angular `18.2.0` (`@angular-devkit/build-angular:application`, `outputPath: dist/food-ui`), `src/main.ts`, `src/index.html`, `src/styles.css`.
  - `nginx.conf`: Configured to serve `/usr/share/nginx/html` and proxy `/api/` and `/actuator/` to `http://backend:8080`.
  - `frontend/Dockerfile`: Empty (`0` bytes).
- **Kubernetes (`k8s/`):**
  - Eight empty (`0` byte) placeholder files: `00-namespace.yaml` through `07-ingress.yaml`.
- **Prometheus (`prometheus/`):**
  - `prometheus.yml` configured to scrape `backend:8080` at `/actuator/prometheus`.
- **Root:**
  - `.env.example` with placeholder MySQL variables.
  - `docker-compose.yml`: Empty (`0` bytes).
  - `README.md`: Original Set B question paper.

---

## 2. What Was Implemented

1. **Containerization (Q1 Part A):**
   - Multi-stage `backend/Dockerfile` (`maven:3.9.9-eclipse-temurin-17-alpine` builder → `eclipse-temurin:17-jre-alpine` non-root runtime) + `backend/.dockerignore`.
   - Multi-stage `frontend/Dockerfile` (`node:20-alpine` Angular 18 production build from `dist/food-ui/browser` → `nginx:1.27-alpine`) + `frontend/.dockerignore`.
   - `docker-compose.yml` for optional local Compose testing.
2. **Backend Observability & Alert-Test Support (Q2 Part A & C):**
   - Enabled `management.metrics.distribution.percentiles-histogram.http.server.requests=true` in `backend/src/main/resources/application.properties` so Micrometer exports `http_server_requests_seconds_bucket` (required for `histogram_quantile(0.95, ...)`).
   - Added `allowPublicKeyRetrieval=true` to the default MySQL JDBC URL for MySQL 8.0 compatibility.
   - Added `GET /api/slow?delayMs=1500` (capped at `5000` ms) in `MenuController.java` to allow controlled latency testing for the Grafana alert rule.
3. **Kubernetes Manifests (Q1 Part B):**
   - `food-ordering` Namespace, `food-ordering-config` ConfigMap, `food-ordering-secret` template Secret, `mysql-pvc` (1Gi RWO using default StorageClass), `mysql` Deployment + ClusterIP Service, `backend` Deployment (with `wait-for-mysql` initContainer, `/health` liveness/readiness probes, resource requests/limits) + ClusterIP Service, `frontend` Deployment (2 replicas, resource requests/limits) + NodePort Service (`30080`), and optional `food-ordering-ingress` Ingress.
4. **Prometheus Monitoring (Q2 Part A):**
   - Updated `prometheus/prometheus.yml` to scrape `backend.food-ordering.svc.cluster.local:8080/actuator/prometheus` every `15s`.
   - Created `monitoring` Namespace, `prometheus-config` ConfigMap, `prometheus` Deployment (`prom/prometheus:v2.53.1`), and `prometheus` NodePort Service (`30090`).
5. **Grafana Dashboard & Alerting (Q2 Part B & C):**
   - Provisioned Prometheus datasource (`grafana/provisioning/datasources/datasource.yaml`).
   - Provisioned dashboard provider (`grafana/provisioning/dashboards/dashboard.yaml`) and exported dashboard JSON (`grafana/dashboards/food-ordering-performance.json`) titled **Food Ordering Application Performance** with all 4 required panels.
   - Provisioned Unified Alerting rule (`grafana/provisioning/alerting/alert-rules.yaml`) titled **High Backend 95th Percentile Latency** (`p95 > 1s` for `2m` with minimum traffic guard `rate > 0.05 req/s`).
   - Created `grafana/configmap.yaml`, `grafana/deployment.yaml`, and `grafana/service.yaml` (NodePort `30300`).
6. **Automation Scripts & Documentation:**
   - PowerShell helper scripts in `scripts/` (`build-images.ps1`, `create-secrets.ps1`, `deploy.ps1`, `verify.ps1`).
   - Complete 20-section practical guide in `README.md` and `.gitignore`.

---

## 3. Existing Files Modified

- [README.md](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/README.md)
- [docker-compose.yml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/docker-compose.yml)
- [backend/Dockerfile](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/backend/Dockerfile)
- [backend/src/main/resources/application.properties](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/backend/src/main/resources/application.properties)
- [backend/src/main/java/edu/lab/food/MenuController.java](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/backend/src/main/java/edu/lab/food/MenuController.java)
- [frontend/Dockerfile](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/frontend/Dockerfile)
- [k8s/00-namespace.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/k8s/00-namespace.yaml)
- [k8s/01-configmap.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/k8s/01-configmap.yaml)
- [k8s/02-secret.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/k8s/02-secret.yaml)
- [k8s/03-database-pvc.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/k8s/03-database-pvc.yaml)
- [k8s/04-database.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/k8s/04-database.yaml)
- [k8s/05-backend.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/k8s/05-backend.yaml)
- [k8s/06-frontend.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/k8s/06-frontend.yaml)
- [k8s/07-ingress.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/k8s/07-ingress.yaml)
- [prometheus/prometheus.yml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/prometheus/prometheus.yml)

---

## 4. New Files Created

- [.gitignore](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/.gitignore)
- [backend/.dockerignore](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/backend/.dockerignore)
- [frontend/.dockerignore](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/frontend/.dockerignore)
- [prometheus/namespace.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/prometheus/namespace.yaml)
- [prometheus/configmap.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/prometheus/configmap.yaml)
- [prometheus/deployment.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/prometheus/deployment.yaml)
- [prometheus/service.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/prometheus/service.yaml)
- [grafana/provisioning/datasources/datasource.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/grafana/provisioning/datasources/datasource.yaml)
- [grafana/provisioning/dashboards/dashboard.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/grafana/provisioning/dashboards/dashboard.yaml)
- [grafana/provisioning/alerting/alert-rules.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/grafana/provisioning/alerting/alert-rules.yaml)
- [grafana/dashboards/food-ordering-performance.json](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/grafana/dashboards/food-ordering-performance.json)
- [grafana/configmap.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/grafana/configmap.yaml)
- [grafana/deployment.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/grafana/deployment.yaml)
- [grafana/service.yaml](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/grafana/service.yaml)
- [scripts/build-images.ps1](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/scripts/build-images.ps1)
- [scripts/create-secrets.ps1](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/scripts/create-secrets.ps1)
- [scripts/deploy.ps1](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/scripts/deploy.ps1)
- [scripts/verify.ps1](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/scripts/verify.ps1)
- [documentation/implementation-report.md](file:///c:/Users/gamin/Downloads/SSED-ESE-Set-B/documentation/implementation-report.md)

---

## 5. Static Validations Passed

- **JSON validation** (`python` `json.load`): `grafana/dashboards/food-ordering-performance.json` and the embedded dashboard JSON inside `grafana/configmap.yaml` parsed cleanly (4 panels, title `Food Ordering Application Performance`).
- **YAML validation** (`python` `yaml.safe_load_all`): All 20 YAML files across `k8s/`, `prometheus/`, `grafana/`, and `docker-compose.yml`, plus all embedded YAML configs inside `grafana/configmap.yaml`, parsed with zero syntax errors.
- **PowerShell syntax validation** (`[System.Management.Automation.Language.Parser]::ParseFile`): All 4 scripts in `scripts/` (`build-images.ps1`, `create-secrets.ps1`, `deploy.ps1`, `verify.ps1`) parsed with zero syntax errors.

---

## 6. What Remains Untested (NOT TESTED)

Per examination instructions, no container builds, registry pushes, or cluster deployments were executed. The following remain **NOT TESTED** until you run them:
- `docker build` for `backend/Dockerfile` and `frontend/Dockerfile`
- `docker push` to Docker Hub
- `minikube start` and `kubectl apply` of `k8s/`, `prometheus/`, `grafana/`
- Runtime MySQL persistence, backend `/health`, `/api/menu`, `/api/orders`, `/api/slow`, and `/actuator/prometheus`
- Prometheus target scraping (`UP`) and PromQL query results
- Grafana dashboard rendering and alert rule state transition (`Pending` → `Firing`)

---

## 7. Items Requiring Your Attention

1. **Docker Hub Username:** Configured throughout the repository as `darkkenn` (`darkkenn/food-ordering-backend:1.0.0` and `darkkenn/food-ordering-frontend:1.0.0`).
2. **Local Credentials:** Copy `.env.example` to `.env` if you want custom MySQL passwords before running `create-secrets.ps1`.
3. **Panel 4 (`kube-state-metrics`):** Panel 4 uses `up{job="food-ordering-spring"}` so it works out of the box without extra Helm charts. If your examiner checks for `kube-state-metrics`, you can note that `kube_pod_status_ready` is documented in the panel description as the cluster-level alternative.

---

## 8. Exact Commands to Execute (In Order)

```powershell
# 1. Start Minikube (if not already running)
minikube start --driver=docker --cpus=2 --memory=3072

# 2. Build Docker images
.\scripts\build-images.ps1

# 3. Log in and push to Docker Hub
docker login
docker push darkkenn/food-ordering-backend:1.0.0
docker push darkkenn/food-ordering-frontend:1.0.0

# 4. (Optional) Customize local .env before creating Secret
Copy-Item .env.example .env

# 5. Deploy application, Prometheus, and Grafana to Kubernetes
.\scripts\deploy.ps1

# 6. Verify pods, services, PVC, and backend endpoints
.\scripts\verify.ps1

# 7. Access Frontend (in a dedicated terminal)
kubectl port-forward svc/frontend -n food-ordering 8081:80
# Open http://localhost:8081 and place a demo order

# 8. Access Prometheus (in a dedicated terminal)
kubectl port-forward svc/prometheus -n monitoring 9090:9090
# Open http://localhost:9090 -> Status -> Targets & Graph

# 9. Access Grafana (in a dedicated terminal)
kubectl port-forward svc/grafana -n monitoring 3000:3000
# Open http://localhost:3000 (admin / admin) -> Dashboards -> Food Ordering Application Performance

# 10. Trigger latency alert for 2+ minutes (with frontend port-forward active)
1..120 | ForEach-Object { curl.exe -s "http://localhost:8081/api/slow?delayMs=1500" > $null; Start-Sleep -Seconds 1 }
# Check Grafana -> Alerting -> Alert rules -> High Backend 95th Percentile Latency
```

---

## 9. Expected Outputs & Screenshot Checklist

Save screenshots to `documentation/screenshots/`:
1. `01-docker-images.png`: `docker images` showing `food-ordering-backend:1.0.0` and `food-ordering-frontend:1.0.0`.
2. `02-dockerhub-repos.png`: Docker Hub UI showing pushed `1.0.0` tags.
3. `03-k8s-pods-svc-pvc.png`: `kubectl get pods,svc,pvc -n food-ordering` showing `Running`/`Ready` pods and `mysql-pvc` `Bound`.
4. `04-app-ui-order.png`: Browser at `http://localhost:8081` showing menu items and `"Demo order received — FOOD-..."`.
5. `05-actuator-prometheus.png`: `/actuator/prometheus` output showing `http_server_requests_seconds_bucket`.
6. `06-prometheus-targets.png`: Prometheus **Targets** showing `food-ordering-spring` `UP`.
7. `07-promql-queries.png`: Prometheus Graph showing the 3 PromQL queries.
8. `08-grafana-dashboard.png`: Grafana **Food Ordering Application Performance** dashboard with 4 panels populated.
9. `09-grafana-alert-firing.png`: Grafana **Alert rules** showing `High Backend 95th Percentile Latency` in `Pending`/`Firing` state.
10. `10-github-pr.png`: GitHub Pull Request from your fork to the instructor's original repository.
