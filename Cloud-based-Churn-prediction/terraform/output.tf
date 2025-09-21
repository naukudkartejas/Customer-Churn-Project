output "api_gateway_url" {
  description = "The URL of the deployed API Gateway endpoint."
  value       = aws_apigatewayv2_stage.api_stage.invoke_url
}

output "sagemaker_endpoint_name" {
  description = "The name of the SageMaker endpoint."
  value       = aws_sagemaker_endpoint.endpoint.name
}