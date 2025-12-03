AWS_REGION        ?= eu-west-1
AWS_ENDPOINT_URL  ?= http://localhost:4566
AWS_ACCESS_KEY_ID ?= test
AWS_SECRET_ACCESS_KEY ?= test

BUCKET_NAME       ?= automation-upload-bucket
TABLE_NAME        ?= jobs-table
TOPIC_NAME        ?= job-notifications-topic

ENV_VARS_FILE     ?= env.local.json

.PHONY: help build local-api create-resources deploy

help:
	@echo "Comandos:"
	@echo "  make build            - sam build"
	@echo "  make local-api        - sam local start-api (usando LocalStack)"
	@echo "  make create-resources - crea S3/Dynamo/SNS en LocalStack"
	@echo "  make deploy           - sam deploy (AWS real)"

build:
	sam build --use-container

local-api:
	AWS_ENDPOINT_URL=$(AWS_ENDPOINT_URL) \
	AWS_REGION=$(AWS_REGION) \
	AWS_ACCESS_KEY_ID=$(AWS_ACCESS_KEY_ID) \
	AWS_SECRET_ACCESS_KEY=$(AWS_SECRET_ACCESS_KEY) \
	sam local start-api --env-vars $(ENV_VARS_FILE)

create-resources:
	@echo ">> Creando bucket S3 en LocalStack: $(BUCKET_NAME)"
	AWS_ACCESS_KEY_ID=$(AWS_ACCESS_KEY_ID) AWS_SECRET_ACCESS_KEY=$(AWS_SECRET_ACCESS_KEY) AWS_DEFAULT_REGION=$(AWS_REGION) \
	aws --endpoint-url=$(AWS_ENDPOINT_URL) s3 mb s3://$(BUCKET_NAME) || true

	@echo ">> Creando tabla DynamoDB: $(TABLE_NAME)"
	AWS_ACCESS_KEY_ID=$(AWS_ACCESS_KEY_ID) AWS_SECRET_ACCESS_KEY=$(AWS_SECRET_ACCESS_KEY) AWS_DEFAULT_REGION=$(AWS_REGION) \
	aws --endpoint-url=$(AWS_ENDPOINT_URL) dynamodb create-table \
	  --table-name $(TABLE_NAME) \
	  --attribute-definitions AttributeName=job_id,AttributeType=S \
	  --key-schema AttributeName=job_id,KeyType=HASH \
	  --billing-mode=PAY_PER_REQUEST || true

	@echo ">> Creando topic SNS: $(TOPIC_NAME)"
	AWS_ACCESS_KEY_ID=$(AWS_ACCESS_KEY_ID) AWS_SECRET_ACCESS_KEY=$(AWS_SECRET_ACCESS_KEY) AWS_DEFAULT_REGION=$(AWS_REGION) \
	aws --endpoint-url=$(AWS_ENDPOINT_URL) sns create-topic --name $(TOPIC_NAME) || true

deploy:
	sam deploy --guided

resetlibrary:
	@echo "🔁 Limpiando librerías vendorizadas en src/..."
	# Elimina directorios (librerías) que no sean api, common, ni processor
	find src -maxdepth 1 -mindepth 1 -type d \
	  ! -name api \
	  ! -name common \
	  ! -name processor \
	  -exec rm -rf {} \;
	# Elimina todos los archivos .py, .dist-info, .egg-info, etc. en la raíz de src/
	# Esto incluye six.py y typing_extensions.py, y cualquier otra dependencia individual.
	find src -maxdepth 1 -type f \
	  ! -name "__init__.py" \
	  -exec rm -f {} \;

	@echo "🧩 Asegurando paquetes Python (__init__.py)..."
	touch src/__init__.py src/api/__init__.py src/common/__init__.py src/processor/__init__.py

	@echo "🧹 Eliminando entorno virtual .venv..."
	rm -rf .venv

	@echo "🧨 Eliminando artefactos de build de SAM (.aws-sam)..."
	rm -rf .aws-sam

	@echo "✅ resetlibrary completado. Vuelve a crear el venv, instala requirements y ejecuta 'sam build --use-container'."