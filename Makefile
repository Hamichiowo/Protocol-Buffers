SHELL := /usr/bin/env bash

.PHONY: verify build docker-vulnerable docker-fixed check-secrets clean

verify:
	./scripts/verify-cve-2021-22570.sh

build:
	docker build -f docker/vulnerable/Dockerfile -t protobuf-cve-2021-22570:vulnerable .
	docker build -f docker/fixed/Dockerfile -t protobuf-cve-2021-22570:fixed .

docker-vulnerable:
	docker build -f docker/vulnerable/Dockerfile -t protobuf-cve-2021-22570:vulnerable .
	docker run --rm protobuf-cve-2021-22570:vulnerable --single 3.14.0 vulnerable

docker-fixed:
	docker build -f docker/fixed/Dockerfile -t protobuf-cve-2021-22570:fixed .
	docker run --rm protobuf-cve-2021-22570:fixed --single 3.15.0 fixed

check-secrets:
	./scripts/check-secrets.sh

clean:
	rm -rf .work dist build
