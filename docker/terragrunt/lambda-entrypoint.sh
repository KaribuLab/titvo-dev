#!/bin/sh
# Espera a que la infra base este lista y deja el servicio en modo desarrollo.
set -e
. /usr/local/lib/titvo/common.sh

wait_for_ministack
wait_for_parameter "$READY_PARAMETER"
# Parametros publicados por otros servicios de los que depende este (lista separada por espacios).
for path in $TITVO_WAIT_FOR_PARAMETERS; do
  wait_for_parameter "${INFRA_BASE_PATH}/${path}"
done

exec "$@"
