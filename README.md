# 🎯 Cloud File Automation Engine (CFAE)

## Serverless File Ingestion & Processing Platform

**CFAE** es una plataforma serverless diseñada para **automatizar la
ingestión y procesado de ficheros** (CSV, Excel, XML, JSON) mediante una
arquitectura **event-driven**, escalable y con coste prácticamente cero
en AWS.

La solución funciona tanto en **AWS real** como en **LocalStack**,
permitiendo un desarrollo local 100% reproducible.

------------------------------------------------------------------------

# 🚀 Características principales

-   **API REST Serverless** (FastAPI + AWS Lambda)
-   **Generación de Pre-signed URLs** para subida directa a S3
-   **Procesado automático** con Lambda al subir el fichero
-   **Gestión completa del ciclo de vida del job**\
    (`PENDING → PROCESSING → DONE`)
-   **Notificaciones opcionales** mediante SNS
-   **Infraestructura como Código** con AWS SAM
-   **Despliegue automático** con `sam deploy`
-   **Código portable** entre AWS y LocalStack gracias a `common/aws.py`

------------------------------------------------------------------------

# 🧩 Casos de uso

-   Automatización de ingestión de datos
-   Procesos ETL sin servidores
-   Integración con sistemas externos
-   Limpieza y validación de ficheros
-   Pipelines de machine learning
-   Sustituir cron jobs obsoletos
-   Plataformas SaaS multi-tenant basadas en ficheros

------------------------------------------------------------------------

# 🏗️ Arquitectura

``` mermaid
flowchart TD
    A[Client / Integración] -->|POST /jobs| B(API Gateway)
    B --> C(ApiFunction - FastAPI Lambda)
    C -->|PutItem| D[(DynamoDB - Jobs Table)]
    C -->|Presigned URL| A

    A -->|PUT File| E[(S3 Upload Bucket)]

    E -->|Evento: ObjectCreated| F(ProcessorFunction Lambda)
    F -->|UpdateItem| D
    F -->|SNS Publish| G[(SNS Topic)]
```

------------------------------------------------------------------------

# 📦 Componentes

## 1. **ApiFunction**

Lambda con FastAPI, expuesta vía API Gateway.

### Endpoints

  Método   Ruta               Descripción
  -------- ------------------ --------------------------------------
  POST     `/jobs`            Crea un job y devuelve presigned URL
  GET      `/jobs/{job_id}`   Obtiene estado del job
  GET      `/`                Healthcheck

------------------------------------------------------------------------

## 2. **S3 Upload Bucket**

Almacena los ficheros subidos mediante presigned URL.

------------------------------------------------------------------------

## 3. **ProcessorFunction**

Lambda activada automáticamente por eventos `s3:ObjectCreated`.

Responsabilidades: - Leer el evento - Identificar el `job_id` -
Actualizar estado del job - Ejecutar el procesado del fichero - Marcar
`DONE` - Enviar notificación SNS (opcional)

------------------------------------------------------------------------

## 4. **DynamoDB Jobs Table**

Modelo:

``` json
{
  "job_id": "uuid",
  "status": "PENDING",
  "description": "...",
  "s3_key": "jobs/<job_id>/<file>",
  "created_at": "ISO-8601",
  "processed_at": 1678999999
}
```

------------------------------------------------------------------------

# 🐳 Entorno local con SAM + LocalStack

## 1. Requisitos

-   Python 3.11
-   Docker
-   AWS CLI
-   LocalStack
-   AWS SAM CLI

------------------------------------------------------------------------

## 2. Crear entorno virtual

``` bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r src/requirements.txt
pip install -r src/requirements.txt -t src/
```

------------------------------------------------------------------------

## 3. Crear recursos en LocalStack

``` bash
export AWS_ENDPOINT_URL=http://localhost:4566
export AWS_DEFAULT_REGION=us-east-1
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test

aws --endpoint-url=$AWS_ENDPOINT_URL s3 mb s3://automation-upload-bucket || true

aws --endpoint-url=$AWS_ENDPOINT_URL dynamodb create-table \
  --table-name jobs-table \
  --attribute-definitions AttributeName=job_id,AttributeType=S \
  --key-schema AttributeName=job_id,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST || true

aws --endpoint-url=$AWS_ENDPOINT_URL sns create-topic --name job-notifications-topic || true
```

------------------------------------------------------------------------

## 4. Variables del entorno (`env.local.json`)

``` json
{
  "ApiFunction": {
    "JOBS_TABLE_NAME": "jobs-table",
    "UPLOAD_BUCKET_NAME": "automation-upload-bucket"
  },
  "ProcessorFunction": {
    "JOBS_TABLE_NAME": "jobs-table",
    "JOB_NOTIFICATIONS_TOPIC_ARN": "arn:aws:sns:us-east-1:000000000000:job-notifications-topic"
  }
}
```

------------------------------------------------------------------------

## 5. Ejecutar API en local

``` bash
sam build
sam local start-api --env-vars env.local.json
```

------------------------------------------------------------------------

# 🔄 Flujo completo de uso

## 1. Crear un Job

``` bash
curl -X POST http://127.0.0.1:3000/jobs \
  -H "Content-Type: application/json" \
  -d '{"filename": "demo.csv", "description": "Test local"}'
```

------------------------------------------------------------------------

## 2. Subir el fichero

``` bash
curl -X PUT "<presigned_url>" \
  -H "Content-Type: text/csv" \
  --data-binary @demo.csv
```

------------------------------------------------------------------------

## 3. Procesado manual en local

Recordar que debes saber el id del job para usarlo dentro del evento a emular. 
Comando sujerido 
``` bash
aws s3 ls s3://automation-upload-bucket 

sam local invoke ProcessorFunction \
  --event events/s3-put.json \
  --env-vars env.local.json
```

------------------------------------------------------------------------

## 4. Consultar estado del job

``` bash
curl http://127.0.0.1:3000/jobs/<job_id>
```

------------------------------------------------------------------------

# 🚀 Despliegue en AWS

``` bash
sam deploy --guided
```

------------------------------------------------------------------------

# 🧠 Extensiones futuras

-   Validación estructural de ficheros (schema, reglas de negocio)
-   Limpieza y transformación de datos
-   Integración con Glue / Athena / Redshift
-   Flujos orquestados con Step Functions
-   Publicación en EventBridge
-   Procesado paralelo (Map-Reduce serverless)
-   Control de acceso con Cognito
-   Notificaciones multicanal (Slack, Teams, Email)
-   Panel web en React/Vue para monitorizar jobs

------------------------------------------------------------------------

# 🧑‍💼 Value Proposition (para clientes)

> Esta plataforma permite eliminar procesos manuales de ingestión de
> datos, reemplazándolos por una arquitectura automatizada, auditable y
> serverless que escala de forma automática y reduce costes operativos
> hasta un 90%.

------------------------------------------------------------------------

# 📎 Contacto

Si deseas ampliar esta POC para un caso real o adaptarla a infra de
producción, estaré encantado de colaborar.
