# Compatibility Notes

This repository compares selected `protoc` versions with a small generated schema probe. The goal is to keep upgrade checks reproducible and easy to run in local or containerized environments.

## Version Roles

- `baseline`: the older compiler version used as the comparison point
- `current`: the newer compiler version used as the expected upgrade target

## What The Check Does

1. Downloads official release archives into a temporary directory.
2. Generates a minimal schema probe locally.
3. Runs each selected compiler version against the same input.
4. Prints the version, exit status, classification, and compiler diagnostics.
5. Deletes generated data by default.

## Data Handling

The check does not read project schemas or upload local files. All generated inputs stay inside a temporary directory unless `KEEP_WORKDIR=1` is set for debugging.
