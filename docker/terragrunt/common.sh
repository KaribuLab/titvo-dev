#!/bin/sh
# Utilidades compartidas por los entrypoints del entorno MiniStack.

export AWS_ENDPOINT_URL="${AWS_ENDPOINT_URL:-http://ministack:4566}"
export AWS_STAGE="${AWS_STAGE:-local}"
export TITVO_ENVIRONMENT="${TITVO_ENVIRONMENT:-$AWS_STAGE}"
INFRA_BASE_PATH="/tvo/security-scan/${AWS_STAGE}/infra"
# Parametro que marca que la infra base y el seed terminaron.
READY_PARAMETER="${INFRA_BASE_PATH}/ready"

wait_for_ministack() {
  echo "Esperando a MiniStack en ${AWS_ENDPOINT_URL}..."
  until curl -fs "${AWS_ENDPOINT_URL}/_ministack/health" > /dev/null; do
    sleep 2
  done
}

parameter_exists() {
  aws ssm get-parameter --name "$1" > /dev/null 2>&1
}

wait_for_parameter() {
  echo "Esperando parametro $1..."
  until parameter_exists "$1"; do
    sleep 3
  done
}
