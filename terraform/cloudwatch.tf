# F2 teardown (Sprint 128): the direct- and websocket-authorizer log groups
# were removed with their Lambdas. The commented-out http authorizer_lambda log
# group was already dead. Only the events-authorizer log group remains (that
# Lambda is retained — see lambda.tf).

resource "aws_cloudwatch_log_group" "events_authorizer_lambda_log_group" {
  name              = "/aws/lambda/${aws_lambda_function.events_authorizer_lambda.function_name}"
  retention_in_days = 30
}
