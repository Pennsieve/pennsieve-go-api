output "execution_arn" {
  value = aws_apigatewayv2_api.upload-service-gateway.execution_arn
}

# F2 teardown (Sprint 128): the authorizer_invocation_role,
# authorizer_lambda_invoke_uri, and the direct-/websocket-authorizer outputs
# were removed with their resources. No infra leaf consumed them (verified
# across the infrastructure repo). The events-authorizer outputs below are
# RETAINED — dev/realtime reads events_authorizer_lambda_arn.

output "events_authorizer_lambda_arn" {
  value       = aws_lambda_function.events_authorizer_lambda.arn
  description = "ARN of the AppSync Event API Lambda authorizer"
}

output "events_authorizer_lambda_name" {
  value       = aws_lambda_function.events_authorizer_lambda.function_name
  description = "Name of the AppSync Event API Lambda authorizer"
}
