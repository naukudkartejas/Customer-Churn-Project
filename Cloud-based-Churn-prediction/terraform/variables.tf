variable "aws_region" {
  description = "The AWS region to deploy the resources in."
  type        = string
  default     = "ap-south-1"
}

variable "s3_bucket_name" {
  description = "A unique name for the S3 bucket to store model artifacts."
  type        = string
  default     = "churn-model-bucket"
}