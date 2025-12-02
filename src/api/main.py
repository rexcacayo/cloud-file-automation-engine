from fastapi import FastAPI
from mangum import Mangum
import os, uuid, datetime
from common.aws import get_resource, get_client

app = FastAPI()
handler = Mangum(app)

dynamodb = get_resource("dynamodb")
jobs_table = dynamodb.Table(os.getenv("JOBS_TABLE_NAME"))
s3 = get_client("s3")

@app.get("/")
def root():
    return {"message": "OK"}

@app.post("/jobs")
def create_job(payload: dict):
    """
    Procesa eventos de S3:

    - Extrae el job_id de la key del objeto.
    - Marca el job como PROCESSING.
    - Simula el procesado.
    - Marca el job como DONE y añade processed_at.
    - Publica un mensaje en SNS (si hay topic configurado).
    """
    job_id = str(uuid.uuid4())
    filename = payload.get("filename", "file.dat")
    description = payload.get("description", "")

    key = f"jobs/{job_id}/{filename}"
    bucket = os.getenv("UPLOAD_BUCKET_NAME")

    presigned = s3.generate_presigned_url(
        ClientMethod="put_object",
        Params={"Bucket": bucket, "Key": key},
        ExpiresIn=3600,
    )

    item = {
        "job_id": job_id,
        "status": "PENDING",
        "description": description,
        "s3_key": key,
        "created_at": str(datetime.datetime.utcnow())
    }
    jobs_table.put_item(Item=item)

    return {
        "job_id": job_id,
        "upload": {
            "bucket": bucket,
            "key": key,
            "presigned_url": presigned
        }
    }

@app.get("/jobs/{job_id}")
def get_job(job_id: str):
    """
    Devuelve el estado y metadatos de un job dado su job_id.
    """
    res = jobs_table.get_item(Key={"job_id": job_id})
    return res.get("Item", {})
