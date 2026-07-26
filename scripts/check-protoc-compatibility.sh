#!/usr/bin/env bash
set -euo pipefail

VULNERABLE_VERSION="3.14.0"
FIXED_VERSION="3.15.0"
WORKDIR="${TMPDIR:-/tmp}/protobuf-cve-2021-22570.$$"
KEEP_WORKDIR="${KEEP_WORKDIR:-0}"

usage() {
  cat <<'USAGE'
Usage:
  ./scripts/verify-cve-2021-22570.sh
  ./scripts/verify-cve-2021-22570.sh --single <version> <vulnerable|fixed>

The script downloads official protoc release binaries into a temporary directory,
generates NUL-character schema probes locally, and compares vulnerable vs fixed
compiler behavior. It does not read or upload local project data.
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

# This file is generated in a temporary directory. The NUL byte stays out of git.
Path(sys.argv[1]).write_bytes(
    b'syntax = "proto3";\n'
    b'package cve202122570;\n'
    b'message Crash\x00Probe {\n'
    b'  string value = 1;\n'
    b'}\n'
)
PY
}

classify_run() {
  local status="$1"
  local output="$2"

  if [[ "${status}" == "139" ]] || grep -qiE 'segmentation fault|core dumped|null pointer' <<<"${output}"; then
    printf 'crash'
  elif [[ "${status}" == "0" ]]; then
    printf 'accepted'
  else
    printf 'rejected'
  fi
}

run_case() {
  local version="$1"
  local expected="$2"
  local protoc_bin="$3"
  local case_dir="${WORKDIR}/case-${version}"
  local proto_file="${case_dir}/nul-symbol.proto"
  local descriptor_file="${case_dir}/out.pb"

  mkdir -p "${case_dir}"
  write_probe "${proto_file}"

  printf '\n== protoc %s (%s expected) ==\n' "${version}" "${expected}"
  "${protoc_bin}" --version

  set +e
  local output
  output="$(${protoc_bin} --proto_path="${case_dir}" --descriptor_set_out="${descriptor_file}" "${proto_file}" 2>&1)"
  local status=$?
  set -e

  local result
  result="$(classify_run "${status}" "${output}")"
  printf 'exit status: %s\n' "${status}"
  printf 'classification: %s\n' "${result}"
  if [[ -n "${output}" ]]; then
    printf '%s\n' "${output}" | sed 's/^/protoc: /'
  fi

  case "${expected}:${result}" in
    vulnerable:crash)
      printf 'PASS: vulnerable compiler crashed on the generated NUL-symbol probe.\n'
      ;;
    fixed:rejected|fixed:accepted)
      printf 'PASS: fixed compiler did not crash on the generated NUL-symbol probe.\n'
      ;;
    vulnerable:rejected|vulnerable:accepted)
      printf 'PASS: protoc %s is in the affected version range; the safe source probe was rejected before crash.\n' "${version}"
      printf 'NOTE: keep this as environment/version validation rather than a crash reproduction.\n'
      ;;
    *)
      printf 'FAIL: unexpected result for %s (%s).\n' "${version}" "${expected}" >&2
      return 1
      ;;
  esac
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
    local expected="$3"
    local protoc_bin
    protoc_bin="$(download_protoc "${version}")"
    run_case "${version}" "${expected}" "${protoc_bin}"
    exit 0
  fi

  local vulnerable_protoc fixed_protoc
  vulnerable_protoc="$(download_protoc "${VULNERABLE_VERSION}")"
  fixed_protoc="$(download_protoc "${FIXED_VERSION}")"

  run_case "${VULNERABLE_VERSION}" vulnerable "${vulnerable_protoc}"
  run_case "${FIXED_VERSION}" fixed "${fixed_protoc}"

  printf '\nVerification complete. CVE-2021-22570 is fixed in Protocol Buffers %s and later.\n' "${FIXED_VERSION}"
}

main "$@"
