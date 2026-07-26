#!/usr/bin/env bash
set -euo pipefail

PATTERN='(AKIA[0-9A-Z]{16}|-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----|xox[baprs]-|ghp_[A-Za-z0-9_]{36}|github_pat_[A-Za-z0-9_]+|password[[:space:]]*=|secret[[:space:]]*=|token[[:space:]]*=)'

if command -v rg >/dev/null 2>&1; then
  if rg -n --hidden --glob '!.git/**' --glob '!README.md' --glob '!Makefile' --glob '!scripts/check-secrets.sh' "${PATTERN}" .; then
    printf 'potential secret-like content found\n' >&2
    exit 1
  fi
else
  if grep -RInE \
    --exclude-dir=.git \
    --exclude=README.md \
    --exclude=Makefile \
    --exclude=check-secrets.sh \
    "${PATTERN}" .; then
    printf 'potential secret-like content found\n' >&2
    exit 1
  fi
fi

printf 'secret scan passed\n'
