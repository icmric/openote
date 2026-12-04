# Spec 15 schemas and test vectors

Phase 0 of [the implementation plan](../../../docs/server/09-implementation-plan.md).

| File | What it does |
|---|---|
| `make_schemas.py` | Writes the JSON Schemas (2020-12) to `server/packages/protocol/schemas/`. The schema files are what implementations use; edit here and run it |
| `generate.mjs` | Writes the test vectors to `docs/specs/vectors/15/` from fixed test keys and times. Deterministic |
| `check.mjs` | Checks the vectors against the rules of spec 15, written separately from the generator: signatures, tokens, batches, frames and streams, segments, codes, times |
| `check_schemas.py` | Checks each schema is valid and each example message is accepted or refused as it says |

```
python3 server/tools/vectors/make_schemas.py
node server/tools/vectors/generate.mjs
node server/tools/vectors/check.mjs
python3 server/tools/vectors/check_schemas.py   # needs the jsonschema package
```

The keys are test values (the Ed25519 key is RFC 8032 test 1). Nothing here is secret, and nothing
here talks to a network.

Schemas: `common` (shared types and the error answer), `http` (discovery, sessions, joining, files,
notebooks), `live` (every live message and frame header), `management` (§12 bodies), `archive` (moves
and the organisation archive). Where a schema and the spec differ, the spec wins and the schema is fixed.
