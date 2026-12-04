#!/bin/sh
set -e
. /usr/local/lib/titvo/common.sh

table=$(aws ssm get-parameter --name "${INFRA_BASE_PATH}/dynamo/apikey-table-name" --query Parameter.Value --output text)
api_key=$(aws dynamodb query --table-name "$table" --index-name user_id_gsi --key-condition-expression "user_id = :userId" --expression-attribute-values '{":userId": {"S": "tvo-user-local"}}' --query 'Items[0].api_key_raw.S' --output text)
echo "API Key: $api_key"
