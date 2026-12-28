# Local helpers. The normal plan/apply path is GitHub Actions.
# Bootstrap a new GCP account:
#   make bootstrap GEN=2612 BILLING_ID=XXXXXX-XXXXXX-XXXXXX

GEN ?=
BILLING_ID ?=
REPO ?= hungtran84/g-lab
REGION ?= asia-southeast1
ENV ?= dev

TF_STATE_BUCKET ?=
PROJECT_ID ?=

.PHONY: bootstrap init plan apply destroy fmt validate docs kubeconfig sleep wake

bootstrap:
	@test -n "$(GEN)" || (echo "GEN is required, for example: make bootstrap GEN=2612 BILLING_ID=..." >&2; exit 1)
	@test -n "$(BILLING_ID)" || (echo "BILLING_ID is required" >&2; exit 1)
	GEN="$(GEN)" BILLING_ID="$(BILLING_ID)" REPO="$(REPO)" REGION="$(REGION)" ./scripts/bootstrap.sh

init:
	@test "$(ENV)" = "dev" -o "$(ENV)" = "prod" || (echo "ENV must be dev or prod" >&2; exit 1)
	@test -n "$(TF_STATE_BUCKET)" || (echo "TF_STATE_BUCKET is required" >&2; exit 1)
	terraform -chdir=infra/$(ENV) init -backend-config="bucket=$(TF_STATE_BUCKET)"

plan: init
	@test -n "$(PROJECT_ID)" || (echo "PROJECT_ID is required" >&2; exit 1)
	TF_VAR_project_id="$(PROJECT_ID)" terraform -chdir=infra/$(ENV) plan

apply: init
	@test -n "$(PROJECT_ID)" || (echo "PROJECT_ID is required" >&2; exit 1)
	TF_VAR_project_id="$(PROJECT_ID)" terraform -chdir=infra/$(ENV) apply

destroy: init
	@test -n "$(PROJECT_ID)" || (echo "PROJECT_ID is required" >&2; exit 1)
	TF_VAR_project_id="$(PROJECT_ID)" terraform -chdir=infra/$(ENV) destroy

fmt:
	terraform fmt -recursive infra/

validate:
	terraform -chdir=infra/dev init -backend=false -input=false
	terraform -chdir=infra/dev validate
	terraform -chdir=infra/prod init -backend=false -input=false
	terraform -chdir=infra/prod validate

docs:
	mkdocs serve

kubeconfig:
	@test -n "$(PROJECT_ID)" || (echo "PROJECT_ID is required, for example: make kubeconfig PROJECT_ID=glab-dev-2712" >&2; exit 1)
	gcloud container clusters get-credentials glab-dev --region $(REGION) --project $(PROJECT_ID)

# Scale the dev Jenkins controller and AWX web/task pods to zero while keeping
# their persistent volumes. Argo CD ignores those replica fields.
sleep:
	kubectl -n jenkins scale statefulset jenkins --replicas=0
	kubectl -n awx patch awx glab-awx --type merge -p '{"spec":{"web_replicas":0,"task_replicas":0}}'

wake:
	kubectl -n jenkins scale statefulset jenkins --replicas=1
	kubectl -n awx patch awx glab-awx --type merge -p '{"spec":{"web_replicas":1,"task_replicas":1}}'
