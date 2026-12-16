# Titvo Dev

## Ambiente local (MiniStack + Terragrunt)

El ambiente local corre sobre [MiniStack](https://github.com/ministackorg/ministack) y se levanta con:

```bash
docker compose -f docker-compose.yaml up -d
```

El servicio `infra` aplica con Terragrunt la misma infraestructura que se usa en AWS (submódulo
`src/infra`, root `ministack.hcl`) y luego ejecuta el seed de `ministack/seed/setup.ts` con la
configuración inicial. Cada lambda se despliega desde su propio contenedor con su Terragrunt
(`aws/` + `ministack.hcl`). El primer arranque demora varios minutos.

La configuración local vive en un `.env` en la raíz (ignorado por git); parte de la plantilla:

```bash
cp .env.example .env
```

Docker Compose lo lee y pasa cada valor al contenedor por `environment`. Ahí van tokens, llaves SSH
de despliegue en base64, proveedor de IA y, si hace falta, `MCP_GATEWAY_PORT` / `STACKPORT_PORT`
(puertos 3000 u 8080 ocupados) y `DOCKER_GID` (`stat -c %g /var/run/docker.sock`, por defecto 962).

Los submódulos se inicializan **sin** `--recursive`:

```bash
git submodule update --init
```

Las lambdas de `src/api/task/*` traen submódulos anidados (`auth/shared`, `lib/aws/shared`,
`trigger/*`) que deben quedar vacíos: si se inicializan, el bundle mezcla varias copias de
`@titvo/shared` y la inyección de dependencias de NestJS falla al arrancar la lambda.

Los comandos de este documento asumen `alias dc='docker compose -f docker-compose.yaml'`.

### Get API Key

```bash
dc exec infra get-api-key
```

## Lambda Functions

### Logs CloudWatch

Para ver los logs de las funciones lambda, se puede usar el siguiente comando:

```bash
dc exec git-commit-files logs-lambda
```

Este comando muestra en tiempo real el grupo de logs de CloudWatch de la lambda del servicio (variable `TITVO_FUNCTION_NAME`).

### API Gateway URL

Para obtener la URL del API Gateway de las funciones lambda que se exponen a través de API Gateway, se puede usar el siguiente comando:

```bash
dc exec trigger api-gateway-url
```

Las lambdas que se exponen a través de API Gateway son:

- trigger
- auth (pendiente de implementar)
- setup (pendiente de implementar)
- status (`POST /scan-status`, submódulo `src/api/task/status`)

## API Gateway

### Task

Con el comando anterior se puede obtener la URL base de la API Gateway para el servicio de Task.

En el directorio `src/api/task/trigger` se el archivo `task.http` con las peticiones para el servicio de Task.

Antes de ejecutar las peticiones, se debe setear en el archivo `.env` (que debe estar ubicado en el directorio `src/api/task/trigger`) las variables `API_URL` y `API_KEY` con la URL base de la API Gateway y la API Key del servicio de Task.

```bash
API_URL=http://localhost:4566/_aws/execute-api/3i8adfasc1/v1
API_KEY=tvok-7dbdoc6jP8Br45rDlgUZ64JcubKaw5LHp82P3L7lsoh
REPOSITORY_URL=https://github.com/pascencio/todo-app-next.git
```

Otras variables que podrías utilizar dependiendo del tipo de tarea que quieras ejecutar:

**Github:**
- GITHUB_REPO_NAME
- GITHUB_COMMIT_SHA
- GITHUB_ASSIGNEE

**Bitbucket:**
- BITBUCKET_COMMIT
- BITBUCKET_WORKSPACE
- BITBUCKET_REPO_SLUG
- BITBUCKET_PROJECT_KEY

**CLI:**
- BATCH_ID

## MCP Git Commit Files

### Input

```json
{
  "status": "success",
  "commitId": "abc123",
  "repository": "https://github.com/my-repo.git",
  "branch": "main",
  "commitMessage": "My commit message",
  "commitAuthor": "My commit author",
  "commitDate": "2021-01-01"
}
```

### Trigger

```bash
dc exec infra aws events put-events --region us-east-1 \
  --entries '[
    {
      "Source": "mcp.tool.git.commit-files",
      "DetailType": "input",
      "Detail": "{\"status\":\"success\",\"commitId\":\"abc123\",\"repository\":\"https://github.com/my-repo.git\",\"branch\":\"main\",\"commitMessage\":\"My commit message\",\"commitAuthor\":\"My commit author\",\"commitDate\":\"2021-01-01\"}",
      "EventBusName": "tvo-security-scan-ia-eventbus-local"
    }
  ]'
```

## MCP Issue Report

### Input

```json
{
  "job_id": "1234567890",
  "data": {
    "status": "SUCCESS",
    "annotations": [
      {
        "title": "My issue title",
        "description": "My issue description",
        "severity": "low",
        "path": "src/index.js",
        "line": 1,
        "summary": "My issue summary",
        "code": "console.log( Hello, world! );",
        "recommendation": "Add a new function to the code"
      }
    ]
  }
}
```

### Trigger

```bash
dc exec infra aws events put-events --region us-east-1 --entries '
[
  {
    "Source": "mcp.tool.issue.report",
    "DetailType": "input",
    "Detail": "{\"job_id\":\"1234567890\",\"data\":{\"status\":\"SUCCESS\",\"annotations\":[{\"title\":\"My issue title\",\"description\":\"My issue description\",\"severity\":\"low\",\"path\":\"src/index.js\",\"line\":1,\"summary\":\"My issue summary\",\"code\":\"console.log( \\\"Hello, world!\\\" );\",\"recommendation\":\"Add a new function to the code\"}]}}",
    "EventBusName": "tvo-security-scan-ia-eventbus-local"
  }
]'
```

## MCP Bitbucket Code Insights

### Input

```json
{
  "job_id": "1234567890",
  "data": {
    "report_u_r_l": "https://example.com/reports/1234567890.html",
    "workspace_id": "karibu-cl",
    "commit_hash": "1535092799115cc465e091fb2f06473e41ed88c5",
    "repo_slug": "krb-web-ui-vulnerable",
    "status": "SUCCESS",
    "annotations": [
      {
        "title": "My issue title",
        "description": "My issue description",
        "severity": "low",
        "path": "src/index.js",
        "line": 1,
        "summary": "My issue summary",
        "recommendation": "Add a new function to the code"
      }
    ]
  }
}
```

### Trigger

```bash
dc exec infra aws events put-events --region us-east-1 --entries '
[
  {
    "Source": "mcp.tool.bitbucket.code-insights",
    "DetailType": "input",
    "Detail": "{\"job_id\":\"1234567890\",\"data\":{\"report_url\":\"https://example.com/reports/1234567890.html\",\"workspace_id\":\"karibu-cl\",\"commit_hash\":\"1535092799115cc465e091fb2f06473e41ed88c5\",\"repo_slug\":\"krb-web-ui-vulnerable\",\"status\":\"SUCCESS\",\"annotations\":[{\"title\":\"My issue title\",\"description\":\"My issue description\",\"severity\":\"low\",\"path\":\"src/index.js\",\"line\":1,\"summary\":\"My issue summary\",\"recommendation\":\"Add a new function to the code\"}]}}",
    "EventBusName": "tvo-security-scan-ia-eventbus-local"
  }
]'
```

## MCP Github Issue

### Input

```json
{
  "job_id": "1234567890",
  "data": {
    "repo_owner": "pascencio",
    "repo_name": "devsecops",
    "asignee": "pascencio",
    "commit_hash": "7f5ccb64e095f20ea15d33f20b98375a2d9c78b0",
    "status": "SUCCESS",
    "annotations": [
      {
        "title": "My issue title",
        "description": "My issue description",
        "severity": "low",
        "path": "src/index.js",
        "code": "console.log( \"Hello, world!\" );",
        "line": 1,
        "summary": "My issue summary",
        "recommendation": "Add a new function to the code"
      }
    ]
  }
}
```

### Trigger

```bash
dc exec infra aws events put-events --region us-east-1 --entries '
[
  {
    "Source": "mcp.tool.github.issue",
    "DetailType": "input",
    "Detail": "{\"job_id\":\"1234567890\",\"data\":{\"repo_owner\":\"pascencio\",\"repo_name\":\"devsecops\",\"asignee\":\"pascencio\",\"commit_hash\":\"7f5ccb64e095f20ea15d33f20b98375a2d9c78b0\",\"status\":\"SUCCESS\",\"annotations\":[{\"title\":\"My issue title\",\"description\":\"My issue description\",\"severity\":\"low\",\"path\":\"src/index.js\",\"code\":\"console.log( \\\"Hello, world!\\\" );\",\"line\":1,\"summary\":\"My issue summary\",\"recommendation\":\"Add a new function to the code\"}]}}",
    "EventBusName": "tvo-security-scan-ia-eventbus-local"
  }
]'
```

## Fullscan local con MiniStack

La CLI y el laboratorio aislado permiten enviar una copia local del proyecto al
Agent real en Docker. El modo inicial usa IA simulada, sin evaluación de
seguridad ni llamadas al proveedor. Ver [CLI y comandos](tools/cli/README.md).
