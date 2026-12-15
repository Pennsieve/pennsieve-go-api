.PHONY: help clean local-services test test-ci docker-clean package publish tidy vet

LAMBDA_BUCKET ?= "pennsieve-cc-lambda-functions-use1"
SERVICE_NAME  ?= "pennsieve-go-api"
WORKING_DIR   ?= "$(shell pwd)"
PACKAGE_NAME  ?= "api-v2-authorizer-${IMAGE_TAG}.zip"
DIRECT_AUTHORIZER_PACKAGE_NAME    ?= "api-v2-direct-authorizer-${IMAGE_TAG}.zip"
WEBSOCKET_AUTHORIZER_PACKAGE_NAME ?= "api-v2-websocket-authorizer-${IMAGE_TAG}.zip"
EVENTS_AUTHORIZER_PACKAGE_NAME    ?= "api-v2-events-authorizer-${IMAGE_TAG}.zip"

.DEFAULT: help

help:
	@echo "Make Help for $(SERVICE_NAME)"
	@echo ""
	@echo "make clean   	- removes dynamodb data directory"
	@echo "make test    	- run tests locally using docker containers"
	@echo "make test-ci 	- used by Jenkins to run tests without exposing ports"
	@echo "start-dynamodb 	- Start local DynamoDB container for testing"
	@echo "make package 	- create venv and package lambda functions"
	@echo "make publish 	- package and publish lambda function"

local-services:
	docker compose -f docker-compose.test.yml down --remove-orphans
	docker compose -f docker-compose.test.yml -f docker-compose.local.override.yml up -d dynamodb pennsievedb

test: vet local-services
	cd $(WORKING_DIR)/lambda/authorizer && go test -v ./...

test-ci:
	docker compose -f docker-compose.test.yml down --remove-orphans
	docker compose -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from test

# Spin down active docker containers.
docker-clean:
	docker compose -f docker-compose.test.yml down

# Remove dynamodb database
clean: docker-clean
	docker run --rm -v $(WORKING_DIR):/build alpine sh -c "rm -rf /build/lambda/bin"

tidy:
	cd $(WORKING_DIR)/lambda/authorizer && go mod tidy

vet:
	cd $(WORKING_DIR)/lambda/authorizer && go vet ./...

package:
	@echo ""
	@echo "**********************************"
	@echo "*   Building Authorizer lambda   *"
	@echo "**********************************"
	@echo ""
	docker run --rm -v $(WORKING_DIR):/build -w /build/lambda/authorizer golang:1.27.5-alpine \
		sh -c "apk add --no-cache zip && \
			GOOS=linux GOARCH=arm64 go build -tags lambda.norpc -o /build/lambda/bin/authorizer/bootstrap && \
			cd /build/lambda/bin/authorizer/ && \
			zip -r /build/lambda/bin/authorizer/$(PACKAGE_NAME) . && \
			chown -R $$(id -u):$$(id -g) /build/lambda/bin/authorizer/"
	@echo ""
	@echo "******************************************"
	@echo "*   Building Direct Authorizer lambda    *"
	@echo "******************************************"
	@echo ""
	docker run --rm -v $(WORKING_DIR):/build -w /build/lambda/authorizer golang:1.27.5-alpine \
		sh -c "apk add --no-cache zip && \
			GOOS=linux GOARCH=arm64 go build -tags lambda.norpc -o /build/lambda/bin/direct-authorizer/bootstrap ./cmd/direct-authorizer && \
			cd /build/lambda/bin/direct-authorizer/ && \
			zip -r /build/lambda/bin/direct-authorizer/$(DIRECT_AUTHORIZER_PACKAGE_NAME) . && \
			chown -R $$(id -u):$$(id -g) /build/lambda/bin/direct-authorizer/"
	@echo ""
	@echo "*********************************************"
	@echo "*   Building WebSocket Authorizer lambda    *"
	@echo "*********************************************"
	@echo ""
	docker run --rm -v $(WORKING_DIR):/build -w /build/lambda/authorizer golang:1.27.5-alpine \
		sh -c "apk add --no-cache zip && \
			GOOS=linux GOARCH=arm64 go build -tags lambda.norpc -o /build/lambda/bin/websocket-authorizer/bootstrap ./cmd/websocket-authorizer && \
			cd /build/lambda/bin/websocket-authorizer/ && \
			zip -r /build/lambda/bin/websocket-authorizer/$(WEBSOCKET_AUTHORIZER_PACKAGE_NAME) . && \
			chown -R $$(id -u):$$(id -g) /build/lambda/bin/websocket-authorizer/"
	@echo ""
	@echo "******************************************"
	@echo "*   Building Events Authorizer lambda    *"
	@echo "******************************************"
	@echo ""
	docker run --rm -v $(WORKING_DIR):/build -w /build/lambda/authorizer golang:1.27.5-alpine \
		sh -c "apk add --no-cache zip && \
			GOOS=linux GOARCH=arm64 go build -tags lambda.norpc -o /build/lambda/bin/events-authorizer/bootstrap ./cmd/events-authorizer && \
			cd /build/lambda/bin/events-authorizer/ && \
			zip -r /build/lambda/bin/events-authorizer/$(EVENTS_AUTHORIZER_PACKAGE_NAME) . && \
			chown -R $$(id -u):$$(id -g) /build/lambda/bin/events-authorizer/"

publish:
	@make package
	@echo ""
	@echo "************************************"
	@echo "*   Publishing Authorizer lambda   *"
	@echo "************************************"
	@echo ""
	aws s3 cp $(WORKING_DIR)/lambda/bin/authorizer/$(PACKAGE_NAME) s3://$(LAMBDA_BUCKET)/pennsieve-go-api/
	rm -rf $(WORKING_DIR)/lambda/bin/authorizer/$(PACKAGE_NAME)
	@echo ""
	@echo "********************************************"
	@echo "*   Publishing Direct Authorizer lambda    *"
	@echo "********************************************"
	@echo ""
	aws s3 cp $(WORKING_DIR)/lambda/bin/direct-authorizer/$(DIRECT_AUTHORIZER_PACKAGE_NAME) s3://$(LAMBDA_BUCKET)/pennsieve-go-api/
	rm -rf $(WORKING_DIR)/lambda/bin/direct-authorizer/$(DIRECT_AUTHORIZER_PACKAGE_NAME)
	@echo ""
	@echo "***********************************************"
	@echo "*   Publishing WebSocket Authorizer lambda    *"
	@echo "***********************************************"
	@echo ""
	aws s3 cp $(WORKING_DIR)/lambda/bin/websocket-authorizer/$(WEBSOCKET_AUTHORIZER_PACKAGE_NAME) s3://$(LAMBDA_BUCKET)/pennsieve-go-api/
	rm -rf $(WORKING_DIR)/lambda/bin/websocket-authorizer/$(WEBSOCKET_AUTHORIZER_PACKAGE_NAME)
	@echo ""
	@echo "********************************************"
	@echo "*   Publishing Events Authorizer lambda    *"
	@echo "********************************************"
	@echo ""
	aws s3 cp $(WORKING_DIR)/lambda/bin/events-authorizer/$(EVENTS_AUTHORIZER_PACKAGE_NAME) s3://$(LAMBDA_BUCKET)/pennsieve-go-api/
	rm -rf $(WORKING_DIR)/lambda/bin/events-authorizer/$(EVENTS_AUTHORIZER_PACKAGE_NAME)
