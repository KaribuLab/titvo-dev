# Estructura de ambiente de desarrollo

Las tools de MCP se encuentran en el directorio `src/mcp`. Las tools son las siguientes:

- [x] Git Commit Files `src/mcp/git-commit-files`: Obtiene los archivos del commit de un repositorio de Git y los sube a S3.
- [x] Issue Report `src/mcp/issue-report`: Genera un reporte HTML de issues de un repositorio de Git y lo carga en S3.
- [x] Bitbucket Code Insights `src/mcp/bitbucket-code-insights`: Genera un reporte de código de un repositorio de Bitbucket.
- [x] Github Issue `src/mcp/github-issue`: Genera un reporte de issues de un repositorio de Github.
- [x] MCP Gateway `src/mcp/gateway`: Gateway MCP para invocar las tools y exponerlos a través del protocolo MCP.

## Docker Compose

El archivo `docker-compose.yaml` define los servicios del ambiente de desarrollo, que
corre sobre MiniStack (emulador de AWS).

## Infraestructura local (Terragrunt)

El ambiente local usa la misma infraestructura como código que AWS; no hay una definición paralela.

- `src/infra` (submódulo `titvo-security-scan-infra-aws`): infraestructura base. Tiene dos roots de
  Terragrunt: `root.hcl` (AWS) y `ministack.hcl` (MiniStack). Las unidades eligen el root con la
  variable `TG_ROOT_FILE` y el nombre del entorno con `TITVO_ENVIRONMENT`.
- Cada lambda (`src/api/task/trigger`, `src/api/task/status`, `src/mcp/*`) tiene el mismo par `root.hcl` / `ministack.hcl`
  y se despliega con `AWS_STAGE=local TG_ROOT_FILE=ministack.hcl terragrunt run --all apply`.
- `docker/terragrunt`: imagen común con Terraform, Terragrunt y AWS CLI. El servicio `infra` aplica
  `src/infra` y ejecuta el seed; los servicios de cada lambda esperan el parámetro SSM
  `/tvo/security-scan/local/infra/ready` y luego compilan y despliegan con `turbowatch`.
- `ministack/seed/setup.ts`: carga configuración, secretos y la API key de desarrollo. También
  publica los parámetros SSM que en AWS se crean a mano o desde el stack Batch del agente.

El stage local se llama `local` (identificador histórico usado por el código de las lambdas y
del agente); los recursos quedan como `tvo-security-scan-<recurso>-local`. El state de
Terraform vive en S3 dentro de MiniStack, por lo que se pierde junto con la infra al reiniciarlo.

### Llaves SSH de Git Commit Files

`git-commit-files` usa los parámetros cifrados `github_ssh_private_key` y
`bitbucket_ssh_private_key`. Para cargarlos en MiniStack sin guardar el material privado en el
repositorio, agrega las llaves codificadas en base64 al `.env` de la raíz (ignorado por git):

```bash
echo "GITHUB_SSH_PRIVATE_KEY_BASE64=$(base64 -w 0 ~/.ssh/titvo_github)" >> .env
echo "BITBUCKET_SSH_PRIVATE_KEY_BASE64=$(base64 -w 0 ~/.ssh/titvo_bitbucket)" >> .env
docker compose -f docker-compose.yaml up -d infra
```

Docker Compose lee ese `.env` y pasa los valores al servicio `infra` por `environment`. El seed corre
en cada arranque de `infra`, así que basta recrear ese servicio para cargar llaves nuevas.

Las variables son opcionales para el bootstrap general, pero la correspondiente al proveedor es
obligatoria para ejecutar un scan. Las llaves deben estar sin passphrase y sus públicas deben estar
registradas como deploy keys de solo lectura en GitHub o Bitbucket.

### Timeout de espera RAG en el ambiente local

`ministack/seed/setup.ts` llama al seed condicional de `configuration-seed.ts`
para insertar `rag_indexing_timeout_seconds` con string `"600"` en
`tvo-security-scan-parameter-local`, solo si la clave no existe. Repetir el
bootstrap conserva valores personalizados; si la clave falta o está vacía, el
agente usa el default compatible de 600 segundos. No requiere agregar una
variable de entorno de timeout.

Para ajustar deliberadamente el dato a 30 minutos desde el host, usando
credenciales locales y región configuradas:

```bash
aws --endpoint-url http://localhost:4566 dynamodb update-item \
  --table-name tvo-security-scan-parameter-local \
  --key '{"parameter_id":{"S":"rag_indexing_timeout_seconds"}}' \
  --update-expression 'SET #v = :v' \
  --expression-attribute-names '{"#v":"value"}' \
  --expression-attribute-values '{":v":{"S":"1800"}}'
```

Los próximos scans Git leerán el nuevo plazo; los ya iniciados conservan su
snapshot. Los ambientes existentes sin la clave siguen funcionando con 600
segundos; ver [guía operativa](rag-indexer.md#despliegue-y-ajuste).

Pruebas reproducibles (crean y eliminan sus propias tablas temporales):

```bash
docker compose -f docker-compose.yaml up -d ministack
# Desde src/agent:
TITVO_TEST_DYNAMODB_ENDPOINT=http://localhost:4566 uv run pytest tests/integration/test_rag_timeout_ministack.py -q --log-cli-level=INFO
# Desde ministack/seed (dependencias instaladas con npm ci):
TITVO_TEST_DYNAMODB_ENDPOINT=http://localhost:4566 npm test
```

La variable `TITVO_TEST_DYNAMODB_ENDPOINT` selecciona únicamente el emulador para
los tests, no configura el timeout del agente. Sin ella se omiten los smokes y se
ejecutan las pruebas unitarias habituales.

## Agentes

## Agente AWS Lambda Node.js

Las funciones lambda están programadas en Node.js versión 22.x y están construidas con Rspack. Cada función tiene un directorio `aws` con su infraestructura en Terragrunt, que se usa tanto en AWS (`root.hcl`) como en el ambiente local (`ministack.hcl`).
En cada función lambda se usa NestJS con TypeScript.

Debes seguir las siguientes reglas en el código de la función lambda:

- [ ] Usar el patrón de diseño de arquitectura hexagonal.
- [ ] Usar el patrón de diseño de responsabilidad única.
- [ ] Usar el patrón de diseño de inversión de dependencias.
- [ ] Usar el patrón de diseño de responsabilidad única.
