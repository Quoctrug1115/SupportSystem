# These commands work on Linux and macOS. On Windows, see docs/RUN_GUIDE.md.

# Use the system Python 3.12. The plain `python3` command may point to another installation.
PYTHON ?= $(firstword $(wildcard /usr/bin/python3.12) python3.12)
PY := backend/.venv/bin/python
# The adb of the Android SDK if it is in its usual place, otherwise the one on the PATH
ADB ?= $(firstword $(wildcard $(HOME)/Android/Sdk/platform-tools/adb $(HOME)/Library/Android/sdk/platform-tools/adb) adb)
# Keeps the output of each test group together. The old make of macOS cannot do this.
GROUPED := $(if $(filter output-sync,$(.FEATURES)),-O)
APK_DIR := build/app/outputs/flutter-apk

.PHONY: help setup data train studies rules scenarios analyze env postgres db dump api web dev types apk phone \
	test test-core test-api test-web test-mobile e2e measure e2e-mobile

help:            ## List the commands
	@awk -F ':[^#]*## ' '/^[a-z0-9-]+:.*## / { printf "%-12s%s\n", $$1, $$2 }' $(MAKEFILE_LIST)

# --- Data and model ---

setup:           ## Install the Python and web packages (run once)
	test -x $(PY) || $(PYTHON) -m venv backend/.venv
	$(PY) -m pip install -q --disable-pip-version-check -e "backend[ml,dev]"
	cd web && npm ci --no-audit --no-fund

data:            ## Download UCI, check it, remove duplicates, split it
	$(PY) -m messagesafe.dataset

train:           ## Train and compare the three models, export the results
	$(PY) -m messagesafe.train

studies:         ## Run three extra experiments for the report
	$(PY) -m messagesafe.studies

rules:           ## Measure how often the scam rules fire on UCI messages
	$(PY) -m messagesafe.rules_report

scenarios:       ## Show the four demo scenarios: A, B1, B2, B3
	@$(PY) -m messagesafe.analyze

analyze:         ## Analyze your own message: make analyze TEXT="..."
	@$(PY) -m messagesafe.analyze "$$TEXT"

# --- Run the system ---

env:             ## Create .env with random passwords (run once)
	@$(PY) -m messagesafe.api.new_env

postgres: env
	docker compose up -d --wait db

db: postgres     ## Start PostgreSQL, create the tables, load the data
	$(PY) -m messagesafe.api.seed

dump: postgres   ## Write the database file for the hand-in, database/messagesafe.sql
	$(PY) -m messagesafe.api.dump

api:             ## Run the API at http://localhost:8000/docs
	$(PY) -m uvicorn messagesafe.api.main:app --port 8000 --reload --reload-dir backend/messagesafe

web:             ## Run the web app at http://localhost:5173 (needs the API)
	cd web && npm run -s dev

dev: db          ## Start database, API and web app together, stop with Ctrl+C
	@$(MAKE) -s -j2 api web

types:           ## Update the web app after a change in the API (needs the API)
	cd web && npm run -s types

apk:             ## Build the Android app (not while an emulator is running: memory)
	cd mobile && flutter build apk --release
	@cd mobile/android && ./gradlew --stop > /dev/null # gives its memory back

phone:           ## Install and open the app on a phone connected by USB, or an emulator
	$(ADB) install -r mobile/$(APK_DIR)/app-release.apk
	$(ADB) reverse tcp:8000 tcp:8000
	$(ADB) reverse tcp:8443 tcp:8443
	$(ADB) shell am start -n app.messagesafe/.MainActivity

# --- Tests ---

test:            ## Run all tests except the two e2e ones
	@$(MAKE) -s -j2 $(GROUPED) test-core test-api test-web test-mobile

test-core:
	$(PY) -m pytest -q backend --ignore backend/tests/api

test-api: postgres
	$(PY) -m pytest -q backend/tests/api

test-web:
	cd web && npm run -s check && npm run -s test

test-mobile:
	cd mobile && flutter analyze && flutter test

e2e: postgres    ## Test the web app in Chrome, with its own database
	cd web && npm run -s e2e

measure: postgres ## Measure response times, and that a seed always gives the same result (1 minute)
	cd web && npm run -s measure

e2e-mobile: postgres ## Test the Android app on a phone or emulator, with its own database
	cd mobile && flutter build apk --debug -t integration_test/app_test.dart
	@cd mobile/android && ./gradlew --stop > /dev/null
	ADB=$(ADB) mobile/e2e.sh
