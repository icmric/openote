// Compare what the importer reads from a notebook served online (alternative packaging,
// a folder of `.one` files) with what it reads from the same notebook exported by OneNote
// on a desktop (`.onepkg`). Differences are listed by position only, never by content:
//
//   cargo run --release --example compare_import -- <folder of .one files> <notebook.onepkg>
//
// When the online files and the export are on different devices, make a fingerprint on
// the device that has the online files, then compare it on the other. A fingerprint holds
// positions, kinds and hashes of text, never the text. Short text can be guessed from a
// hash, so keep the fingerprint file private and out of any repository.
//
//   compare_import --write-fp <fingerprint.json> <folder of .one files>
//   compare_import --fp <fingerprint.json or .json.gz> <notebook.onepkg>
//
// Floats within a pixel count as equal; text is compared as given.
use onote_core::onenote::import_one_json;
use onote_core::onepkg::import_onepkg_json;
use serde_json::Value;
use std::collections::BTreeMap;
use std::path::{Path, PathBuf};

fn walk(dir: &Path, base: &Path, out: &mut Vec<PathBuf>) {
    let Ok(rd) = std::fs::read_dir(dir) else { return };
    for e in rd.flatten() {
        let p = e.path();
        if p.is_dir() {
            walk(&p, base, out);
        } else if p.extension().map(|x| x == "one").unwrap_or(false) {
            out.push(p.strip_prefix(base).unwrap().to_path_buf());
        }
    }
}

#[derive(Default)]
struct Diffs {
    by_kind: BTreeMap<String, usize>,
    examples: Vec<String>,
}
impl Diffs {
    fn note(&mut self, kind: &str, at: &str, detail: String) {
        *self.by_kind.entry(kind.to_string()).or_default() += 1;
        if self.examples.len() < 60 {
            self.examples.push(format!("{kind} @ {at}: {detail}"));
        }
    }
}

fn cmp(a: &Value, b: &Value, at: &str, d: &mut Diffs) {
    match (a, b) {
        (Value::Number(x), Value::Number(y)) => {
            let (x, y) = (x.as_f64().unwrap_or(0.0), y.as_f64().unwrap_or(0.0));
            if (x - y).abs() > 1.0 {
                d.note("number", at, format!("{x:.1} vs {y:.1}"));
            }
        }
        (Value::String(x), Value::String(y)) => {
            if x != y {
                let i = x.chars().zip(y.chars()).position(|(p, q)| p != q).unwrap_or(x.len().min(y.len()));
                d.note("text", at, format!("len {} vs {}, first difference at char {i}", x.len(), y.len()));
            }
        }
        (Value::Array(x), Value::Array(y)) => {
            if x.len() != y.len() {
                d.note("count", at, format!("{} vs {}", x.len(), y.len()));
            }
            for (i, (p, q)) in x.iter().zip(y).enumerate() {
                cmp(p, q, &format!("{at}[{i}]"), d);
            }
        }
        (Value::Object(x), Value::Object(y)) => {
            for (k, v) in x {
                match y.get(k) {
                    Some(w) => cmp(v, w, &format!("{at}.{k}"), d),
                    None => d.note("missing-in-package", at, k.clone()),
                }
            }
            for k in y.keys() {
                if !x.contains_key(k) {
                    d.note("missing-online", at, k.clone());
                }
            }
        }
        _ => {
            if a != b {
                d.note("value", at, "different kind or value".into());
            }
        }
    }
}

fn hash(s: &str) -> u64 {
    let mut h: u64 = 0xcbf29ce484222325;
    for b in s.bytes() {
        h = (h ^ b as u64).wrapping_mul(0x100000001b3);
    }
    h
}

/// Replace every string by its length and hash.
fn fingerprint(v: &Value) -> Value {
    match v {
        Value::String(s) => Value::String(format!("fp:{}:{:016x}", s.len(), hash(s))),
        Value::Array(a) => Value::Array(a.iter().map(fingerprint).collect()),
        Value::Object(o) => Value::Object(o.iter().map(|(k, v)| (k.clone(), fingerprint(v))).collect()),
        other => other.clone(),
    }
}

fn load_package(pkg: &str) -> BTreeMap<String, Value> {
    let pkg_json: Value =
        serde_json::from_str(&import_onepkg_json(&std::fs::read(pkg).expect("read onepkg"))).unwrap();
    let mut package: BTreeMap<String, Value> = BTreeMap::new();
    for s in pkg_json["sections"].as_array().cloned().unwrap_or_default() {
        let name = s["name"].as_str().unwrap_or("").to_string();
        let key = match s["group"].as_str() {
            Some(g) if !g.is_empty() => format!("{g}/{name}"),
            _ => name,
        };
        package.insert(key, s["section"].clone());
    }
    package
}

fn load_online(folder: &Path) -> BTreeMap<String, Value> {
    let mut files = Vec::new();
    walk(folder, folder, &mut files);
    files.sort();
    let mut out = BTreeMap::new();
    for f in files {
        let rel = f.to_string_lossy().replace('\\', "/");
        let key = rel.trim_end_matches(".one").to_string();
        let v: Value = serde_json::from_str(&import_one_json(&std::fs::read(folder.join(&f)).unwrap())).unwrap();
        out.insert(key, v);
    }
    out
}

fn main() {
    let mut args: Vec<String> = std::env::args().skip(1).collect();
    let usage = "usage: compare_import <folder> <file.onepkg> | --write-fp <out.json> <folder> | --fp <fp.json> <file.onepkg>";
    let (online, package, hashed) = if args.first().map(|a| a == "--write-fp").unwrap_or(false) {
        if args.len() != 3 {
            panic!("{usage}");
        }
        let online = load_online(Path::new(&args[2]));
        let fp: BTreeMap<String, Value> = online.iter().map(|(k, v)| (k.clone(), fingerprint(v))).collect();
        std::fs::write(&args[1], serde_json::to_string(&fp).unwrap()).expect("write fingerprint");
        println!("wrote {} sections", fp.len());
        return;
    } else if args.first().map(|a| a == "--fp").unwrap_or(false) {
        if args.len() != 3 {
            panic!("{usage}");
        }
        let raw = std::fs::read(&args[1]).expect("read fingerprint");
        let raw = if raw.starts_with(&[0x1f, 0x8b]) {
            let mut out = Vec::new();
            std::io::Read::read_to_end(&mut flate2::read::GzDecoder::new(&raw[..]), &mut out).expect("unzip fingerprint");
            out
        } else {
            raw
        };
        let online: BTreeMap<String, Value> = serde_json::from_slice(&raw).expect("fingerprint file");
        let package: BTreeMap<String, Value> =
            load_package(&args[2]).into_iter().map(|(k, v)| (k, fingerprint(&v))).collect();
        (online, package, true)
    } else {
        if args.len() != 2 {
            panic!("{usage}");
        }
        let pkg = args.pop().unwrap();
        (load_online(Path::new(&args[0])), load_package(&pkg), false)
    };
    let _ = hashed;
    let mut total = Diffs::default();
    for (key, online) in online {
        let Some(pk) = package.get(&key) else {
            println!("{key}: not in the package");
            continue;
        };
        let mut d = Diffs::default();
        let (pa, pb) = (online["pages"].as_array().cloned().unwrap_or_default(), pk["pages"].as_array().cloned().unwrap_or_default());
        if pa.len() != pb.len() {
            d.note("page-count", &key, format!("{} vs {}", pa.len(), pb.len()));
        }
        for (i, (a, b)) in pa.iter().zip(&pb).enumerate() {
            cmp(a, b, &format!("p{i}"), &mut d);
        }
        let n: usize = d.by_kind.values().sum();
        println!("{key}: pages {} vs {}, {} differences {:?}", pa.len(), pb.len(), n, d.by_kind);
        for e in d.examples.iter().take(8) {
            println!("    {e}");
        }
        for (k, v) in d.by_kind {
            *total.by_kind.entry(k).or_default() += v;
        }
    }
    println!("TOTAL {:?}", total.by_kind);
}
