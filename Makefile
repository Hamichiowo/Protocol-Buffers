SHELL := /usr/bin/env bash

.PHONY: verify build docker-baseline docker-current check check-syntax check-surface check-secrets clean

verify:
	./scripts/check-protoc-compatibility.sh

build:
	docker build -f docker/baseline/Dockerfile -t protobuf-compat:baseline .
	docker build -f docker/current/Dockerfile -t protobuf-compat:current .

docker-baseline:
	docker build -f docker/baseline/Dockerfile -t protobuf-compat:baseline .
	docker run --rm protobuf-compat:baseline --single 3.14.0 baseline

docker-current:
	docker build -f docker/current/Dockerfile -t protobuf-compat:current .
	docker run --rm protobuf-compat:current --single 3.15.0 current

check: check-syntax check-surface check-secrets

check-syntax:
	bash -n scripts/check-protoc-compatibility.sh
	bash -n scripts/check-secrets.sh

check-surface:
	@test -s README.md
	@test -s docs/compatibility-notes.md
	@grep -q 'Protocol Buffers Compatibility Toolkit' README.md
	@grep -q 'Compatibility Notes' docs/compatibility-notes.md

check-secrets:
	./scripts/check-secrets.sh

clean:
	rm -rf .work dist build
