# Manual deploy from a laptop. Run `make help` for the list.
PROJECT := termailnator-app
REGION  := us-east4
SERVICE := email-summarizer
IMAGE   := $(REGION)-docker.pkg.dev/$(PROJECT)/email-summarizer/app
# Interpreter with requirements.txt installed (PyCharm's). Override: make login PYTHON=...
PYTHON  ?= $(HOME)/miniconda3/bin/python

.PHONY: help login build push deploy release update-token redeploy delete

help: ## Show this list
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "}; {printf "  %-14s %s\n", $$1, $$2}'

login: ## Browser Gmail login with secrets/credentials.json; overwrites secrets/token/token.json
	PYTHONPATH=src $(PYTHON) -c "from email_annihilator.config import Settings; \
	from email_annihilator.gmail import force_authenticate; \
	s = Settings(); creds = force_authenticate(s.credentials_path); \
	open(s.token_path, 'w').write(creds.to_json()); print('Wrote', s.token_path)"

build: ## Build the image locally (not used by deploy)
	docker build -t $(SERVICE) .

push: ## Build the image in Cloud Build and push it to Artifact Registry
	gcloud builds submit --project $(PROJECT) --tag $(IMAGE) .

deploy: ## Deploy the last pushed image to Cloud Run, with secrets mounted as files
	gcloud run deploy $(SERVICE) \
	  --project $(PROJECT) \
	  --image $(IMAGE) \
	  --region $(REGION) \
	  --service-account $(SERVICE)@$(PROJECT).iam.gserviceaccount.com \
	  --set-secrets /app/secrets/token/token.json=GMAIL_TOKEN:latest,/app/secrets/gemini_api_key/gemini_api_key.txt=GEMINI_API_KEY:latest \
	  --allow-unauthenticated

release: push deploy ## push + deploy: ship the current code

update-token: ## Upload secrets/token/token.json as a new GMAIL_TOKEN version, then redeploy
	gcloud secrets versions add GMAIL_TOKEN --project $(PROJECT) --data-file="secrets/token/token.json"
	$(MAKE) redeploy

redeploy: ## Force a new revision so it picks up :latest secrets
	gcloud run services update $(SERVICE) \
	  --project $(PROJECT) \
	  --region $(REGION) \
	  --update-env-vars FORCE_REDEPLOY=$$(date +%s)

delete: ## Delete the Cloud Run service (asks first)
	@read -p "Delete Cloud Run service $(SERVICE) in $(REGION)? [y/N] " ans && [ "$$ans" = y ]
	gcloud run services delete $(SERVICE) --project $(PROJECT) --region $(REGION)
