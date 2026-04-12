TEMPLATE := cloudformation/static-site.yaml

ifneq (,$(wildcard .env))
  include .env
  export
endif

STACK_NAME ?= statician

.PHONY: validate deploy sync destroy status outputs check-env

check-env:
	@if [ ! -f .env ]; then \
		echo "Error: .env not found. Run: cp .env.example .env and fill in values."; \
		exit 1; \
	fi
	@if [ -z "$(DOMAIN_NAME)" ] || [ -z "$(HOSTED_ZONE_ID)" ]; then \
		echo "Error: DOMAIN_NAME and HOSTED_ZONE_ID must be set in .env"; \
		exit 1; \
	fi

validate:
	aws cloudformation validate-template --template-body file://$(TEMPLATE)

deploy: check-env
	aws cloudformation deploy \
		--stack-name $(STACK_NAME) \
		--template-file $(TEMPLATE) \
		--parameter-overrides \
			DomainName=$(DOMAIN_NAME) \
			Subdomain=$(SUBDOMAIN) \
			HostedZoneId=$(HOSTED_ZONE_ID) \
		--no-fail-on-empty-changeset

sync: check-env
	./scripts/deploy.sh $(STACK_NAME)

destroy: check-env
	@BUCKET=$$(aws cloudformation describe-stacks --stack-name $(STACK_NAME) \
		--query "Stacks[0].Outputs[?OutputKey=='BucketName'].OutputValue" --output text 2>/dev/null) && \
	if [ -n "$$BUCKET" ] && [ "$$BUCKET" != "None" ]; then \
		echo "Emptying s3://$$BUCKET..."; \
		aws s3 rm "s3://$$BUCKET" --recursive; \
	fi
	@LOG_BUCKET=$$(aws cloudformation describe-stacks --stack-name $(STACK_NAME) \
		--query "Stacks[0].Outputs[?OutputKey=='LogBucketName'].OutputValue" --output text 2>/dev/null) && \
	if [ -n "$$LOG_BUCKET" ] && [ "$$LOG_BUCKET" != "None" ]; then \
		echo "Emptying s3://$$LOG_BUCKET..."; \
		aws s3 rm "s3://$$LOG_BUCKET" --recursive; \
	fi
	aws cloudformation delete-stack --stack-name $(STACK_NAME)
	aws cloudformation wait stack-delete-complete --stack-name $(STACK_NAME)

status:
	aws cloudformation describe-stacks --stack-name $(STACK_NAME) \
		--query 'Stacks[0].StackStatus' --output text

outputs:
	aws cloudformation describe-stacks --stack-name $(STACK_NAME) \
		--query 'Stacks[0].Outputs' --output table
