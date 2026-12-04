#!/bin/sh
# Muestra en tiempo real los logs de la lambda del servicio (TITVO_FUNCTION_NAME).
set -e
. /usr/local/lib/titvo/common.sh

if [ -z "$TITVO_FUNCTION_NAME" ]; then
  echo "TITVO_FUNCTION_NAME is not set"
  exit 1
fi

trap 'echo ""; echo "Deteniendo monitoreo de logs..."; exit 0' INT TERM

log_group="/aws/lambda/${TITVO_FUNCTION_NAME}"
echo "CloudWatch log group: $log_group"

last_event_time="$(date +%s)000"
while true; do
  events=$(aws logs filter-log-events --log-group-name "$log_group" --start-time "$last_event_time" --output json 2>/dev/null || echo '{"events":[]}')
  new_events=$(echo "$events" | jq -r '.events[] | "\(.timestamp) \(.message)"')
  if [ -n "$new_events" ]; then
    echo "$new_events"
    last_event_time=$(echo "$events" | jq -r '.events[-1].timestamp + 1' 2>/dev/null || echo "$last_event_time")
  fi
  sleep 0.5
done
