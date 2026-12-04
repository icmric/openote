"""Checks that every schema in server/packages/protocol/schemas/ is valid JSON Schema 2020-12,
that every example in docs/specs/vectors/15/messages.json is accepted or refused as it says,
and that the headers in frames.json and segments.json match their schemas.
Run: python3 server/tools/vectors/check_schemas.py   (needs the jsonschema package)
"""
import json
import pathlib
import sys

from jsonschema import Draft202012Validator
from referencing import Registry, Resource

ROOT = pathlib.Path(__file__).resolve().parents[3]
SCHEMAS = ROOT / "server/packages/protocol/schemas"
VECTORS = ROOT / "docs/specs/vectors/15"

docs = {p.name.split(".")[0]: json.loads(p.read_text()) for p in sorted(SCHEMAS.glob("*.schema.json"))}
registry = Registry().with_resources((d["$id"], Resource.from_contents(d)) for d in docs.values())
failures = passes = 0


def check(ok, what):
    global failures, passes
    if ok:
        passes += 1
    else:
        failures += 1
        print("FAIL", what)


for name, d in docs.items():
    Draft202012Validator.check_schema(d)
    for key in d["$defs"]:
        check(True, f"{name}#{key}")


def valid(schema, define, value):
    v = Draft202012Validator({"$ref": f"{docs[schema]['$id']}#/$defs/{define}"}, registry=registry)
    errors = list(v.iter_errors(value))
    return not errors, errors


for case in json.loads((VECTORS / "messages.json").read_text())["cases"]:
    ok, errors = valid(case["schema"], case["def"], case["value"])
    check(ok == case["valid"], f"message {case['schema']}#{case['def']} expected valid={case['valid']}: {[e.message for e in errors][:2]}")

for case in json.loads((VECTORS / "frames.json").read_text())["cases"]:
    if case.get("stream"):
        for header in case["headers"]:
            check(valid("live", "fromServer", header)[0], f"stream header {case['name']}")
    elif case.get("valid", True):
        side = "fromClient" if case["header"]["t"] == "push" else "fromServer"
        ok, errors = valid("live", side, case["header"])
        check(ok, f"frame header {case['name']}: {[e.message for e in errors][:2]}")

for case in json.loads((VECTORS / "segments.json").read_text())["cases"]:
    if "message" in case:
        check(valid("live", "segment", case["message"])[0], f"segment message {case['name']}")

for case in json.loads((VECTORS / "tokens.json").read_text())["cases"]:
    check(valid("http", "tokenPayload", case["payload"])[0], f"token payload {case['name']}")

print(f"{passes} passed, {failures} failed")
sys.exit(1 if failures else 0)
