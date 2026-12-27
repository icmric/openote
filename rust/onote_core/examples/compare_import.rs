// Compare what the importer reads from a notebook served online (alternative packaging,
// a folder of `.one` files) with what it reads from the same notebook exported by OneNote
// on a desktop (`.onepkg`). Differences are listed by position only, never by content:
//
//   cargo run --release --example compare_import -- <folder of .one files> <notebook.onepkg>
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

fn main() {
    let mut args = std::env::args().skip(1);
    let folder = PathBuf::from(args.next().expect("usage: compare_import <folder> <file.onepkg>"));
    let pkg = args.next().expect("usage: compare_import <folder> <file.onepkg>");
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
    let mut files = Vec::new();
    walk(&folder, &folder, &mut files);
    files.sort();
    let mut total = Diffs::default();
    for f in files {
        let rel = f.to_string_lossy().replace('\\', "/");
        let key = rel.trim_end_matches(".one").to_string();
        let online: Value =
            serde_json::from_str(&import_one_json(&std::fs::read(folder.join(&f)).unwrap())).unwrap();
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
