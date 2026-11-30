## F2 teardown (Sprint 128): the HTTP, direct, and WebSocket go-api authorizer
## Lambdas were decommissioned after their consumers cut over to auth-service.
##   * HTTP authorizer_lambda — the API Gateway (gateway.tf) now fills
##     authorizerUri/credentials from data.terraform_remote_state.auth_service,
##     so this function was dark (home-GW cutover, deployed Dev+Prod 2026-10-26).
##   * direct_authorizer_lambda — drs-service (its only L2L caller) cut over to
##     auth-service's direct authorizer (drs-service #15, merged + deployed Dev).
##   * websocket_authorizer_lambda — no WebSocket traffic exercised; judged by
##     consumer-cut, not traffic-move.
## All three soaked at zero invocations from 2026-11-18 and no infra leaf reads
## their outputs (verified across the infrastructure repo). Removed here in a
## single destroy-only pass. See the PR body for the soak evidence.
##
## NOTE: the AppSync Event API authorizer (events_authorizer_lambda, below) is
## INTENTIONALLY RETAINED — dev/realtime/main.tf still wires the Event API's
## authorizer_lambda_arn to this function's output, so it is NOT yet dark. It
## will be torn down once realtime is re-pointed to auth-service. See PR body.

## Lambda authorizer for the AppSync Event API (live updates; replaces Pusher)
##
## Decides EVENT_CONNECT and EVENT_SUBSCRIBE per channel; publishing is IAM-only.
## See lambda/authorizer/handler/events_handler.go and pennsieve-go-core
## docs/realtime-appsync-design.md. The Event API and the
## appsync.amazonaws.com invoke permission live with the API itself, so this
## stack only creates the function.
##
## AppSync gives authorizers at most 10 seconds.
resource "aws_lambda_function" "events_authorizer_lambda" {
  description   = "AppSync Event API authorizer for Pennsieve live updates."
  function_name = "${var.environment_name}-${var.service_name}-events-authorizer-lambda-${data.terraform_remote_state.region.outputs.aws_region_shortname}"
  handler       = "bootstrap"
  runtime       = "provided.al2023"
  architectures = ["arm64"]
  role          = aws_iam_role.authorizer_lambda_role.arn
  timeout       = 10
  memory_size   = 128
  s3_bucket     = var.lambda_bucket
  s3_key        = "${var.service_name}/api-v2-events-authorizer-${var.image_tag}.zip"
  publish       = false

  vpc_config {
    subnet_ids         = tolist(data.terraform_remote_state.vpc.outputs.private_subnet_ids)
    security_group_ids = [data.terraform_remote_state.platform_infrastructure.outputs.upload_v2_security_group_id]
  }

  environment {
    variables = {
      ENV                = var.environment_name
      REGION             = var.aws_region
      USER_POOL          = data.terraform_remote_state.authentication_service.outputs.user_pool_2_id,
      USER_CLIENT        = data.terraform_remote_state.authentication_service.outputs.user_pool_2_client_id,
      TOKEN_POOL         = data.terraform_remote_state.authentication_service.outputs.token_pool_id,
      TOKEN_CLIENT       = data.terraform_remote_state.authentication_service.outputs.token_pool_client_id,
      RDS_PROXY_ENDPOINT = data.terraform_remote_state.pennsieve_postgres.outputs.rds_proxy_endpoint,
      LOG_LEVEL          = "INFO"

      // app-deploy-service's check-app-access Lambda, for /applications/<appUuid>
      // subscriptions. Until it's set (with a matching lambda:InvokeFunction
      // grant in iam.tf), application subscriptions are denied.
      CHECK_APP_ACCESS_LAMBDA_NAME = ""
    }
  }
}
