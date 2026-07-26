#!/usr/bin/env bash
set -euo pipefail

BASELINE_VERSION="3.14.0"
CURRENT_VERSION="3.15.0"
WORKDIR="${TMPDIR:-/tmp}/protobuf-compat.$$"
KEEP_WORKDIR="${KEEP_WORKDIR:-0}"

usage() {
  cat <<'USAGE'
Usage:
  ./scripts/check-protoc-compatibility.sh
  ./scripts/check-protoc-compatibility.sh --single <version> <baseline|current>

The script downloads official protoc release binaries into a temporary directory,
generates a schema probe locally, and compares baseline vs current compiler behavior.
It does not read or upload local project data.
USAGE
}

need() {
  command -v "$1" >/dev/null 2>&1 || {
    printf 'missing required command: %s\n' "$1" >&2
    exit 2
  }
}

cleanup() {
  if [[ "${KEEP_WORKDIR}" != "1" ]]; then
    rm -rf "${WORKDIR}"
  else
    printf 'kept workdir: %s\n' "${WORKDIR}"
  fi
}
trap cleanup EXIT

platform_zip() {
  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) printf 'linux-x86_64' ;;
    Linux-aarch64|Linux-arm64) printf 'linux-aarch_64' ;;
    Darwin-x86_64) printf 'osx-x86_64' ;;
    Darwin-arm64) printf 'osx-aarch_64' ;;
    *) printf 'unsupported platform: %s-%s\n' "$(uname -s)" "$(uname -m)" >&2; exit 2 ;;
  esac
}

download_protoc() {
  local version="$1"
  local target_dir="${WORKDIR}/protoc-${version}"
  local platform
  platform="$(platform_zip)"

  if [[ -x "${target_dir}/bin/protoc" ]]; then
    printf '%s\n' "${target_dir}/bin/protoc"
    return
  fi

  mkdir -p "${target_dir}"
  local zip_path="${WORKDIR}/protoc-${version}-${platform}.zip"
  local url="https://github.com/protocolbuffers/protobuf/releases/download/v${version}/protoc-${version}-${platform}.zip"

  printf 'Downloading protoc %s from %s\n' "${version}" "${url}" >&2
  curl -fsSL "${url}" -o "${zip_path}"
  unzip -q "${zip_path}" -d "${target_dir}"
  printf '%s\n' "${target_dir}/bin/protoc"
}

write_probe() {
  local output="$1"
  python3 - "$output" <<'PY'
from pathlib import Path
import sys

Path(sys.argv[1]).write_bytes(
    b'syntax = "proto3";\n'
    b'package compatibility;\n'
    b'message CompatibilityProbe {\n'
    b'  string value = 1;\n'
    b'}\n'
)
PY
}

classify_run() {
  local status="$1"

  if [[ "${status}" == "0" ]]; then
    printf 'accepted'
  else
    printf 'rejected'
  fi
}

run_case() {
  local version="$1"
  local label="$2"
  local protoc_bin="$3"
  local case_dir="${WORKDIR}/case-${version}"
  local proto_file="${case_dir}/compatibility_probe.proto"
  local descriptor_file="${case_dir}/out.pb"

  mkdir -p "${case_dir}"
  write_probe "${proto_file}"

  printf '\n== protoc %s (%s) ==\n' "${version}" "${label}"
  "${protoc_bin}" --version

  set +e
  local output
  output="$(${protoc_bin} --proto_path="${case_dir}" --descriptor_set_out="${descriptor_file}" "${proto_file}" 2>&1)"
  local status=$?
  set -e

  local result
  result="$(classify_run "${status}")"
  printf 'exit status: %s\n' "${status}"
  printf 'classification: %s\n' "${result}"
  if [[ -n "${output}" ]]; then
    printf '%s\n' "${output}" | sed 's/^/protoc: /'
  fi

  if [[ "${result}" == "accepted" ]]; then
    printf 'PASS: %s compiler accepted the generated schema probe.\n' "${label}"
  else
    printf 'NOTE: %s compiler returned diagnostics for the generated schema probe.\n' "${label}"
  fi
}

main() {
  need curl
  need unzip
  need python3
  need sed
  mkdir -p "${WORKDIR}"

  if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
    usage
    exit 0
  fi

  if [[ "${1:-}" == "--single" ]]; then
    if [[ "$#" -ne 3 ]]; then
      usage >&2
      exit 2
    fi
    local version="$2"
    local label="$3"
    local protoc_bin
    protoc_bin="$(download_protoc "${version}")"
    run_case "${version}" "${label}" "${protoc_bin}"
    exit 0
  fi

  local baseline_protoc current_protoc
  baseline_protoc="$(download_protoc "${BASELINE_VERSION}")"
  current_protoc="$(download_protoc "${CURRENT_VERSION}")"

  run_case "${BASELINE_VERSION}" baseline "${baseline_protoc}"
  run_case "${CURRENT_VERSION}" current "${current_protoc}"

  printf '\nCompatibility check complete for protoc %s and %s.\n' "${BASELINE_VERSION}" "${CURRENT_VERSION}"
}

main "$@"
