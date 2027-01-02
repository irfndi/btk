---
"btk": patch
---

security: reject path-traversal recall ids, keep proxy requests on their configured upstream when clients send absolute-form targets, and redact colon-delimited credentials such as JSON `"api_key":"..."` and `password: ...` values
