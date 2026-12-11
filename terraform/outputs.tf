output "execution_arn" {
  value = aws_apigatewayv2_api.upload-service-gateway.execution_arn
}

# F2 teardown (Sprint 128): ALL go-api authorizer outputs are removed with their
# resources — the authorizer_invocation_role, authorizer_lambda_invoke_uri, the
# direct-/websocket-authorizer outputs (first pass), and now the events-authorizer
# outputs. No infra leaf consumes any of them: dev/realtime reads
# auth_service.outputs.events_authorizer_lambda_arn, and its old go-api data block
# is gone (verified across the infrastructure repo). execution_arn above is a
# non-authorizer output (github/imaging read it) and stays.
