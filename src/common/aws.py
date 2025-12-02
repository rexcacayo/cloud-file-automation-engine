import boto3
import os

def get_endpoint():
    if os.getenv("AWS_SAM_LOCAL"):
        return "http://host.docker.internal:4566"
    return None

def get_resource(name):
    return boto3.resource(
        name,
        region_name=os.getenv("AWS_REGION", "us-east-1"),
        endpoint_url=get_endpoint()
    )

def get_client(name):
    return boto3.client(
        name,
        region_name=os.getenv("AWS_REGION", "us-east-1"),
        endpoint_url=get_endpoint()
    )
