"""Writes test/fixtures/spake2_vectors.json with the Python `spake2` package (pip install spake2==0.9),
a separate implementation, for lib/sync/spake2.dart to be checked against."""
import hashlib, json, pathlib
from spake2 import SPAKE2_A, SPAKE2_B
from spake2.ed25519_basic import L

def entropy(seed):
    state = {"n": 0}
    def f(n):
        out = b""
        while len(out) < n:
            out += hashlib.sha256(f"{seed}/{state['n']}".encode()).digest(); state["n"] += 1
        return out[:n]
    return f

out = []
for i, (pa, pb, ia, ib) in enumerate([
    ("4XH9T", "4XH9T", "old|org|key", "new|org|key"),
    ("AAAAA", "AAAAA", "old", "new"),
    ("4XH9T", "4XH9U", "old|org|key", "new|org|key"),   # wrong letters
    ("4XH9T", "4XH9T", "old|org|key", "new|org|other"),  # another server's key
] + [(f"PW{n}", f"PW{n}", f"a{n}", f"b{n}") for n in range(8)]):
    a = SPAKE2_A(pa.encode(), idA=ia.encode(), idB=b"new|org|key" if i == 3 else ib.encode(), entropy_f=entropy(f"a{i}"))
    b = SPAKE2_B(pb.encode(), idA=ia.encode(), idB=ib.encode(), entropy_f=entropy(f"b{i}"))
    ma, mb = a.start(), b.start()
    ka, kb = a.finish(mb), b.finish(ma)
    out.append({"passwordA": pa, "passwordB": pb, "idA": ia, "idBofA": "new|org|key" if i == 3 else ib, "idB": ib,
        "secretA": str(a.xy_scalar % L), "secretB": str(b.xy_scalar % L),
        "messageA": ma[1:].hex(), "messageB": mb[1:].hex(), "keyA": ka.hex(), "keyB": kb.hex()})
p = pathlib.Path(__file__).resolve().parents[1] / "test/fixtures/spake2_vectors.json"
p.parent.mkdir(exist_ok=True)
p.write_text(json.dumps(out, indent=1) + "\n")
