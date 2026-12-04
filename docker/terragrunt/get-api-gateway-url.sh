#!/bin/sh
set -e
. /usr/local/lib/titvo/common.sh

api_id=$(aws ssm get-parameter --name "${INFRA_BASE_PATH}/apigateway/task/api_gateway_id" --query Parameter.Value --output text)
endpoint=$(aws ssm get-parameter --name "${INFRA_BASE_PATH}/apigateway/task/api_gateway_api_full_endpoint" --query Parameter.Value --output text)
echo "Task API Gateway Endpoint (red Docker): $endpoint"
echo "Task API Gateway Endpoint (host): http://localhost:4566/_aws/execute-api/${api_id}/v1"
