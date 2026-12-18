#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

"$SCRIPT_DIR/../render-base-vars.sh" --local "$SCRIPT_DIR"

kubectl apply -f namespaces.yaml

kubectl apply -f airflow/run-meta-init.yaml
kubectl apply -f airflow/postgres.yaml
kubectl apply -f airflow/run-meta-db.yaml
kubectl apply -f airflow/redis.yaml
kubectl apply -f airflow/task-rbac.yaml

kubectl get pods,pvc -n airflow -o wide

kubectl apply -f minio/secret.yaml
kubectl apply -f minio/storageclass.yaml
kubectl apply -f minio/pv.yaml
kubectl apply -f minio/headless-service.yaml
kubectl apply -f minio/service.yaml
kubectl apply -f minio/statefulset.yaml

kubectl get pods -n minio -o wide
kubectl get pvc -n minio
kubectl get pv

kubectl apply -f minio/init-job.yaml

kubectl logs -n minio job/minio-init -f

kubectl apply -f airflow/configmap.yaml
kubectl apply -f airflow/secrets.yaml

helm repo add apache-airflow https://airflow.apache.org

helm repo update

helm template airflow apache-airflow/airflow \
  --version 1.21.0 \
  --namespace airflow \
  -f airflow/values.yaml \
  > rendered.yaml

helm upgrade --install airflow \
  apache-airflow/airflow \
  --version 1.21.0 \
  --namespace airflow \
  -f airflow/values.yaml \
  --timeout 15m

kubectl apply -f airflow/task-rbac.yaml

kubectl get pods -n airflow -o wide

kubectl get deployments -n airflow

kubectl get statefulsets -A

kubectl get jobs -A

kubectl get events -n airflow --sort-by=.metadata.creationTimestamp

# kubectl port-forward -n airflow svc/airflow-api-server 8080:8080

# kubectl port-forward -n minio svc/minio 9001:9001