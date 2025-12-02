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
	sam build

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
