SHELL := /bin/bash

.DEFAULT_GOAL := help

TRIVY ?= trivy
TRIVY_SKIP_DIRS ?= --skip-dirs her_on-scripts-dev-env-setup --skip-dirs .dev \
	--skip-dirs '**/tests' --skip-dirs '**/examples' --skip-dirs '**/benches' --skip-dirs '**/target' \
	--skip-dirs .git --skip-dirs .github --skip-dirs .vscode --skip-dirs .idea --skip-dirs .vs

.PHONY: help \
	trivy-install \
	scan \
	trivy \
	fix-scripts \
	pre-commit-install \
	pre-commit-run \
	git-submodules-update \
	git-pull \
	tooling \
	chore

help: ## Show available targets
	@bash ./scripts/make-help.sh $(MAKEFILE_LIST)

trivy-install: ## Install Trivy
	curl -sfL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh | sudo sh -s -- -b /usr/local/bin v0.76.0

scan: ## Run Trivy and fail on HIGH/CRITICAL vulnerabilities
	$(TRIVY) fs --skip-version-check --scanners vuln --severity HIGH,CRITICAL --exit-code 1 $(TRIVY_SKIP_DIRS) .

trivy: scan ## Alias for scan

fix-scripts: ## Fix .sh and .py scripts new line endings and missing +x permissions
	bash ./scripts/perms.sh --use-cwd

cargo-tools: ## Setup Rust developer local environment (installs rustup, rustc, cargo, postgres libs, lua54 libs and more)
	bash ./scripts/cargo-tools.sh

pre-commit-install: ## (Re)installs pre-commit hooks defined in the .pre-commit-config.yaml
	pre-commit uninstall 2>/dev/null || true
	pre-commit install --install-hooks

pre-commit-run: ## Run pre-commit against all files in the current repository no matter their git status is and whether they are staged or not
	$(MAKE) fix-scripts
	pre-commit run --all-files

git-submodules-update: ## Update git submodules to the latest commit on their respective branches
	bash ./scripts/git-sync-submodules.sh --no-recursive

git-pull: ## Pull the latest changes from the remote repository and all submodules recursively (matching their respective upstream commit hashes)
	git pull --all --recurse-submodules

tooling: ## Run all dev helper tools (cargo tools, pre-commit, trivy) to setup the local dev environment and make sure all tools are installed and up to date
	## Cargo devs tooling
	$(MAKE) cargo-tools
	## Pre-commit tool
	$(MAKE) pre-commit-install
	## Security scanner
	$(MAKE) trivy-install

chore: ## Run all chore, repeatable tasks to keep the repository in a good state before pusing anything to upstream
	## Formatting
	$(MAKE) fix-scripts
	$(MAKE) fmt
	## Pre-commit rules
	$(MAKE) pre-commit-run
	## Make sure all git submodules are up to date
	#$(MAKE) git-pull
	$(MAKE) git-submodules-update
