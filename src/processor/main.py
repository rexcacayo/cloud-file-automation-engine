import os
import time
from common.aws import get_resource, get_client

dynamodb = get_resource("dynamodb")
sns = get_client("sns")
jobs_table = dynamodb.Table(os.getenv("JOBS_TABLE_NAME"))


def lambda_handler(event, context):
    """
    Procesa eventos de S3:

    - Extrae el job_id de la key del objeto.
    - Marca el job como PROCESSING.
    - Simula el procesado.
    - Marca el job como DONE y añade processed_at.
    - Intenta publicar un mensaje en SNS (si hay topic), pero no rompe si falla.
    """
    print("Received event:", event)

    for record in event.get("Records", []):
        bucket = record["s3"]["bucket"]["name"]
        key = record["s3"]["object"]["key"]

        # jobs/<job_id>/<filename>
        job_id = key.split("/")[1]

        # 1) PROCESSING
        jobs_table.update_item(
            Key={"job_id": job_id},
            UpdateExpression="SET #s = :status",
            ExpressionAttributeNames={"#s": "status"},
            ExpressionAttributeValues={":status": "PROCESSING"},
        )

        # 2) Simulación de procesamiento
        time.sleep(2)

        # 3) DONE + processed_at
        jobs_table.update_item(
            Key={"job_id": job_id},
            UpdateExpression="SET #s = :status, processed_at = :ts",
            ExpressionAttributeNames={"#s": "status"},
            ExpressionAttributeValues={
                ":status": "DONE",
                ":ts": int(time.time()),
            },
        )

        # 4) Notificación SNS (best-effort)
        arn = os.getenv("JOB_NOTIFICATIONS_TOPIC_ARN")
        if arn:
            try:
                sns.publish(
                    TopicArn=arn,
                    Message=f"Job {job_id} processed in bucket={bucket}, key={key}",
                    Subject=f"Job {job_id} completed",
                )
            except Exception as e:
                print(f"WARNING: SNS publish failed for job {job_id}: {e}")
        else:
            print("JOB_NOTIFICATIONS_TOPIC_ARN not set, skipping SNS notification")

    return {"statusCode": 200, "body": "OK"}

