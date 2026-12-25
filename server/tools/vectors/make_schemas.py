"""Writes the JSON Schemas for spec 15 to server/packages/protocol/schemas/.
The schemas are the files; this script is how they were made. Edit here, run, then run the checks."""
import json, os, pathlib
OUT=str(pathlib.Path(__file__).resolve().parents[2]/'packages/protocol/schemas')
os.makedirs(OUT,exist_ok=True)
B='https://openote.dev/schemas/15/'
def ref(f,n): return {"$ref": f"{f}.schema.json#/$defs/{n}"}
def c(n): return ref('common',n)
def obj(props, req=None, extra=True):
    o={"type":"object","properties":props,"required":req if req is not None else list(props)}
    return o
def msg(t, props, req=None):
    p={"t":{"const":t}}; p.update(props)
    r=["t"]+(req if req is not None else list(props))
    return {"type":"object","properties":p,"required":r}
def write(name, defs, top=None, title=""):
    d={"$schema":"https://json-schema.org/draft/2020-12/schema","$id":B+name+".schema.json","title":title,"$defs":defs}
    if top: d.update(top)
    open(f"{OUT}/{name}.schema.json","w").write(json.dumps(d,indent=2,ensure_ascii=False)+"\n")

common={
 "time":{"description":"Unix milliseconds, UTC. Held in 64 bits (spec 15 §2.5)","type":"integer","minimum":0,"maximum":9007199254740991},
 "count":{"type":"integer","minimum":0,"maximum":9007199254740991},
 "pos":{"type":"integer","minimum":0,"maximum":9007199254740991},
 "seq":{"type":"integer","minimum":1,"maximum":9007199254740991},
 "uuid":{"type":"string","pattern":"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"},
 "deviceId":{"type":"string","pattern":"^[0-9a-f-]{36}$"},
 "logId":{"type":"string","pattern":"^[0-9a-f-]{36}( \\([1-9][0-9]{0,2}\\))?$"},
 "blobId":{"type":"string","pattern":"^[0-9a-f]{64}$"},
 "mediaId":{"type":"string","pattern":"^[A-Za-z0-9._-]{1,128}$"},
 "fileId":{"anyOf":[c("blobId"),c("mediaId")]},
 "b64url":{"type":"string","pattern":"^[A-Za-z0-9_-]*$","maxLength":1400000},
 "key32":{"type":"string","pattern":"^[A-Za-z0-9_-]{43}$","description":"32 bytes, base64url without padding"},
 "sig64":{"type":"string","pattern":"^[A-Za-z0-9_-]{86}$","description":"64-byte Ed25519 signature, base64url"},
 "digest":{"type":"string","pattern":"^[A-Za-z0-9_-]{43}$","description":"SHA-256, base64url"},
 "name":{"type":"string","minLength":1,"maxLength":120,"pattern":"^[^\\u0000-\\u001f\\u007f]+$"},
 "text":{"type":"string","maxLength":1024},
 "shortCode":{"type":"string","pattern":"^[A-Za-z0-9 -]{8,10}$","description":"8 characters from ABCDEFGHJKMNPQRSTUVWXYZ23456789, any case, one '-' or space allowed"},
 "locator":{"type":"string","pattern":"^[A-HJKMNP-Z2-9]{3}$","description":"The first three characters of a device code; the rest is never sent"},
 "sealed":{"type":"string","pattern":"^[A-Za-z0-9_-]+$","maxLength":24000},
 "linkToken":{"type":"string","pattern":"^[A-Za-z0-9_-]{43}$"},
 "platform":{"enum":["windows","macos","linux","android","ios","web"]},
 "version":{"type":"string","pattern":"^[0-9]+\\.[0-9]+\\.[0-9]+([-+][0-9A-Za-z.-]+)?$"},
 "origin":{"type":"string","pattern":"^https://[a-z0-9.-]+(:[0-9]{1,5})?$"},
 "role":{"enum":["admin","lead","member"]},
 "spaceRole":{"enum":["lead","member"]},
 "level":{"enum":["read","write","manage"]},
 "notebookKind":{"enum":["material","shared","part","group","personal"]},
 "notebookState":{"enum":["active","paused","archived","deleted"]},
 "codec":{"enum":["jsonl","jsonl+deflate","jsonl+deflate+xchacha20poly1305"],"description":"The last is reserved (spec 15 §7.1)"},
 "color":{"type":"string","pattern":"^[a-z]{1,20}$"},
 "errorCode":{"enum":["bad_request","too_large","unauthorised","bad_signature","replayed","forbidden","device_revoked","person_suspended","person_pending","confirm_required","not_found","unknown_device","seq_conflict","code_closed","already_member","member_id_taken","member_id_invalid","digest_mismatch","upgrade_required","rate_limited","file_too_large","over_limit","busy","maintenance","moved","org_moved","unknown_message"]},
 "error":{"type":"object","properties":{"error":c("errorCode"),"message":c("text"),"field":c("text"),"limit":c("count"),"used":c("count"),"retryAfter":{"type":"integer","minimum":0,"maximum":86400},"lastSeq":c("count"),"reason":c("text"),"pattern":c("text"),"to":c("origin"),"minApp":c("version"),"t":c("text")},"required":["error","message"]},
}
write('common',common,title="Shared definitions (spec 15 §2)")

def h(n): return {"$ref":f"#/$defs/{n}"}
http={
 "wellKnown":obj({"org":c("uuid"),"name":c("name"),"kind":{"enum":["school","business"]},"server":c("version"),
   "protocol":obj({"min":{"type":"integer","minimum":1},"max":{"type":"integer","minimum":1}}),"minApp":c("version"),
   "state":{"enum":["setup","active","moved"]},"movedTo":{"anyOf":[c("origin"),{"type":"null"}]},
   "features":{"type":"array","maxItems":64,"items":{"type":"string","pattern":"^[a-zA-Z]{1,32}$"}}}),
 "challengeRequest":obj({"device":c("deviceId")}),
 "challenge":obj({"nonce":c("key32"),"expires":c("time")}),
 "sessionRequest":obj({"device":c("deviceId"),"nonce":c("key32"),"signature":c("sig64")}),
 "session":obj({"token":{"type":"string","pattern":"^v1\\.[A-Za-z0-9_-]+\\.[A-Za-z0-9_-]{43}$","maxLength":2048},"expires":c("time"),
   "person":obj({"id":c("uuid"),"name":c("name"),"role":c("role")}),
   "org":obj({"id":c("uuid"),"name":c("name"),"kind":{"enum":["school","business"]},"timeZone":c("text")}),
   "devices":obj({"max":{"type":"integer","minimum":1,"maximum":100},"mine":{"type":"array","maxItems":100,"items":obj({"id":c("deviceId"),"label":c("name"),"lastSeen":{"anyOf":[c("time"),{"type":"null"}]},"this":{"type":"boolean"}})}}),
   "spaces":{"type":"array","maxItems":10000,"items":obj({"id":c("uuid"),"name":c("name"),"color":c("color"),"role":c("spaceRole")})},
   "notebooks":{"type":"array","maxItems":100000,"items":obj({"id":c("uuid"),"title":c("name"),"kind":c("notebookKind"),"space":{"anyOf":[c("uuid"),{"type":"null"}]},"level":c("level"),"state":c("notebookState"),"mine":{"type":"boolean"}},["id","title","kind","level","state"])}}),
 "tokenPayload":obj({"k":{"type":"string","pattern":"^[A-Za-z0-9_-]{1,32}$"},"d":c("deviceId"),"p":c("uuid"),"r":c("role"),"iat":c("time"),"exp":c("time"),"g":c("count")}),
 "lookupRequest":{"oneOf":[obj({"code":c("shortCode")}),obj({"token":c("linkToken")})]},
 "lookup":obj({"scope":{"enum":["staff","space","device"]},"org":c("name"),
   "space":obj({"name":c("name"),"color":c("color"),"leads":{"type":"array","maxItems":20,"items":c("name")}}),
   "mode":{"enum":["approve","open"]},"open":{"type":"boolean"},"as":c("name"),"reason":{"enum":["paused","replaced","closed","full","expired"]},
   "needs":obj({"memberId":{"anyOf":[{"type":"null"},obj({"pattern":c("text"),"example":c("text")})]},"email":{"type":"boolean"}})},["scope","org","open"]),
 "joinRequest":{"allOf":[obj({"code":c("shortCode"),"token":c("linkToken"),"grant":{"const":True},"device":c("deviceId"),"publicKey":c("key32"),"boxKey":{"anyOf":[c("key32"),{"type":"null"}]},
   "name":c("name"),"memberId":{"anyOf":[{"type":"string","maxLength":64},{"type":"null"}]},"email":{"anyOf":[{"type":"string","maxLength":254},{"type":"null"}]},"platform":c("platform"),"appVersion":c("version")},
   ["device","publicKey","name","platform","appVersion"]),{"oneOf":[{"required":["code"]},{"required":["token"]},{"required":["grant"]}]}]},
 "join":obj({"request":c("uuid"),"state":{"enum":["pending","approved"]},"as":c("name"),"replaces":obj({"device":c("deviceId"),"label":c("name")})},["request","state"]),
 "joinState":obj({"state":{"enum":["pending","approved","declined","expired","withdrawn"]}}),
 "filesMissingRequest":obj({"ids":{"type":"array","maxItems":1000,"items":c("fileId")}}),
 "filesLetGoRequest":obj({"ids":{"type":"array","maxItems":1000,"items":c("fileId")},"epoch":{"type":"string","maxLength":64},"pos":c("count")}),
 "filesLetGo":obj({"letGo":{"type":"array","maxItems":1000,"items":c("fileId")}}),
 "filesMissing":obj({"missing":{"type":"array","maxItems":1000,"items":c("fileId")}}),
 "uploadStart":obj({"size":c("count"),"mime":{"type":"string","maxLength":255}}),
 "upload":obj({"upload":c("uuid"),"partSize":{"const":8388608}}),
 "uploadParts":obj({"parts":{"type":"array","maxItems":100000,"items":{"type":"integer","minimum":1}}}),
 "notebookCreate":obj({"id":c("uuid"),"title":c("name"),"kind":{"enum":["personal","material","shared","group"]},"space":c("uuid")},["id","title","kind"]),
 "notebookPatch":obj({"title":c("name"),"state":c("notebookState"),"confirm":c("text")},[]),
 # A person's own devices (docs/server/28). The bodies are sealed or public halves of a key: the server never reads one.
 "pairingOpen":obj({"locator":c("locator")}),
 "pairingSend":obj({"try":c("uuid"),"body":c("sealed"),"close":{"type":"boolean"}},["try"]),
 "pairBegin":obj({"locator":c("locator"),"device":c("deviceId"),"publicKey":c("key32"),"body":c("sealed")}),
 "pairSay":obj({"body":c("sealed")}),
 "grant":obj({"device":c("deviceId"),"publicKey":c("key32"),"replaces":{"anyOf":[c("deviceId"),{"type":"null"}]}}),
 "ownMail":obj({"to":c("deviceId"),"body":c("sealed")}),
 "waitAnswer":obj({"pos":c("pos")}),
}
write('http',http,title="HTTP requests and answers (spec 15 §4, §5, §6.6, §9, §11)")

L=lambda n: h(n)
nb={"anyOf":[c("b64url"),{"type":"null"}]}
live={
 "hello":msg("hello",{"have":c("pos"),"epoch":{"anyOf":[c("text"),{"type":"null"}]},"live":{"type":"boolean"}}),
 "welcome":msg("welcome",{"epoch":c("text"),"level":c("level"),"state":c("notebookState"),"lastPos":c("pos"),"sendEvery":{"type":"integer","minimum":500,"maximum":10000},
   "logs":{"type":"array","maxItems":100000,"items":obj({"log":c("logId"),"device":c("deviceId"),"lastSeq":c("count"),"retired":{"type":"boolean"}})},
   "people":{"type":"array","maxItems":100000,"items":obj({"device":c("deviceId"),"name":c("name"),"role":c("spaceRole")})},
   "devices":{"type":"array","maxItems":100000,"items":obj({"device":c("deviceId"),"pos":c("pos")})}}),
 "push":msg("push",{"ref":{"type":"integer","minimum":0,"maximum":4294967295},"log":c("logId"),"firstSeq":c("seq"),"lastSeq":c("seq"),"size":{"type":"integer","minimum":1,"maximum":1048576},"codec":c("codec"),"digest":c("digest"),
   "refs":{"type":"array","maxItems":1000,"items":c("fileId")},"keyId":{"anyOf":[c("text"),{"type":"null"}]},"nonce":nb,"import":{"type":"boolean"}},
   ["ref","log","firstSeq","lastSeq","size","codec","digest","refs"]),
 "ack":msg("ack",{"ref":{"type":"integer","minimum":0},"pos":c("pos")}),
 "nack":msg("nack",{"ref":{"type":"integer","minimum":0},"error":c("errorCode"),"lastSeq":c("count")},["ref","error"]),
 "batch":msg("batch",{"pos":c("pos"),"log":c("logId"),"device":c("deviceId"),"firstSeq":c("seq"),"lastSeq":c("seq"),"size":{"type":"integer","minimum":1,"maximum":1048576},"codec":c("codec"),"keyId":{"anyOf":[c("text"),{"type":"null"}]},"nonce":nb}),
 "segment":msg("segment",{"firstPos":c("pos"),"lastPos":c("pos"),"url":{"type":"string","pattern":"^/api/v1/n/[0-9a-f-]{36}/seg/[0-9a-f]{64}$"},"bytes":c("count"),"digest":c("digest")}),
 "caughtUp":msg("caughtUp",{"pos":c("pos")}),
 "devicePut":msg("device.put",{"ref":{"type":"integer","minimum":0},"doc":{"type":"object"}}),
 "device":msg("device",{"device":c("deviceId"),"doc":{"type":"object"},"pos":c("pos")}),
 "access":msg("access",{"level":{"enum":["read","write","manage","none"]}}),
 "state":msg("state",{"state":c("notebookState")}),
 "logWithdrawn":msg("log.withdrawn",{"log":c("logId")}),
 "pace":msg("pace",{"sendEvery":{"type":"integer","minimum":500,"maximum":10000}}),
 # 17 Dec 2026: optional bx, by, h, px, py (and name on hereDown) were added to live.schema.json by hand; msg() makes every key required.
 "hereUp":msg("here",{"page":c("uuid"),"box":{"anyOf":[c("uuid"),{"type":"null"}]},"x":{"type":"number","minimum":0,"maximum":1},"y":{"type":"number","minimum":0,"maximum":1},"sharing":{"type":"boolean"}}),
 "hereDown":msg("here",{"device":c("deviceId"),"page":c("uuid"),"box":{"anyOf":[c("uuid"),{"type":"null"}]},"x":{"type":"number","minimum":0,"maximum":1},"y":{"type":"number","minimum":0,"maximum":1},"sharing":{"type":"boolean"}}),
 "gone":msg("gone",{"device":c("deviceId")}),
 "ping":msg("ping",{}),"pong":msg("pong",{}),
 "bye":msg("bye",{"reason":{"enum":["update","moved","revoked","idle","busy"]},"retryAfter":{"type":"integer","minimum":0,"maximum":86400}},["reason"]),
 "error":msg("error",{"error":c("errorCode"),"ref":{"type":"integer","minimum":0}},["error"]),
 "fromClient":{"oneOf":[L("hello"),L("push"),L("devicePut"),L("hereUp"),L("ping"),L("pong")]},
 "fromServer":{"oneOf":[L("welcome"),L("ack"),L("nack"),L("batch"),L("segment"),L("caughtUp"),L("device"),L("access"),L("state"),L("logWithdrawn"),L("pace"),L("hereDown"),L("gone"),L("ping"),L("pong"),L("bye"),L("error")]},
}
write('live',live,title="Live connection messages and frame headers (spec 15 §6, §7, §10)")

page=lambda item: obj({"items":{"type":"array","maxItems":100,"items":item},"next":{"anyOf":[c("text"),{"type":"null"}]}})
person=obj({"id":c("uuid"),"name":c("name"),"role":c("role"),"status":{"enum":["pending","active","suspended","erased"]},"memberId":{"anyOf":[{"type":"string","maxLength":64},{"type":"null"}]},"email":{"anyOf":[{"type":"string","maxLength":254},{"type":"null"}]},"storageLimit":{"anyOf":[c("count"),{"type":"null"}]},"used":c("count"),"lastSeen":{"anyOf":[c("time"),{"type":"null"}]},"spaces":c("count")},["id","name","role","status"])
mgmt={
 "org":obj({"id":c("uuid"),"name":c("name"),"kind":{"enum":["school","business"]},"timeZone":c("text"),"locale":c("text"),"state":{"enum":["setup","active","moving","moved"]}},["id","name","kind","timeZone","state"]),
 "orgPatch":obj({"name":c("name"),"kind":{"enum":["school","business"]},"timeZone":c("text"),"locale":c("text"),"confirm":c("text")},[]),
 "settings":{"type":"object","description":"Setting key -> {value, default, changed}. Keys are server design 02 §2","additionalProperties":obj({"value":{},"default":{},"changed":{"type":"boolean"}})},
 "settingsPatch":{"type":"object","maxProperties":64,"properties":{"confirm":c("text")},"additionalProperties":{}},
 "person":person,"people":page(person),
 "personPatch":obj({"name":c("name"),"role":c("role"),"memberId":{"anyOf":[{"type":"string","maxLength":64},{"type":"null"}]},"email":{"anyOf":[{"type":"string","maxLength":254},{"type":"null"}]},"storageLimit":{"anyOf":[c("count"),{"type":"null"}]},"confirm":c("text")},[]),
 "erase":obj({"what":{"enum":["everything","nameOnly"]},"confirm":c("text")}),
 "signInCode":obj({"code":c("shortCode"),"link":{"type":"string","maxLength":512},"expires":c("time"),"replaces":{"anyOf":[obj({"device":c("deviceId"),"label":c("name")}),{"type":"null"}]}}),
 "request":obj({"id":c("uuid"),"scope":{"enum":["staff","space"]},"space":{"anyOf":[c("uuid"),{"type":"null"}]},"name":c("name"),"memberId":{"anyOf":[{"type":"string","maxLength":64},{"type":"null"}]},"platform":c("platform"),"created":c("time"),"rosterMatch":{"anyOf":[{"type":"null"},obj({"memberId":{"type":"string","maxLength":64},"name":c("name"),"exact":{"type":"boolean"}})]}},["id","scope","name","platform","created"]),
 "code":obj({"id":c("uuid"),"scope":{"enum":["staff","space","device"]},"space":{"anyOf":[c("uuid"),{"type":"null"}]},"short":c("shortCode"),"link":{"type":"string","maxLength":512},"state":{"enum":["active","paused","replaced","used"]},"expires":{"anyOf":[c("time"),{"type":"null"}]}},["id","scope","short","state"]),
 "space":obj({"id":c("uuid"),"name":c("name"),"color":c("color"),"layout":{"enum":["class","team","team-private"]},"joinMode":{"enum":["approve","open"]},"joinClosesAt":{"anyOf":[c("time"),{"type":"null"}]},"joinLimit":{"anyOf":[c("count"),{"type":"null"}]},"options":{"type":"object"},"state":{"enum":["active","archived","deleted"]},"leads":{"type":"array","maxItems":100,"items":c("uuid")},"members":c("count")},["id","name","color","layout","joinMode","state"]),
 "spaceCreate":obj({"name":c("name"),"color":c("color"),"layout":{"enum":["class","team","team-private"]},"joinMode":{"enum":["approve","open"]}},["name","color","layout"]),
 "member":obj({"person":c("uuid"),"name":c("name"),"spaceRole":c("spaceRole"),"nickname":{"anyOf":[c("name"),{"type":"null"}]},"memberId":{"anyOf":[{"type":"string","maxLength":64},{"type":"null"}]},"opened":{"anyOf":[c("time"),{"type":"null"}]}},["person","name","spaceRole"]),
 "memberAdd":{"oneOf":[obj({"person":c("uuid"),"spaceRole":c("spaceRole")}),obj({"memberId":{"type":"string","maxLength":64},"spaceRole":c("spaceRole")})]},
 "handover":obj({"to":c("uuid"),"confirm":c("text")}),
 "grant":obj({"subject":{"type":"string","pattern":"^(person:[0-9a-f-]{36}|space:[0-9a-f-]{36}:(lead|member)|group:[0-9a-f-]{36})$"},"level":c("level")}),
 "grants":obj({"grants":{"type":"array","maxItems":1000,"items":h("grant")}}),
 "usage":obj({"total":c("count"),"byPerson":{"type":"array","maxItems":100,"items":obj({"person":c("uuid"),"bytes":c("count")})},"byNotebook":{"type":"array","maxItems":100,"items":obj({"notebook":c("uuid"),"bytes":c("count")})}}),
 "auditEntry":obj({"at":c("time"),"actor":{"anyOf":[c("uuid"),{"type":"null"}]},"action":{"type":"string","pattern":"^[a-z]+(\\.[a-z-]+)+$"},"target":c("text"),"detail":{"type":"object"}}),
 "updates":obj({"auto":{"type":"boolean"},"time":{"type":"string","pattern":"^([01][0-9]|2[0-3]):[0-5][0-9]$"},"version":c("version"),"available":{"anyOf":[obj({"version":c("version"),"urgent":{"type":"boolean"},"notes":c("text")}),{"type":"null"}]},"history":{"type":"array","maxItems":100,"items":obj({"at":c("time"),"kind":{"enum":["checked","downloaded","verified","installed","rolled-back","failed","skipped"]},"version":{"anyOf":[c("version"),{"type":"null"}]},"urgent":{"type":"boolean"},"detail":c("text")})}}),
 "updatesPatch":obj({"auto":{"type":"boolean"},"time":{"type":"string","pattern":"^([01][0-9]|2[0-3]):[0-5][0-9]$"},"confirm":c("text")},[]),
 "pendingAction":obj({"id":c("uuid"),"action":{"enum":["move","remove"]},"by":c("uuid"),"created":c("time"),"expires":c("time")}),
}
write('management',mgmt,title="Management API bodies (spec 15 §12)")

arch={
 "archive":obj({"format":{"const":1},"org":c("uuid"),"server":c("version"),"createdAt":c("time")}),
 "notebookMeta":obj({"id":c("uuid"),"kind":c("notebookKind"),"title":c("name"),"space":{"anyOf":[c("uuid"),{"type":"null"}]},"state":c("notebookState"),"lastPos":c("pos"),"epoch":c("text"),
   "logs":{"type":"array","items":obj({"log":c("logId"),"device":c("deviceId"),"person":{"anyOf":[c("uuid"),{"type":"null"}]},"origin":{"enum":["live","import","import-copy"]},"lastSeq":c("count")})}}),
 "moveBegin":obj({"org":c("uuid"),"fromServer":c("version"),"protocol":{"type":"integer","minimum":1}}),
 "moveCheck":obj({"notebooks":{"type":"object","additionalProperties":obj({"lastPos":c("pos"),"digest":c("digest")})}}),
}
write('archive',arch,title="Server-to-server moves and the organisation archive (spec 15 §16)")
print(sorted(os.listdir(OUT)))
