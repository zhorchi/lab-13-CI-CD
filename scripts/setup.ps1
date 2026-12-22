$ErrorActionPreference = 'Stop'
function check { if ($LASTEXITCODE -ne 0) { throw 'Command failed' } }
kind create cluster --name lab13; check
kubectl label node lab13-control-plane ingress-ready=true; check
docker build -t lab13:local .; check
kind load docker-image lab13:local --name lab13; check
kubectl create namespace argo-rollouts; check
kubectl apply -n argo-rollouts -f https://github.com/argoproj/argo-rollouts/releases/download/v1.7.2/install.yaml; check
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.11.3/deploy/static/provider/kind/deploy.yaml; check
kubectl rollout status deployment/argo-rollouts -n argo-rollouts --timeout=300s; check
kubectl rollout status deployment/ingress-nginx-controller -n ingress-nginx --timeout=300s; check
kubectl apply -f k8s/flags.yaml; check
kubectl rollout status deployment/postgres --timeout=300s; check
kubectl rollout status deployment/unleash --timeout=300s; check
kubectl wait --for=condition=complete job/ingress-nginx-admission-patch -n ingress-nginx --timeout=180s; check
kubectl apply -f k8s/services.yaml -f k8s/ingress.yaml -f k8s/prometheus.yaml -f k8s/analysis.yaml -f k8s/rollout.yaml; check
kubectl wait rollout/myapp --for=jsonpath='{.status.phase}'=Healthy --timeout=300s; check
