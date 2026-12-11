## F2 teardown (Sprint 128): ALL FOUR go-api authorizer Lambdas were
## decommissioned after their consumers cut over to auth-service.
##   * HTTP authorizer_lambda — the API Gateway (gateway.tf) now fills
##     authorizerUri/credentials from data.terraform_remote_state.auth_service,
##     so this function was dark (home-GW cutover, deployed Dev+Prod 2026-10-26).
##   * direct_authorizer_lambda — drs-service (its only L2L caller) cut over to
##     auth-service's direct authorizer (drs-service #15, merged + deployed Dev).
##   * websocket_authorizer_lambda — no WebSocket traffic exercised; judged by
##     consumer-cut, not traffic-move.
##   * events_authorizer_lambda (AppSync Event API) — dev/realtime re-pointed to
##     auth-service's events_authorizer_lambda_arn (merged on infra main; the
##     old go-api data block is gone). auth-service owns the ported authorizer
##     (868mbnx1y, deployed). No infra leaf reads the go-api events output.
## The HTTP/direct/websocket Lambdas soaked at zero invocations from 2026-11-18;
## events comes down with the realtime cutover. Removed here in a single
## destroy-only pass — including the now-unused shared authorizer_lambda_role
## (events was its last assumer). See the PR body for the soak evidence.
##
## go-api retains NO Lambda authorizer. The AppSync Event API itself and its
## appsync.amazonaws.com invoke permission live with the API (a separate stack),
## and were never created here.
