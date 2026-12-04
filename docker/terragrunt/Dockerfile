# Imagen comun para desplegar la infra y las lambdas en MiniStack con Terragrunt.
FROM node:24-alpine3.21

ARG TERRAFORM_VERSION=1.17.2
ARG TERRAGRUNT_VERSION=1.2.3
ARG TARGETARCH=amd64

RUN apk add --no-cache aws-cli bash curl docker-cli git jq tzdata unzip zip && \
    curl -fsSL -o /tmp/terraform.zip "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_${TARGETARCH}.zip" && \
    unzip -q /tmp/terraform.zip terraform -d /usr/local/bin && rm /tmp/terraform.zip && \
    curl -fsSL -o /usr/local/bin/terragrunt "https://github.com/gruntwork-io/terragrunt/releases/download/v${TERRAGRUNT_VERSION}/terragrunt_linux_${TARGETARCH}" && \
    chmod +x /usr/local/bin/terragrunt && \
    mkdir -p /tg/cache /tg/providers /home/node/app && chown -R node:node /tg /home/node

COPY --chmod=755 common.sh infra-entrypoint.sh lambda-entrypoint.sh /usr/local/lib/titvo/
COPY --chmod=755 get-api-key.sh /usr/local/bin/get-api-key
COPY --chmod=755 get-api-gateway-url.sh /usr/local/bin/api-gateway-url
COPY --chmod=755 tail-cloudwatch-logs.sh /usr/local/bin/logs-lambda

# Cache de Terragrunt y de providers fuera del codigo montado, para no ensuciar los repos.
ENV TG_DOWNLOAD_DIR=/tg/cache \
    TG_PROVIDER_CACHE=1 \
    TG_PROVIDER_CACHE_DIR=/tg/providers \
    TG_NON_INTERACTIVE=true \
    TG_ROOT_FILE=ministack.hcl \
    CHECKPOINT_DISABLE=1

USER node
WORKDIR /home/node/app
