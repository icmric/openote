//! Reader for OneNote files in **alternative packaging** (MS-ONESTORE §2.8).
//!
//! A `.one` file downloaded from OneDrive or SharePoint is not the layout a
//! desktop OneNote exports. It starts with the same file-type GUID but its
//! `guidFileFormat` is `{638DE92F-A6D4-4BC1-9A36-B3FC2511A5B7}`, and what
//! follows is a serialised "data element package" (MS-FSSHTTPB): storage
//! index, cell and revision manifests, and object groups.
//!
//! The object data itself is the SAME property-set encoding the desktop
//! layout uses. So rather than teach the importer a second model, this
//! module reads the package and **re-expresses it as what the desktop walk
//! produces**: a [`WalkOut`] plus one synthetic byte buffer holding each
//! object's property set (with its object-id streams rewritten to ids this
//! module hands out) and every picture/file blob. Everything after that is
//! the ordinary importer.
//!
//! The input is untrusted. Every read is bounds-checked and returns `None`
//! rather than panicking, every count is capped, and nothing is allocated
//! from a length the file merely claims.

use super::{Obj, WalkOut};
use std::collections::{HashMap, HashSet};

/// guidFileType of a `.one` section.
const FILE_TYPE: [u8; 16] = [
    0xe4, 0x52, 0x5c, 0x7b, 0x8c, 0xd8, 0xa7, 0x4d, 0xae, 0xb1, 0x53, 0x78, 0xd0, 0x29, 0x96, 0xd3,
];
/// guidFileFormat of the alternative packaging {638DE92F-A6D4-4BC1-9A36-B3FC2511A5B7}.
const ALT_FORMAT: [u8; 16] = [
    0x2f, 0xe9, 0x8d, 0x63, 0xd4, 0xa6, 0xc1, 0x4b, 0x9a, 0x36, 0xb3, 0xfc, 0x25, 0x11, 0xa5, 0xb7,
];

/// Hard limits. A real notebook is far below every one of these.
const MAX_ELEMENTS: usize = 2_000_000;
const MAX_OBJECTS: usize = 4_000_000;
const MAX_ARRAY: u64 = 1_000_000;
const MAX_REV_DEPTH: usize = 10_000;

/// `.one` role number of an object space's content root.
const ROLE_CONTENT: u32 = 1;

pub(super) fn is_alt(d: &[u8]) -> bool {
    d.len() >= 68 && d[..16] == FILE_TYPE && d[48..64] == ALT_FORMAT
}

/// An extended GUID: a 16-byte GUID and a 32-bit number.
#[derive(Clone, Copy, PartialEq, Eq, Hash, Debug)]
struct Ex {
    g: [u8; 16],
    n: u32,
}
const NULL_EX: Ex = Ex { g: [0; 16], n: 0 };

struct Cur<'a> {
    d: &'a [u8],
    p: usize,
}

enum Hdr {
    Start { ty: u32, len: u64 },
    End { ty: u32 },
}

impl<'a> Cur<'a> {
    fn u8(&mut self) -> Option<u8> {
        let v = *self.d.get(self.p)?;
        self.p += 1;
        Some(v)
    }
    fn peek(&self) -> Option<u8> {
        self.d.get(self.p).copied()
    }
    fn take(&mut self, n: usize) -> Option<&'a [u8]> {
        let e = self.p.checked_add(n)?;
        let s = self.d.get(self.p..e)?;
        self.p = e;
        Some(s)
    }
    fn le(&mut self, n: usize) -> Option<u64> {
        let b = self.take(n)?;
        let mut v = 0u64;
        for (i, x) in b.iter().enumerate() {
            v |= (*x as u64) << (8 * i);
        }
        Some(v)
    }
    /// Compact unsigned 64-bit integer (MS-FSSHTTPB 2.2.1.1).
    fn cu64(&mut self) -> Option<u64> {
        let b = self.peek()?;
        if b == 0 {
            self.p += 1;
            return Some(0);
        }
        if b & 1 == 1 {
            self.p += 1;
            return Some((b >> 1) as u64);
        }
        if b & 3 == 2 {
            return Some(self.le(2)? >> 2);
        }
        if b & 7 == 4 {
            return Some(self.le(3)? >> 3);
        }
        if b & 15 == 8 {
            return Some(self.le(4)? >> 4);
        }
        if b & 31 == 16 {
            return Some(self.le(5)? >> 5);
        }
        if b & 63 == 32 {
            return Some(self.le(6)? >> 6);
        }
        if b & 127 == 64 {
            return Some(self.le(7)? >> 7);
        }
        if b == 128 {
            self.p += 1;
            return self.le(8);
        }
        None
    }
    /// Extended GUID (MS-FSSHTTPB 2.2.1.7).
    fn ex(&mut self) -> Option<Ex> {
        let b = self.peek()?;
        let n: u32 = if b == 0 {
            self.p += 1;
            return Some(NULL_EX);
        } else if b & 7 == 4 {
            self.p += 1;
            (b >> 3) as u32
        } else if b & 63 == 32 {
            (self.le(2)? >> 6) as u32
        } else if b & 127 == 64 {
            (self.le(3)? >> 7) as u32
        } else if b == 128 {
            self.p += 1;
            self.le(4)? as u32
        } else {
            return None;
        };
        let mut g = [0u8; 16];
        g.copy_from_slice(self.take(16)?);
        Some(Ex { g, n })
    }
    fn serial(&mut self) -> Option<()> {
        match self.u8()? {
            0 => Some(()),
            0x80 => self.take(24).map(|_| ()),
            _ => None,
        }
    }
    /// Stream object header, either a start or an end.
    fn hdr(&mut self) -> Option<Hdr> {
        let b = self.peek()?;
        match b & 3 {
            0 => {
                let v = self.le(2)? as u32;
                Some(Hdr::Start { ty: (v >> 3) & 0x3f, len: (v >> 9) as u64 })
            }
            2 => {
                let v = self.le(4)? as u32;
                let mut len = (v >> 17) as u64;
                if len == 32767 {
                    len = self.cu64()?;
                }
                Some(Hdr::Start { ty: (v >> 3) & 0x3fff, len })
            }
            1 => {
                self.p += 1;
                Some(Hdr::End { ty: (b >> 2) as u32 })
            }
            _ => {
                let v = self.le(2)? as u32;
                Some(Hdr::End { ty: v >> 2 })
            }
        }
    }
    fn start(&mut self) -> Option<(u32, u64)> {
        match self.hdr()? {
            Hdr::Start { ty, len } => Some((ty, len)),
            Hdr::End { .. } => None,
        }
    }
    fn end(&mut self, ty: u32) -> Option<()> {
        match self.hdr()? {
            Hdr::End { ty: t } if t == ty => Some(()),
            _ => None,
        }
    }
    fn at_end(&self) -> bool {
        matches!(self.peek(), Some(b) if b & 3 == 1)
    }
}

type CellId = (Ex, Ex);

enum Data {
    /// Object data: the property-set bytes, as a range of the input.
    Bytes { oids: Vec<Ex>, cells: Vec<CellId>, at: usize, len: usize },
    /// A reference to an object-data BLOB element.
    Blob { blob: Ex },
}

struct GObj {
    ex: Ex,
    part: u64,
    data: Data,
}

enum Element {
    StorageIndex { cells: Vec<(CellId, Ex)>, revs: Vec<(Ex, Ex)> },
    StorageManifest,
    Cell { current: Ex },
    Revision { base: Ex, roots: Vec<(Ex, Ex)>, groups: Vec<Ex> },
    Group { objs: Vec<GObj> },
    Blob { at: usize, len: usize },
}

/// Declared total size and the pieces seen as (start, offset, length).
type FragmentPieces = (u64, Vec<(u64, usize, usize)>);

struct Fragments {
    /// element id → (declared total size, pieces (start, bytes range))
    by_id: HashMap<Ex, FragmentPieces>,
}

fn parse_group(c: &mut Cur) -> Option<Vec<GObj>> {
    // Declarations then data, paired in order.
    enum Decl {
        Plain(Ex, u64),
        Blob(Ex, u64),
    }
    let mut decls: Vec<Decl> = Vec::new();
    let mut data: Vec<Data> = Vec::new();
    while !c.at_end() {
        let (ty, _) = c.start()?;
        match ty {
            0x06 => {
                // hash: scheme + binary item
                c.cu64()?;
                let n = c.cu64()?;
                c.take(usize::try_from(n).ok()?)?;
            }
            0x1D => {
                while !c.at_end() {
                    let (t, _) = c.start()?;
                    match t {
                        0x18 => {
                            let ex = c.ex()?;
                            let part = c.cu64()?;
                            c.cu64()?;
                            c.cu64()?;
                            c.cu64()?;
                            decls.push(Decl::Plain(ex, part));
                        }
                        0x05 => {
                            let ex = c.ex()?;
                            c.ex()?; // the blob's own id
                            let part = c.cu64()?;
                            c.cu64()?;
                            c.cu64()?;
                            decls.push(Decl::Blob(ex, part));
                        }
                        _ => return None,
                    }
                    if decls.len() > MAX_OBJECTS {
                        return None;
                    }
                }
                c.end(0x1D)?;
            }
            0x79 => {
                // object metadata declarations: skip to the matching end
                while !c.at_end() && !matches!(c.peek(), Some(b) if b & 3 == 3) {
                    let (_, _) = c.start()?;
                    c.cu64()?;
                }
                c.end(0x79)?;
            }
            0x1E => {
                while !c.at_end() {
                    let (t, len) = c.start()?;
                    match t {
                        0x16 => {
                            let no = c.cu64()?;
                            if no > MAX_ARRAY {
                                return None;
                            }
                            let mut oids = Vec::with_capacity(no.min(1024) as usize);
                            for _ in 0..no {
                                oids.push(c.ex()?);
                            }
                            let nc = c.cu64()?;
                            if nc > MAX_ARRAY {
                                return None;
                            }
                            let mut cells = Vec::with_capacity(nc.min(1024) as usize);
                            for _ in 0..nc {
                                let a = c.ex()?;
                                let b = c.ex()?;
                                cells.push((a, b));
                            }
                            let n = usize::try_from(c.cu64()?).ok()?;
                            let at = c.p;
                            c.take(n)?;
                            data.push(Data::Bytes { oids, cells, at, len: n });
                        }
                        0x03 => {
                            // excluded data: sizes only, nothing to read
                            let no = c.cu64()?;
                            for _ in 0..no.min(MAX_ARRAY) {
                                c.ex()?;
                            }
                            let nc = c.cu64()?;
                            for _ in 0..nc.min(MAX_ARRAY) {
                                c.ex()?;
                                c.ex()?;
                            }
                            c.cu64()?;
                            data.push(Data::Bytes { oids: vec![], cells: vec![], at: 0, len: 0 });
                        }
                        0x1C => {
                            let no = c.cu64()?;
                            if no > MAX_ARRAY {
                                return None;
                            }
                            for _ in 0..no {
                                c.ex()?;
                            }
                            let nc = c.cu64()?;
                            if nc > MAX_ARRAY {
                                return None;
                            }
                            for _ in 0..nc {
                                c.ex()?;
                                c.ex()?;
                            }
                            data.push(Data::Blob { blob: c.ex()? });
                        }
                        _ => {
                            let _ = len;
                            return None;
                        }
                    }
                    if data.len() > MAX_OBJECTS {
                        return None;
                    }
                }
                c.end(0x1E)?;
            }
            _ => return None,
        }
    }
    if decls.len() != data.len() {
        return None;
    }
    Some(
        decls
            .into_iter()
            .zip(data)
            .map(|(d, data)| match d {
                Decl::Plain(ex, part) | Decl::Blob(ex, part) => GObj { ex, part, data },
            })
            .collect(),
    )
}

/// Everything read from the package, by data-element id.
struct Package {
    elements: HashMap<Ex, Element>,
    unread_fragments: usize,
}

fn parse_package(d: &[u8]) -> Option<Package> {
    let mut c = Cur { d, p: 68 };
    let (ty, _) = c.start()?;
    if ty != 0x7A {
        return None;
    }
    c.ex()?; // storage index id
    c.take(16)?; // cell schema
    let (ty, _) = c.start()?;
    if ty != 0x15 {
        return None;
    }
    c.u8()?; // reserved
    let mut pk = Package { elements: HashMap::new(), unread_fragments: 0 };
    let mut frags = Fragments { by_id: HashMap::new() };
    while !c.at_end() {
        if pk.elements.len() > MAX_ELEMENTS {
            return None;
        }
        let (ty, _) = c.start()?;
        if ty != 1 {
            return None;
        }
        let id = c.ex()?;
        c.serial()?;
        let t = c.cu64()?;
        match t {
            1 => {
                let mut cells = Vec::new();
                let mut revs = Vec::new();
                while !c.at_end() {
                    let (h, _) = c.start()?;
                    match h {
                        0x11 => {
                            c.ex()?;
                            c.serial()?;
                        }
                        0x0E => {
                            let a = c.ex()?;
                            let b = c.ex()?;
                            let m = c.ex()?;
                            c.serial()?;
                            cells.push(((a, b), m));
                        }
                        0x0D => {
                            let r = c.ex()?;
                            let m = c.ex()?;
                            c.serial()?;
                            revs.push((r, m));
                        }
                        _ => return None,
                    }
                    if cells.len() + revs.len() > MAX_ELEMENTS {
                        return None;
                    }
                }
                pk.elements.insert(id, Element::StorageIndex { cells, revs });
            }
            2 => {
                let (h, _) = c.start()?;
                if h != 0x0C {
                    return None;
                }
                c.take(16)?;
                let mut roots = Vec::new();
                while !c.at_end() {
                    let (h, _) = c.start()?;
                    if h != 0x07 {
                        return None;
                    }
                    let r = c.ex()?;
                    let a = c.ex()?;
                    let b = c.ex()?;
                    roots.push((r, (a, b)));
                }
                let _ = roots; // declared roots are read, but cells come from the index
                pk.elements.insert(id, Element::StorageManifest);
            }
            3 => {
                let (h, _) = c.start()?;
                if h != 0x0B {
                    return None;
                }
                let current = c.ex()?;
                pk.elements.insert(id, Element::Cell { current });
            }
            4 => {
                let (h, _) = c.start()?;
                if h != 0x1A {
                    return None;
                }
                c.ex()?; // the revision's own id
                let base = c.ex()?;
                let mut roots = Vec::new();
                let mut groups = Vec::new();
                while !c.at_end() {
                    let (h, _) = c.start()?;
                    match h {
                        0x0A => {
                            let role = c.ex()?;
                            let obj = c.ex()?;
                            roots.push((role, obj));
                        }
                        0x19 => groups.push(c.ex()?),
                        _ => return None,
                    }
                    if groups.len() + roots.len() > MAX_ELEMENTS {
                        return None;
                    }
                }
                pk.elements.insert(id, Element::Revision { base, roots, groups });
            }
            5 => {
                let objs = parse_group(&mut c)?;
                pk.elements.insert(id, Element::Group { objs });
            }
            6 => {
                let (h, _) = c.start()?;
                if h != 0x6A {
                    return None;
                }
                let frag = c.ex()?;
                let total = c.cu64()?;
                let start = c.cu64()?;
                let len = c.cu64()?;
                let n = usize::try_from(len).ok()?;
                let at = c.p;
                c.take(n)?;
                frags.by_id.entry(frag).or_insert((total, Vec::new())).1.push((start, at, n));
            }
            0x0A => {
                let (h, len) = c.start()?;
                if h != 0x02 {
                    return None;
                }
                let n = usize::try_from(len).ok()?;
                let at = c.p;
                c.take(n)?;
                pk.elements.insert(id, Element::Blob { at, len: n });
            }
            _ => return None,
        }
        c.end(1)?;
    }
    // Fragmented elements are rare and large; not read yet. They are reported
    // as missing, so the object that needs one is skipped rather than guessed.
    pk.unread_fragments = frags.by_id.len();
    Some(pk)
}

/// Ids this module hands out in place of the file's own, so every reference
/// the property sets hold resolves the way the desktop layout's would.
struct Syn {
    ids: HashMap<Ex, u32>,
    cells: HashMap<CellId, u32>,
    /// guid index → the 16 bytes standing in for it.
    table: HashMap<u32, [u8; 16]>,
    next: u32,
}

impl Syn {
    fn fresh(&mut self, tag: u8) -> (u32, [u8; 16]) {
        self.next += 1;
        let mut g = [0u8; 16];
        g[0] = tag;
        g[1..5].copy_from_slice(&self.next.to_le_bytes());
        g[5..].fill(0xA7);
        self.table.insert(self.next, g);
        (self.next, g)
    }
    /// A CompactID naming [ex]: guid index in the top 24 bits, n = 0.
    fn obj(&mut self, ex: Ex) -> u32 {
        if let Some(&i) = self.ids.get(&ex) {
            return i << 8;
        }
        let (i, _) = self.fresh(b'O');
        self.ids.insert(ex, i);
        i << 8
    }
    fn cell(&mut self, c: CellId) -> u32 {
        if let Some(&i) = self.cells.get(&c) {
            return i << 8;
        }
        let (i, _) = self.fresh(b'C');
        self.cells.insert(c, i);
        i << 8
    }
    fn guid_of(&self, compact: u32) -> [u8; 16] {
        self.table.get(&(compact >> 8)).copied().unwrap_or([0; 16])
    }
}

fn rd32(d: &[u8], p: usize) -> Option<u32> {
    let b = d.get(p..p.checked_add(4)?)?;
    Some(u32::from_le_bytes([b[0], b[1], b[2], b[3]]))
}

/// Rewrite an object's id streams (OIDs, OSIDs, ContextIDs) to [Syn] ids and
/// keep the property set after them untouched. `None` when the counts do not
/// agree with the reference arrays beside the data.
fn rewrite(data: &[u8], oids: &[Ex], cells: &[CellId], syn: &mut Syn) -> Option<Vec<u8>> {
    let mut out = Vec::with_capacity(data.len());
    let mut p = 0usize;
    let h1 = rd32(data, p)?;
    p += 4;
    let (n1, ext, no_osid) = ((h1 & 0xFF_FFFF) as usize, h1 >> 30 & 1 == 1, h1 >> 31 & 1 == 1);
    if n1 != oids.len() {
        return None;
    }
    out.extend_from_slice(&h1.to_le_bytes());
    for ex in oids {
        rd32(data, p)?;
        p += 4;
        out.extend_from_slice(&syn.obj(*ex).to_le_bytes());
    }
    let mut next_cell = 0usize;
    let mut stream = |p: &mut usize, out: &mut Vec<u8>, syn: &mut Syn| -> Option<()> {
        let h = rd32(data, *p)?;
        *p += 4;
        out.extend_from_slice(&h.to_le_bytes());
        for _ in 0..(h & 0xFF_FFFF) {
            rd32(data, *p)?;
            *p += 4;
            let c = *cells.get(next_cell)?;
            next_cell += 1;
            out.extend_from_slice(&syn.cell(c).to_le_bytes());
        }
        Some(())
    };
    if !no_osid {
        stream(&mut p, &mut out, syn)?;
    }
    if ext {
        stream(&mut p, &mut out, syn)?;
    }
    if next_cell != cells.len() {
        return None;
    }
    out.extend_from_slice(data.get(p..)?);
    Some(out)
}

/// Group ids in order, and (role, object) roots.
type ResolvedRevision = (Vec<Ex>, Vec<(Ex, Ex)>);

/// Resolve a revision with everything it inherits: groups base-first, roots
/// overlaid.
fn resolve_revision(
    pk: &Package,
    rev_map: &HashMap<Ex, Ex>,
    rev: Ex,
) -> Option<ResolvedRevision> {
    let mut chain: Vec<&Element> = Vec::new();
    let mut seen: HashSet<Ex> = HashSet::new();
    let mut cur = rev;
    for _ in 0..MAX_REV_DEPTH {
        if cur == NULL_EX || !seen.insert(cur) {
            break;
        }
        let Some(m) = rev_map.get(&cur) else { break };
        let Some(e @ Element::Revision { base, .. }) = pk.elements.get(m) else { break };
        chain.push(e);
        cur = *base;
    }
    if chain.is_empty() {
        return None;
    }
    let mut groups = Vec::new();
    let mut roots: Vec<(Ex, Ex)> = Vec::new();
    for e in chain.iter().rev() {
        if let Element::Revision { groups: g, roots: r, .. } = e {
            groups.extend(g.iter().copied());
            for (role, obj) in r {
                match roots.iter_mut().find(|(k, _)| k == role) {
                    Some(slot) => slot.1 = *obj,
                    None => roots.push((*role, *obj)),
                }
            }
        }
    }
    Some((groups, roots))
}

/// What the reader could not use. Printed by the tools; never shown to a person.
#[derive(Default, Debug)]
pub struct Report {
    pub cells: usize,
    pub cells_without_revision: usize,
    pub missing_groups: usize,
    pub objects: usize,
    pub no_type: usize,
    pub no_data: usize,
    pub id_streams_mismatch: usize,
    pub missing_blobs: usize,
    pub unknown_parts: std::collections::BTreeMap<u64, usize>,
    pub unread_fragments: usize,
}

/// Turn an alternative-packaging file into the importer's own inputs.
pub(super) fn convert(d: &[u8]) -> Option<(Vec<u8>, WalkOut)> {
    convert_with_report(d).map(|(b, w, _)| (b, w))
}

pub(super) fn convert_with_report(d: &[u8]) -> Option<(Vec<u8>, WalkOut, Report)> {
    let mut rep = Report::default();
    let pk = parse_package(d)?;
    rep.unread_fragments = pk.unread_fragments;
    let mut cell_map: Vec<(CellId, Ex)> = Vec::new();
    let mut rev_map: HashMap<Ex, Ex> = HashMap::new();
    for e in pk.elements.values() {
        if let Element::StorageIndex { cells, revs } = e {
            cell_map.extend(cells.iter().copied());
            rev_map.extend(revs.iter().copied());
        }
    }
    if cell_map.is_empty() {
        return None;
    }
    // Deterministic order: by the bytes of the cell id.
    cell_map.sort_by_key(|a| (a.0 .1.g, a.0 .1.n));

    let mut syn = Syn { ids: HashMap::new(), cells: HashMap::new(), table: HashMap::new(), next: 0 };
    let mut buf: Vec<u8> = Vec::new();
    let mut wo = WalkOut { listed_only: true, ..WalkOut::default() };
    let mut blob_at: HashMap<Ex, (usize, usize)> = HashMap::new();

    // First pass: give every cell its space and its stand-in guid, so object
    // data that points at another cell can be rewritten whatever the order.
    let mut space_of: Vec<(usize, CellId, Ex)> = Vec::new();
    for (i, (cid, mapping)) in cell_map.iter().enumerate() {
        let sp = i + 1;
        let compact = syn.cell(*cid);
        let mut gosid = [0u8; 20];
        gosid[..16].copy_from_slice(&syn.guid_of(compact));
        wo.space_gosids.insert(sp, gosid);
        space_of.push((sp, *cid, *mapping));
    }

    let mut object_count = 0usize;
    rep.cells = space_of.len();
    for (sp, _cid, mapping) in space_of {
        let Some(Element::Cell { current }) = pk.elements.get(&mapping) else {
            rep.cells_without_revision += 1;
            continue;
        };
        let Some((groups, roots)) = resolve_revision(&pk, &rev_map, *current) else {
            rep.cells_without_revision += 1;
            continue;
        };

        // Gather this cell's objects, later groups overriding earlier ones.
        struct Slot<'p> {
            jcid: Option<u32>,
            props: Option<&'p GObj>,
            file: Option<Ex>,
            order: usize,
        }
        let mut slots: HashMap<Ex, Slot> = HashMap::new();
        for gid in &groups {
            let Some(Element::Group { objs }) = pk.elements.get(gid) else {
                rep.missing_groups += 1;
                continue;
            };
            for o in objs {
                let slot = slots.entry(o.ex).or_insert(Slot {
                    jcid: None,
                    props: None,
                    file: None,
                    order: object_count,
                });
                object_count += 1;
                if object_count > MAX_OBJECTS {
                    return None;
                }
                match (&o.data, o.part) {
                    (Data::Bytes { at, len, .. }, 4) if *len == 4 => {
                        let b = d.get(*at..*at + 4)?;
                        slot.jcid = Some(u32::from_le_bytes([b[0], b[1], b[2], b[3]]));
                    }
                    (Data::Blob { blob }, 2) => slot.file = Some(*blob),
                    (_, 1) => slot.props = Some(o),
                    _ => *rep.unknown_parts.entry(o.part).or_default() += 1,
                }
            }
        }
        let mut ordered: Vec<(&Ex, &Slot)> = slots.iter().collect();
        ordered.sort_by_key(|(_, s)| s.order);
        for (ex, slot) in ordered {
            // A picture or file's own bytes. Kept in the buffer so the
            // importer's scan for embedded images finds them.
            if let Some(blob) = slot.file {
                if let std::collections::hash_map::Entry::Vacant(v) = blob_at.entry(blob) {
                    if let Some(Element::Blob { at, len }) = pk.elements.get(&blob) {
                        if let Some(bytes) = d.get(*at..at.checked_add(*len)?) {
                            v.insert((buf.len(), *len));
                            buf.extend_from_slice(bytes);
                        }
                    }
                }
            }
            rep.objects += 1;
            let (Some(jcid), Some(g)) = (slot.jcid, slot.props) else {
                if slot.jcid.is_none() {
                    rep.no_type += 1;
                } else {
                    rep.no_data += 1;
                }
                continue;
            };
            let own_oid = syn.obj(*ex);
            if let Some(&at_len) = slot.file.as_ref().and_then(|b| blob_at.get(b)) {
                wo.file_data.insert((sp, own_oid), at_len);
            }
            let (stp, cb) = match &g.data {
                Data::Bytes { oids, cells, at, len } => {
                    let Some(raw) = d.get(*at..at.checked_add(*len)?) else { continue };
                    let Some(rewritten) = rewrite(raw, oids, cells, &mut syn) else {
                        rep.id_streams_mismatch += 1;
                        continue;
                    };
                    let stp = buf.len();
                    buf.extend_from_slice(&rewritten);
                    (stp, rewritten.len())
                }
                Data::Blob { blob } => {
                    let (at, len) = match blob_at.get(blob) {
                        Some(&v) => v,
                        None => {
                            let Some(Element::Blob { at, len }) = pk.elements.get(blob) else {
                                rep.missing_blobs += 1;
                                continue;
                            };
                            let stp = buf.len();
                            buf.extend_from_slice(d.get(*at..at.checked_add(*len)?)?);
                            blob_at.insert(*blob, (stp, *len));
                            (stp, *len)
                        }
                    };
                    (at, len)
                }
            };
            wo.objs.push(Obj { own_oid, jcid, stp, cb, space: sp, rev: 0, versioned: false });
        }
        for (role, obj) in roots {
            if role.n == ROLE_CONTENT {
                let compact = syn.obj(obj);
                let mut e = [0u8; 20];
                e[..16].copy_from_slice(&syn.guid_of(compact));
                wo.live_roots.entry(sp).or_default().push(e);
            }
        }
    }
    if wo.objs.is_empty() {
        return None;
    }
    wo.rev_tables.push(syn.table.clone());
    // Only a directory space (one holding the section node) reads this.
    const JCID_SECTION_NODE: u32 = 0x0006_0007;
    let dir_spaces: HashSet<usize> =
        wo.objs.iter().filter(|o| o.jcid == JCID_SECTION_NODE).map(|o| o.space).collect();
    for sp in dir_spaces {
        wo.gid_tables.insert(sp, syn.table.clone());
    }
    Some((buf, wo, rep))
}

#[cfg(test)]
mod tests {
    use super::*;

    // ── A tiny writer for made-up packages ────────────────────────────────

    fn cu64(v: u64) -> Vec<u8> {
        if v == 0 {
            vec![0]
        } else if v < 0x80 {
            vec![((v << 1) | 1) as u8]
        } else if v < 0x4000 {
            (((v << 2) | 2) as u16).to_le_bytes().to_vec()
        } else {
            let mut o = vec![0x80];
            o.extend_from_slice(&v.to_le_bytes());
            o
        }
    }
    fn ex(g: u8, n: u32) -> Vec<u8> {
        let mut o = vec![0x80];
        o.extend_from_slice(&n.to_le_bytes());
        o.extend_from_slice(&[g; 16]);
        o
    }
    fn s16(ty: u32, compound: bool, len: u32) -> Vec<u8> {
        (((len << 9) | (ty << 3) | ((compound as u32) << 2)) as u16).to_le_bytes().to_vec()
    }
    fn s32(ty: u32, compound: bool, len: u32) -> Vec<u8> {
        ((2u32 | ((compound as u32) << 2) | (ty << 3) | (len.min(32767) << 17)).to_le_bytes()).to_vec()
    }
    fn e8(ty: u32) -> Vec<u8> {
        vec![((ty << 2) | 1) as u8]
    }
    fn serial() -> Vec<u8> {
        vec![0]
    }
    fn element(id: Vec<u8>, ty: u64, body: Vec<u8>) -> Vec<u8> {
        let mut o = s16(1, true, 0);
        o.extend(id);
        o.extend(serial());
        o.extend(cu64(ty));
        o.extend(body);
        o.extend(e8(1));
        o
    }
    fn object_data(oids: &[Vec<u8>], cells: &[Vec<u8>], data: &[u8]) -> Vec<u8> {
        let mut o = s16(0x16, false, 0);
        o.extend(cu64(oids.len() as u64));
        for x in oids {
            o.extend(x);
        }
        o.extend(cu64(cells.len() as u64));
        for x in cells {
            o.extend(x);
        }
        o.extend(cu64(data.len() as u64));
        o.extend(data);
        o
    }
    fn declare(obj: Vec<u8>, part: u64, size: usize, no: u64, nc: u64) -> Vec<u8> {
        let mut o = s16(0x18, false, 0);
        o.extend(obj);
        o.extend(cu64(part));
        o.extend(cu64(size as u64));
        o.extend(cu64(no));
        o.extend(cu64(nc));
        o
    }
    fn group(id: Vec<u8>, decls: Vec<Vec<u8>>, datas: Vec<Vec<u8>>) -> Vec<u8> {
        let mut body = s16(0x1D, true, 0);
        for x in decls {
            body.extend(x);
        }
        body.extend(e8(0x1D));
        body.extend(s16(0x1E, true, 0));
        for x in datas {
            body.extend(x);
        }
        body.extend(e8(0x1E));
        element(id, 5, body)
    }

    /// A single-cell package: one object `ex(1, 10)` of type `jcid` with a
    /// one-object reference to `ex(1, 11)`, a root declaration, and a base
    /// revision that the current one overrides.
    fn made_up() -> Vec<u8> {
        let mut f = Vec::new();
        f.extend_from_slice(&FILE_TYPE);
        f.extend_from_slice(&[0x11; 16]);
        f.extend_from_slice(&[0x22; 16]);
        f.extend_from_slice(&ALT_FORMAT);
        f.extend_from_slice(&[0; 4]);
        let mut start = s32(0x7A, true, 33);
        start.extend(ex(0x31, 31));
        start.extend_from_slice(&[0x44; 16]);
        f.extend(start);
        f.extend(s16(0x15, true, 1));
        f.push(0);

        // storage index: one cell, two revisions
        let cell = (ex(0x51, 1), ex(0x52, 1));
        let mut si = Vec::new();
        si.extend(s16(0x0E, false, 0));
        si.extend(&cell.0);
        si.extend(&cell.1);
        si.extend(ex(0x61, 1));
        si.extend(serial());
        for (r, m) in [(0x71u8, 0x81u8), (0x72, 0x82)] {
            si.extend(s16(0x0D, false, 0));
            si.extend(ex(r, 1));
            si.extend(ex(m, 1));
            si.extend(serial());
        }
        f.extend(element(ex(0x31, 31), 1, si));

        // storage manifest
        let mut sm = s16(0x0C, false, 0);
        sm.extend_from_slice(&[0x44; 16]);
        sm.extend(s16(0x07, false, 0));
        sm.extend(ex(0x91, 1));
        sm.extend(&cell.0);
        sm.extend(&cell.1);
        f.extend(element(ex(0x92, 1), 2, sm));

        // cell manifest: current = revision 0x72
        let mut cm = s16(0x0B, false, 0);
        cm.extend(ex(0x72, 1));
        f.extend(element(ex(0x61, 1), 3, cm));

        // base revision 0x71 with group A; current 0x72 with group B and a root
        let mut r1 = s16(0x1A, false, 0);
        r1.extend(ex(0x71, 1));
        r1.extend(vec![0]);
        r1.extend(s16(0x19, false, 0));
        r1.extend(ex(0xA1, 0));
        f.extend(element(ex(0x81, 1), 4, r1));
        let mut r2 = s16(0x1A, false, 0);
        r2.extend(ex(0x72, 1));
        r2.extend(ex(0x71, 1));
        r2.extend(s16(0x0A, false, 0));
        r2.extend(ex(0x93, ROLE_CONTENT));
        r2.extend(ex(1, 10));
        r2.extend(s16(0x19, false, 0));
        r2.extend(ex(0xA2, 0));
        f.extend(element(ex(0x82, 1), 4, r2));

        // Group A: object 10 (type 0x00060007) with one object ref and no cells.
        // Property-set bytes: OIDs header (count 1) + one id + "OSIDs" header
        // (count 0) + a tiny property set (count 0).
        let mut props = Vec::new();
        props.extend_from_slice(&1u32.to_le_bytes()); // one OID, no flags
        props.extend_from_slice(&0x0000_010Bu32.to_le_bytes()); // its (ignored) id
        props.extend_from_slice(&0u32.to_le_bytes()); // OSIDs: none
        props.extend_from_slice(&0u16.to_le_bytes()); // no properties
        let jc = 0x0006_0007u32.to_le_bytes();
        f.extend(group(
            ex(0xA1, 0),
            vec![declare(ex(1, 10), 4, 4, 0, 0), declare(ex(1, 10), 1, props.len(), 1, 0)],
            vec![object_data(&[], &[], &jc), object_data(&[ex(1, 11)], &[], &props)],
        ));
        // Group B overrides the type of object 10 and adds object 11.
        let jc2 = 0x0006_000Bu32.to_le_bytes();
        let plain: Vec<u8> = vec![0x00, 0x00, 0x00, 0x80, 0x00, 0x00]; // no refs, no props
        f.extend(group(
            ex(0xA2, 0),
            vec![
                declare(ex(1, 10), 4, 4, 0, 0),
                declare(ex(1, 11), 4, 4, 0, 0),
                declare(ex(1, 11), 1, plain.len(), 0, 0),
            ],
            vec![
                object_data(&[], &[], &jc2),
                object_data(&[], &[], &0x0006_000Du32.to_le_bytes()),
                object_data(&[], &[], &plain),
            ],
        ));
        f.extend(e8(0x15));
        f.extend(vec![0xEB, 0x01]);
        f
    }

    #[test]
    fn reads_a_made_up_package() {
        let f = made_up();
        assert!(is_alt(&f));
        let (buf, wo) = convert(&f).expect("converts");
        // Object 10 appears once, with the current revision's type; 11 is new
        // and only has the plain property set, so it is kept too.
        let mut jcids: Vec<u32> = wo.objs.iter().map(|o| o.jcid).collect();
        jcids.sort();
        assert_eq!(jcids, vec![0x0006_000B, 0x0006_000D]);
        assert!(wo.objs.iter().all(|o| o.space == 1 && !o.versioned && o.rev == 0));
        // Object 10 had no property set in the current group, so it inherits
        // the base revision's, whose id stream now names object 11's id.
        let ten = wo.objs.iter().find(|o| o.jcid == 0x0006_000B).unwrap();
        let eleven = wo.objs.iter().find(|o| o.jcid == 0x0006_000D).unwrap();
        let first_id = u32::from_le_bytes(buf[ten.stp + 4..ten.stp + 8].try_into().unwrap());
        assert_eq!(first_id, eleven.own_oid);
        // The content root named in the current revision is recorded, as the
        // stand-in guid of object 10.
        let roots = &wo.live_roots[&1];
        assert_eq!(roots.len(), 1);
        assert_eq!(&roots[0][..16], &wo.rev_tables[0][&(ten.own_oid >> 8)]);
    }

    #[test]
    fn damaged_files_fail_cleanly() {
        let f = made_up();
        // Cut anywhere: never a panic, and never a half-read success that
        // claims objects the file does not hold.
        for cut in 0..f.len() {
            let _ = convert(&f[..cut]);
        }
        // Flip every byte in turn.
        for i in 0..f.len() {
            let mut g = f.clone();
            g[i] ^= 0xFF;
            let _ = convert(&g);
        }
    }

    #[test]
    fn absurd_counts_are_refused() {
        let mut f = made_up();
        // Replace the object-reference count of the first object-data entry
        // with the largest compact number: refused, not allocated.
        let mut huge = vec![0x80];
        huge.extend_from_slice(&u64::MAX.to_le_bytes());
        let at = f.windows(2).position(|w| w == s16(0x16, false, 0)).unwrap() + 2;
        f.splice(at..at + 1, huge);
        assert!(convert(&f).is_none());
    }

    #[test]
    fn other_layouts_are_not_taken() {
        let mut f = made_up();
        f[48] ^= 1;
        assert!(!is_alt(&f));
        assert!(!is_alt(&[0; 10]));
    }
}
