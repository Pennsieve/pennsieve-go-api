# F2 teardown (Sprint 128): ALL go-api authorizer IAM is removed.
#
# The API-Gateway authorizer-invocation role (api_gateway_auth_invocation) and
# its policy came down with the HTTP/WebSocket authorizers they granted invoke
# on (the API Gateway, gateway.tf, now uses auth-service's invocation role).
#
# The shared execution role (authorizer_lambda_role) + its policy, attachment,
# and policy document are removed here with events_authorizer_lambda, which was
# the role's last assumer. The role's statements (manifest DynamoDB,
# callback-validator + check-access invoke, VPC/RDS) served the four authorizers
# only; no remaining resource in this stack assumes it. (This supersedes the
# "narrow the over-broad statements" follow-up noted when the role was briefly
# retained — there is nothing left to narrow once it is gone.)
#
# go-api holds no authorizer IAM after this pass. This destroy-only file is kept
# as a placeholder for the record; it defines no resources.
