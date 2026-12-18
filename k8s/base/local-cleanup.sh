#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

helm uninstall airflow \
  --namespace airflow \
  --ignore-not-found \
  --wait

kubectl delete \
  --filename "$SCRIPT_DIR/namespaces.yaml" \
  --ignore-not-found \
  --wait=true

kubectl delete \
  --filename "$SCRIPT_DIR/minio/pv.yaml" \
  --ignore-not-found \
  --wait=true

kubectl delete \
  --filename "$SCRIPT_DIR/minio/storageclass.yaml" \
  --ignore-not-found \
  --wait=true
