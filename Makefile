STACK_NAME ?= statician
TEMPLATE   := cloudformation/static-site.yaml

.PHONY: validate deploy sync destroy status outputs

validate:
	aws cloudformation validate-template --template-body file://$(TEMPLATE)

deploy:
	$(eval PARAMS := $(shell python3 -c "import json; f=json.load(open('cloudformation/params.json')); print(' '.join(p['ParameterKey']+'='+p['ParameterValue'] for p in f))"))
	aws cloudformation deploy \
		--stack-name $(STACK_NAME) \
		--template-file $(TEMPLATE) \
		--parameter-overrides $(PARAMS) \
		--no-fail-on-empty-changeset

sync:
	./scripts/deploy.sh $(STACK_NAME)

destroy:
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
