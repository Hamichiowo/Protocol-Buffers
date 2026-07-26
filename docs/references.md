# References

## Official / Reliable Notes

- NVD: CVE-2021-22570, Protocol Buffers null pointer dereference, `CWE-476`.
- Protocol Buffers release `v3.15.0`: release note says null char symbol, package, and file names no longer result in a crash.
- Historical advisory IDs include `GHSA-77rm-9x9h-xj3g`; that advisory was withdrawn for package-runtime ecosystems because the vulnerable behavior is compiler-side rather than ordinary language runtime parsing.

## Safe Scope

This lab intentionally demonstrates only local compiler behavior:

- no network listener
- no exploit service
- no fuzzing loop
- no payload generator
- no claim of remote code execution

The intended lesson is version identification and safe validation of a compiler-side denial-of-service class bug.
