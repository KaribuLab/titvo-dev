#!/bin/sh
# Carga la infra base en MiniStack (Terragrunt) y siembra la configuracion local.
set -e
. /usr/local/lib/titvo/common.sh

wait_for_ministack

if parameter_exists "$READY_PARAMETER"; then
  echo "Infra ya cargada en MiniStack"
else
  if ! parameter_exists "${INFRA_BASE_PATH}/vpc/vpc_id"; then
    bash /infra/scripts/ministack_parameters.sh
  fi

  echo "Aplicando infra con Terragrunt..."
  cd /infra/prod/us-east-1
  terragrunt run --all --backend-bootstrap apply -- -auto-approve
fi

# El seed es idempotente y se repite en cada arranque: asi toma cambios del .env (tokens, llaves SSH).
echo "Sembrando configuracion local..."
cd /seed
npm install --no-audit --no-fund
npm run seed

aws ssm put-parameter --name "$READY_PARAMETER" --type String --value "true" --overwrite > /dev/null
echo "Infra lista"

exec "$@"
