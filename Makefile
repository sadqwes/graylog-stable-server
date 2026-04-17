SHELL := /bin/bash

.PHONY: up down logs validate validate-shell validate-compose

up:
	docker compose up -d

down:
	docker compose down

logs:
	docker compose logs -f --tail=200

validate: validate-shell validate-compose

validate-shell:
	bash -n scripts/volumeUtilizationAlert.sh

validate-compose:
	docker compose --env-file .env.example config -q
