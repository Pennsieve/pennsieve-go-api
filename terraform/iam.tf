# F2 teardown (Sprint 128): the API-Gateway authorizer-invocation role
# (api_gateway_auth_invocation) and its policy were removed with the HTTP and
# WebSocket go-api authorizer Lambdas they granted invoke on. The API Gateway
# (gateway.tf) now uses auth-service's invocation role
# (data.terraform_remote_state.auth_service.outputs.authorizer_invocation_role),
# so this role had no remaining referent. Removed in the same destroy-only pass.

##############################
# UPLOAD-SERVICE-LAMBDA   #
##############################
// 1. Lambda can assume the upload_trigger_lambda role
// 2. This role has a policy attachment
// 3. This policy has a policy document attached
// 4. This document outlines the permissions for the role

resource "aws_iam_role" "authorizer_lambda_role" {
  name = "${var.environment_name}-${var.service_name}-authorizer-lambda-role-${data.terraform_remote_state.region.outputs.aws_region_shortname}"

  assume_role_policy = <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Action": "sts:AssumeRole",
      "Principal": {
        "Service": "lambda.amazonaws.com"
      },
      "Effect": "Allow",
      "Sid": ""
    }
  ]
}
EOF
}

resource "aws_iam_role_policy_attachment" "authorizer_lambda_iam_policy_attachment" {
  role       = aws_iam_role.authorizer_lambda_role.name
  policy_arn = aws_iam_policy.authorizer_lambda_iam_policy.arn
}

resource "aws_iam_policy" "authorizer_lambda_iam_policy" {
  name   = "${var.environment_name}-${var.service_name}-authorizer-lambda-iam-policy-${data.terraform_remote_state.region.outputs.aws_region_shortname}"
  path   = "/"
  policy = data.aws_iam_policy_document.authorizer_lambda_iam_policy_document.json
}

data "aws_iam_policy_document" "authorizer_lambda_iam_policy_document" {

  statement {
    sid = "LambdaAccessToDynamoDB"
    effect = "Allow"

    actions = [
      "dynamodb:DescribeTable",
      "dynamodb:BatchGetItem",
      "dynamodb:GetItem",
      "dynamodb:Query",
      "dynamodb:Scan",
    ]

    resources = [
      data.terraform_remote_state.upload_service_v2.outputs.manifest_table_arn,
      "${data.terraform_remote_state.upload_service_v2.outputs.manifest_table_arn}/*",
      data.terraform_remote_state.upload_service_v2.outputs.manifest_table_arn,
      "${data.terraform_remote_state.upload_service_v2.outputs.manifest_table_arn}/*"
    ]

  }

  statement {
    sid    = "UploadLambdaPermissions"
    effect = "Allow"
    actions = [
      "rds-db:connect",
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutDestination",
      "logs:PutLogEvents",
      "logs:DescribeLogStreams",
      "ec2:CreateNetworkInterface",
      "ec2:DescribeNetworkInterfaces",
      "ec2:DeleteNetworkInterface",
      "ec2:AssignPrivateIpAddresses",
      "ec2:UnassignPrivateIpAddresses"
    ]
    resources = ["*"]
  }

  statement {
    sid    = "InvokeCallbackValidatorLambdas"
    effect = "Allow"
    actions = [
      "lambda:InvokeFunction"
    ]
    resources = [
      data.terraform_remote_state.workflow_service.outputs.callback_validator_lambda_arn,
    ]
  }

  // Authorizer Lambdas (specifically the websocket-authorizer) need to
  // invoke account-service's check-access Lambda when the WebSocket
  // handshake URL carries `?computeNodeId=...`. This is the first runtime
  // call from pennsieve-go-api outward into account-service — see the
  // package doc at the top of lambda/authorizer/handler/websocket_handler.go
  // and the matching env-var wiring in lambda.tf for the architectural
  // rationale.
  //
  // Resource is scoped to the specific check-access Lambda ARN; the
  // authorizer cannot invoke arbitrary functions in account-service.
  statement {
    sid    = "AuthorizerInvokeCheckAccess"
    effect = "Allow"
    actions = [
      "lambda:InvokeFunction"
    ]
    resources = [
      data.terraform_remote_state.account_service.outputs.check_access_lambda_arn,
    ]
  }

}
