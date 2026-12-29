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

// A throwaway developer tool kept for private comparisons, not shipped code.
#![allow(clippy::all, dead_code)]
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


use std::collections::HashMap;

struct Stroke { x: Vec<f64>, y: Vec<f64> }
fn strokes(p: &Value) -> Vec<Stroke> {
    let f = |v: &Value| v.as_array().map(|a| a.iter().map(|n| n.as_f64().unwrap_or(0.0)).collect::<Vec<_>>()).unwrap_or_default();
    p["ink"].as_array().map(|a| a.iter().map(|s| Stroke { x: f(&s["x"]), y: f(&s["y"]) }).collect()).unwrap_or_default()
}
fn sig(s: &Stroke) -> u64 {
    let mut h = 0xcbf29ce484222325u64;
    if s.x.is_empty() { return h; }
    for i in 0..s.x.len() {
        let a = (s.x[i] - s.x[0]).round() as i64;
        let b = (s.y[i] - s.y[0]).round() as i64;
        for v in [a, b] { h = (h ^ (v as u64)).wrapping_mul(0x100000001b3); }
    }
    h
}
fn asig(s: &Stroke) -> u64 {
    let mut h = 0xcbf29ce484222325u64;
    for i in 0..s.x.len() { for v in [s.x[i].round() as i64, s.y[i].round() as i64] { h = (h ^ (v as u64)).wrapping_mul(0x100000001b3); } }
    h
}
fn close(a: &Stroke, b: &Stroke, tol: f64) -> bool {
    a.x.len() == b.x.len() && !a.x.is_empty() && (0..a.x.len()).all(|i| {
        ((a.x[i] - a.x[0]) - (b.x[i] - b.x[0])).abs() <= tol && ((a.y[i] - a.y[0]) - (b.y[i] - b.y[0])).abs() <= tol })
}
fn norm_ws(s: &str) -> String { s.split_whitespace().collect::<Vec<_>>().join(" ") }
fn strip_links(s: &str) -> String {
    // [text](url) -> text ; <url> dropped
    let mut out = String::new(); let cs: Vec<char> = s.chars().collect(); let mut i = 0;
    while i < cs.len() {
        if cs[i] == '[' {
            if let Some(j) = cs[i..].iter().position(|&c| c == ']') {
                let j = i + j;
                if j + 1 < cs.len() && cs[j + 1] == '(' {
                    if let Some(k) = cs[j..].iter().position(|&c| c == ')') {
                        out.extend(&cs[i + 1..j]); i = j + k + 1; continue;
                    }
                }
            }
        }
        out.push(cs[i]); i += 1;
    }
    out
}
fn alnum(s: &str) -> String { s.chars().filter(|c| c.is_alphanumeric()).collect::<String>().to_lowercase() }
fn pct(v: &mut Vec<f64>, q: f64) -> f64 { if v.is_empty() { return 0.0; } v.sort_by(|a, b| a.partial_cmp(b).unwrap()); v[((v.len() - 1) as f64 * q) as usize] }

fn left_orig_for(b2: &[String], key: &str, f: &dyn Fn(&str) -> String) -> String { b2.iter().find(|s| f(s) == key).cloned().unwrap_or_default() }
fn main() {
    let a: Vec<String> = std::env::args().skip(1).collect();
    let online = load_online(Path::new(&a[0]));
    let package = load_package(&a[1]);
    println!("section | pages L/E | guid-matched | L-only | E-only | same order | strokes L/E | exact-shape | near-shape | L-unpaired | E-unpaired | shift px median/p95/max | pages w/ one offset | boxes L/E | box same | box ws-only | box links-only | box punct/split | box words differ | box L-unpaired | box E-unpaired | images L/E");
    let bin: std::collections::HashSet<String> = online.iter().filter(|(k, _)| k.contains("RecycleBin")).flat_map(|(_, v)| v["pages"].as_array().cloned().unwrap_or_default()).map(|p| p["guid"].as_str().unwrap_or("").to_string()).collect();
    println!("recycle-bin pages in the link import: {}", bin.len());
    for (k, v) in online.iter().filter(|(k, _)| k.contains("RecycleBin")) { for p in v["pages"].as_array().cloned().unwrap_or_default() { println!("  bin page in {k}: boxes {}, ink {}, images {}", p["boxes"].as_array().map(|x| x.len()).unwrap_or(0), p["ink"].as_array().map(|x| x.len()).unwrap_or(0), p["images"].as_array().map(|x| x.len()).unwrap_or(0)); } }
    for (key, l) in &online {
        let Some(e) = package.get(key) else { println!("{key}: not in export"); continue };
        let lp = l["pages"].as_array().cloned().unwrap_or_default();
        let ep = e["pages"].as_array().cloned().unwrap_or_default();
        let eg: HashMap<String, usize> = ep.iter().enumerate().map(|(i, p)| (p["guid"].as_str().unwrap_or("").to_string(), i)).collect();
        let lg: HashMap<String, usize> = lp.iter().enumerate().map(|(i, p)| (p["guid"].as_str().unwrap_or("").to_string(), i)).collect();
        let mut pairs: Vec<(usize, usize)> = vec![];
        for (i, p) in lp.iter().enumerate() { if let Some(&j) = eg.get(p["guid"].as_str().unwrap_or("")) { pairs.push((i, j)); } }
        let l_only = lp.len() - pairs.len();
        let e_only = ep.iter().filter(|p| !lg.contains_key(p["guid"].as_str().unwrap_or(""))).count();
        let same_order = pairs.windows(2).all(|w| w[0].1 < w[1].1);
        let (mut sl, mut se, mut exact, mut near, mut lun, mut eun) = (0usize, 0usize, 0usize, 0usize, 0usize, 0usize);
        let mut shifts: Vec<f64> = vec![]; let mut one_offset = 0usize; let mut pages_with_ink = 0usize;
        let (mut bl, mut be, mut bsame, mut bws, mut blink, mut bpunct, mut bwords, mut blun, mut beun) = (0usize,0,0,0,0,0,0,0,0);
        let (mut il, mut ie) = (0usize, 0usize);
        for &(i, j) in &pairs {
            let (pl, pe) = (&lp[i], &ep[j]);
            il += pl["images"].as_array().map(|x| x.len()).unwrap_or(0); ie += pe["images"].as_array().map(|x| x.len()).unwrap_or(0);
            let (s1, s2) = (strokes(pl), strokes(pe));
            sl += s1.len(); se += s2.len();
            let mut by: HashMap<u64, Vec<usize>> = HashMap::new();
            for (k, s) in s2.iter().enumerate() { by.entry(sig(s)).or_default().push(k); }
            let mut used = vec![false; s2.len()]; let mut unpaired1 = vec![];
            let mut offs: Vec<(i64, i64)> = vec![]; let mut page_shifts = vec![];
            for (k, s) in s1.iter().enumerate() {
                if let Some(c) = by.get_mut(&sig(s)) { if let Some(m) = c.pop() {
                    used[m] = true; exact += 1;
                    let (dx, dy) = (s.x[0] - s2[m].x[0], s.y[0] - s2[m].y[0]);
                    page_shifts.push((dx * dx + dy * dy).sqrt()); offs.push((dx.round() as i64, dy.round() as i64)); continue; } }
                unpaired1.push(k);
            }
            // near: same point count, within 2px, among unused
            let mut by_n: HashMap<usize, Vec<usize>> = HashMap::new();
            for (k, s) in s2.iter().enumerate() { if !used[k] { by_n.entry(s.x.len()).or_default().push(k); } }
            for k in unpaired1 {
                let s = &s1[k]; let mut got = false;
                if let Some(c) = by_n.get_mut(&s.x.len()) {
                    if let Some(pos) = c.iter().position(|&m| !used[m] && close(s, &s2[m], 2.5)) {
                        let m = c.swap_remove(pos); used[m] = true; near += 1; got = true;
                        let (dx, dy) = (s.x[0] - s2[m].x[0], s.y[0] - s2[m].y[0]);
                        page_shifts.push((dx * dx + dy * dy).sqrt()); offs.push((dx.round() as i64, dy.round() as i64));
                    }
                }
                if !got { lun += 1; }
            }
            eun += used.iter().filter(|u| !**u).count();
            if !s1.is_empty() { pages_with_ink += 1; }
            if !offs.is_empty() {
                let mut cnt: HashMap<(i64, i64), usize> = HashMap::new();
                for o in &offs { *cnt.entry(*o).or_default() += 1; }
                let top = cnt.values().max().unwrap();
                if *top * 100 >= offs.len() * 95 { one_offset += 1; }
            }
            shifts.extend(page_shifts);
            // boxes
            let bx = |p: &Value| p["boxes"].as_array().map(|a| a.iter().map(|b| b["markdown"].as_str().unwrap_or("").to_string()).collect::<Vec<_>>()).unwrap_or_default();
            let (b1, b2) = (bx(pl), bx(pe)); bl += b1.len(); be += b2.len();
            let mut left: Vec<Option<&String>> = b2.iter().map(Some).collect();
            let mut rest1 = vec![];
            for t in &b1 { if let Some(p) = left.iter().position(|o| o.map(|s| s == t).unwrap_or(false)) { left[p] = None; bsame += 1; } else { rest1.push(t); } }
            for t in rest1 {
                let stages: [(&str, Box<dyn Fn(&str) -> String>); 3] = [("ws", Box::new(norm_ws)), ("link", Box::new(|s| norm_ws(&strip_links(s)))), ("punct", Box::new(alnum))];
                let mut done = false;
                for (name, f) in stages.iter() {
                    let ft = f(t);
                    if let Some(p) = left.iter().position(|o| o.map(|s| f(s) == ft).unwrap_or(false)) {
                        left[p] = None; done = true;
                        if *name == "link" && std::env::var("SHAPES").is_ok() { let sh = |x: &str| x.chars().map(|c| if c.is_alphabetic() { 'a' } else if c.is_numeric() { '0' } else { c }).collect::<String>(); let o = left_orig_for(&b2, f(t).as_str(), &f); println!("   shape L: {}\n   shape E: {}", sh(&t.chars().take(160).collect::<String>()), sh(&o.chars().take(160).collect::<String>())); }
                        match *name { "ws" => bws += 1, "link" => blink += 1, _ => bpunct += 1 }
                        break;
                    }
                }
                if !done {
                    // words differ: pair with the most similar remaining box by shared alnum prefix length
                    let at = alnum(t);
                    let best = left.iter().enumerate().filter_map(|(k, o)| o.map(|s| (k, alnum(s)))).max_by_key(|(_, s)| at.chars().zip(s.chars()).take_while(|(x, y)| x == y).count());
                    match best { Some((k, s)) if at.chars().zip(s.chars()).take_while(|(x, y)| x == y).count() >= 5 => { left[k] = None; bwords += 1; } _ => blun += 1 }
                }
            }
            beun += left.iter().filter(|o| o.is_some()).count();
        }
        let _ = pages_with_ink;
        // second pass: stroke order, moved strokes, page offsets, box + image geometry, L-only pages
        {
            let (mut moved1, mut moved10, mut order_ok, mut order_n, mut off_pages, mut off_max) = (0usize, 0usize, 0usize, 0usize, 0usize, 0f64);
            let (mut bmove, mut bn, mut imgsame, mut imgn, mut imgmove, mut imgsize) = (0usize, 0usize, 0usize, 0usize, 0usize, 0usize);
            for &(i, j) in &pairs {
                let (pl, pe) = (&lp[i], &ep[j]);
                let (s1, s2) = (strokes(pl), strokes(pe));
                let mut by: HashMap<u64, Vec<usize>> = HashMap::new();
                for (k, s) in s2.iter().enumerate() { by.entry(sig(s)).or_default().push(k); }
                for v in by.values_mut() { v.reverse(); }
                let mut prev: Option<usize> = None; let mut pg_off = false;
                for s in &s1 {
                    if let Some(m) = by.get_mut(&sig(s)).and_then(|c| c.pop()) {
                        let d = ((s.x[0] - s2[m].x[0]).powi(2) + (s.y[0] - s2[m].y[0]).powi(2)).sqrt();
                        if d > 1.0 { moved1 += 1; pg_off = true; } if d > 10.0 { moved10 += 1; } if d > off_max { off_max = d; }
                        order_n += 1; if prev.map(|p| m > p).unwrap_or(true) { order_ok += 1; } prev = Some(m);
                    }
                }
                if pg_off { off_pages += 1; }
                let fnum = |v: &Value, k: &str| v[k].as_f64().unwrap_or(0.0);
                let (b1, b2) = (pl["boxes"].as_array().cloned().unwrap_or_default(), pe["boxes"].as_array().cloned().unwrap_or_default());
                for (a, b) in b1.iter().zip(&b2) { bn += 1; if (fnum(a,"x")-fnum(b,"x")).abs() > 1.0 || (fnum(a,"y")-fnum(b,"y")).abs() > 1.0 || (fnum(a,"w")-fnum(b,"w")).abs() > 1.0 { bmove += 1; } }
                let (i1, i2) = (pl["images"].as_array().cloned().unwrap_or_default(), pe["images"].as_array().cloned().unwrap_or_default());
                for a in &i1 { imgn += 1;
                    let h = hash(a["data_base64"].as_str().unwrap_or(""));
                    if let Some(b) = i2.iter().find(|b| hash(b["data_base64"].as_str().unwrap_or("")) == h) {
                        imgsame += 1;
                        if (fnum(a,"x")-fnum(b,"x")).abs() > 1.0 || (fnum(a,"y")-fnum(b,"y")).abs() > 1.0 { imgmove += 1; }
                        if (fnum(a,"disp_w")-fnum(b,"disp_w")).abs() > 1.0 || (fnum(a,"disp_h")-fnum(b,"disp_h")).abs() > 1.0 { imgsize += 1; }
                    }
                }
            }
            // absolute check and box geometry matched by text
            let (mut abs_ok, mut abs_n, mut bg_ok, mut bg_n, mut bg_dx, mut bg_dw) = (0usize, 0usize, 0usize, 0usize, 0f64, 0f64);
            for &(i, j) in &pairs {
                let (s1, s2) = (strokes(&lp[i]), strokes(&ep[j]));
                let mut m: HashMap<u64, usize> = HashMap::new();
                for s in &s2 { *m.entry(asig(s)).or_default() += 1; }
                for s in &s1 { abs_n += 1; if let Some(c) = m.get_mut(&asig(s)) { if *c > 0 { *c -= 1; abs_ok += 1; } } }
                let (b1, b2) = (lp[i]["boxes"].as_array().cloned().unwrap_or_default(), ep[j]["boxes"].as_array().cloned().unwrap_or_default());
                for a in &b1 { let gap = |b: &&Value| { let d = |k: &str| (a[k].as_f64().unwrap_or(0.0) - b[k].as_f64().unwrap_or(0.0)).abs(); d("x") + d("y") + d("w") };
                    if let Some(b) = b2.iter().filter(|b| b["markdown"] == a["markdown"]).min_by(|p, q| gap(p).partial_cmp(&gap(q)).unwrap()) { bg_n += 1;
                    let d = |k: &str| (a[k].as_f64().unwrap_or(0.0) - b[k].as_f64().unwrap_or(0.0)).abs();
                    if d("x") <= 1.0 && d("y") <= 1.0 && d("w") <= 1.0 { bg_ok += 1; } else { bg_dx = bg_dx.max(d("x").max(d("y"))); bg_dw = bg_dw.max(d("w")); } } }
            }
            println!("  >> strokes at the same place in both {abs_ok}/{abs_n}; boxes with same text at same place/width {bg_ok}/{bg_n} (largest position gap {bg_dx:.0}, width gap {bg_dw:.0})");
            println!("  >> strokes moved>1px {moved1}, >10px {moved10}, pages with a moved stroke {off_pages}, max move {off_max:.0}; stroke order kept {order_ok}/{order_n}; boxes moved/resized {bmove}/{bn}; images same pixels {imgsame}/{imgn}, moved {imgmove}, resized {imgsize}");
            for (i, p) in lp.iter().enumerate() {
                if !eg.contains_key(p["guid"].as_str().unwrap_or("")) {
                    { let st = strokes(p); let mut all: std::collections::HashSet<u64> = Default::default(); for (_, q) in ep.iter().enumerate() { for x in strokes(q) { all.insert(asig(&x)); } }
                      let dup = st.iter().filter(|x| all.contains(&asig(x))).count(); println!("  >> L-only page strokes also on an export page: {dup}/{}", st.len()); }
                    println!("  >> L-only page in the recycle bin: {}", bin.contains(p["guid"].as_str().unwrap_or("")));
                    println!("  >> L-only page at position {} of {}: boxes {}, ink {}, images {}", i + 1, lp.len(),
                        p["boxes"].as_array().map(|x| x.len()).unwrap_or(0), p["ink"].as_array().map(|x| x.len()).unwrap_or(0), p["images"].as_array().map(|x| x.len()).unwrap_or(0));
                }
            }
        }
        let n = shifts.len(); let mut sh = shifts.clone();
        println!("{key} | {}/{} | {} | {} | {} | {} | {}/{} | {} | {} | {} | {} | {:.1}/{:.1}/{:.1} (n={n}) | {}/{} | {}/{} | {} | {} | {} | {} | {} | {} | {} | {}/{}",
            lp.len(), ep.len(), pairs.len(), l_only, e_only, same_order, sl, se, exact, near, lun, eun,
            pct(&mut sh, 0.5), pct(&mut sh, 0.95), pct(&mut sh, 1.0), one_offset, pages_with_ink, bl, be, bsame, bws, blink, bpunct, bwords, blun, beun, il, ie);
    }
}
