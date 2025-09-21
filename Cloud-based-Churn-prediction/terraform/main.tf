# Configure the AWS Provider
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.2"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# --- S3 Bucket for Model and Code Storage ---
resource "aws_s3_bucket" "model_bucket" {
  bucket = var.s3_bucket_name
}

resource "aws_s3_object" "model_artifact" {
  bucket = aws_s3_bucket.model_bucket.id
  key    = "churn_model.tar.gz"
  source = "../churn_model.tar.gz"
  etag   = filemd5("../churn_model.tar.gz")
}

# --- IAM Role and Policy for SageMaker ---
resource "aws_iam_role" "sagemaker_role" {
  name = "SageMakerExecutionRole-${var.s3_bucket_name}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "sagemaker.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_policy" "sagemaker_policy" {
  name = "SageMakerPolicy-${var.s3_bucket_name}"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket"
        ]
        Effect = "Allow"
        Resource = [
          aws_s3_bucket.model_bucket.arn,
          "${aws_s3_bucket.model_bucket.arn}/*"
        ]
      },
      {
        Action = "sagemaker:*"
        Effect = "Allow"
        Resource = "*"
      },
      {
        Action = "ecr:GetAuthorizationToken"
        Effect = "Allow"
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "sagemaker_policy_attachment" {
  role       = aws_iam_role.sagemaker_role.name
  policy_arn = aws_iam_policy.sagemaker_policy.arn
}

# --- SageMaker Model and Endpoint ---
resource "aws_sagemaker_model" "churn_model" {
  name = "churn-model-${random_uuid.id.result}"
  execution_role_arn = aws_iam_role.sagemaker_role.arn
  primary_container {
    image = "763104351884.dkr.ecr.us-east-1.amazonaws.com/sagemaker-scikit-learn:1.2-1-cpu-py3"
    model_data_url = "s3://${aws_s3_bucket.model_bucket.id}/${aws_s3_object.model_artifact.key}"
  }
}

resource "aws_sagemaker_endpoint_configuration" "endpoint_config" {
  name = "churn-endpoint-config-${random_uuid.id.result}"
  production_variants {
    variant_name = "default"
    model_name   = aws_sagemaker_model.churn_model.name
    initial_instance_count = 1
    instance_type          = "ml.t2.medium"
  }
}

resource "aws_sagemaker_endpoint" "endpoint" {
  name                 = "churn-prediction-endpoint-${random_uuid.id.result}"
  endpoint_config_name = aws_sagemaker_endpoint_configuration.endpoint_config.name
}

# --- Lambda Function and Permissions ---
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "../lambda_code"
  output_path = "lambda_function_payload.zip"
}

resource "aws_iam_role" "lambda_role" {
  name = "LambdaExecutionRole-${var.s3_bucket_name}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "lambda.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_policy" "lambda_policy" {
  name = "LambdaPolicy-${var.s3_bucket_name}"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "sagemaker:InvokeEndpoint"
        ]
        Resource = aws_sagemaker_endpoint.endpoint.arn
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_policy_attachment" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_policy.arn
}

resource "aws_lambda_function" "predictor_lambda" {
  function_name    = "ChurnPredictorLambda-${random_uuid.id.result}"
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  role             = aws_iam_role.lambda_role.arn
  handler          = "lambda_function.lambda_handler"
  runtime          = "python3.9"
  environment {
    variables = {
      SAGEMAKER_ENDPOINT_NAME = aws_sagemaker_endpoint.endpoint.name
    }
  }
}

# --- API Gateway ---
resource "aws_apigatewayv2_api" "api_gateway" {
  name          = "ChurnPredictorAPI-${random_uuid.id.result}"
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_integration" "lambda_integration" {
  api_id             = aws_apigatewayv2_api.api_gateway.id
  integration_uri    = aws_lambda_function.predictor_lambda.invoke_arn
  integration_type   = "AWS_PROXY"
  integration_method = "POST"
}

resource "aws_apigatewayv2_route" "api_route" {
  api_id    = aws_apigatewayv2_api.api_gateway.id
  route_key = "POST /predict"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

resource "aws_apigatewayv2_stage" "api_stage" {
  api_id      = aws_apigatewayv2_api.api_gateway.id
  name        = "prod"
  auto_deploy = true
}

resource "aws_lambda_permission" "api_gateway_permission" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.predictor_lambda.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.api_gateway.execution_arn}/*"
}

# --- A random UUID to ensure unique resource names ---
resource "random_uuid" "id" {}