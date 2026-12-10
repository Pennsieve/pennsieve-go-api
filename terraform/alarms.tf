# F2 teardown (Sprint 128): the service_alarms module here covered only the four
# go-api authorizer Lambdas (T1 alarms, EPIC 868m2zvjt). All four are now
# decommissioned (HTTP/direct/websocket in the first pass; events here, with the
# realtime cutover), so the module instantiation is removed — it had no other
# lambdas, ecs_services, dynamodb_tables, or queues, and nothing read its
# outputs. go-api defines no authorizer alarms after this pass. This destroy-only
# file is kept as a placeholder for the record; it defines no resources.
