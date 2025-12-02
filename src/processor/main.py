import os, time
from common.aws import get_resource, get_client

dynamodb = get_resource("dynamodb")
sns = get_client("sns")
jobs_table = dynamodb.Table(os.getenv("JOBS_TABLE_NAME"))

def lambda_handler(event, context):
    print("Received event:", event)

    for record in event.get("Records", []):
        bucket = record["s3"]["bucket"]["name"]
        key = record["s3"]["object"]["key"]

        job_id = key.split("/")[1]

        jobs_table.update_item(
            Key={"job_id": job_id},
            UpdateExpression="SET #s = :status",
            ExpressionAttributeNames={"#s": "status"},
            ExpressionAttributeValues={":status": "PROCESSING"},
        )

        time.sleep(2)

        jobs_table.update_item(
            Key={"job_id": job_id},
            UpdateExpression="SET #s = :status, processed_at = :ts",
            ExpressionAttributeNames={"#s": "status"},
            ExpressionAttributeValues={":status": "DONE", ":ts": int(time.time())},
        )

        arn = os.getenv("JOB_NOTIFICATIONS_TOPIC_ARN")
        if arn:
            sns.publish(
                TopicArn=arn,
                Message=f"Job {job_id} processed.",
                Subject=f"Job {job_id} completed"
            )

    return {"statusCode": 200, "body": "OK"}
