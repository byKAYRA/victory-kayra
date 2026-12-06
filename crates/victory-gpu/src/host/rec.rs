//! A host list's D3D12 list, with barrier calls joined
//! (`VICTORY_JOIN_BARRIERS=1`; off by default).
//!
//! The state changes the host asks for (`crate::list::ensure_state`, the
//! aliasing before a texture's first upload) and the title's own barriers
//! wait here instead of going to the list at once; they go, in the order
//! they were asked for, in one call, at the next use of the list for
//! anything else. Every use goes through [`Rec`]'s `Deref`, so nothing is
//! recorded before a barrier asked for earlier.

use std::sync::Mutex;
use std::sync::atomic::{AtomicBool, Ordering::Relaxed};

use windows::Win32::Graphics::Direct3D12::*;

/// Whether barriers are held now (`VICTORY_JOIN_BARRIERS=1`).
pub(crate) fn on() -> bool {
    static ON: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    *ON.get_or_init(|| std::env::var_os("VICTORY_JOIN_BARRIERS").is_some_and(|v| v == "1"))
}

/// Barriers held. Their resources are borrowed: the list's states hold the
/// textures (`HostList::transition`), and the title's barriers name what
/// the title keeps alive until the list has run.
#[derive(Default)]
struct Held {
    barriers: Vec<D3D12_RESOURCE_BARRIER>,
    names: Names,
}

/// The resource identities already named by the held calls. Small groups
/// need no heap allocation; large ones avoid repeatedly scanning and
/// decoding every earlier barrier. This is an index only: neither the
/// barrier descriptions nor their order are changed.
#[derive(Default)]
struct Names {
    small: [usize; 8],
    len: usize,
    large: std::collections::HashSet<usize, std::hash::BuildHasherDefault<super::AddressHash>>,
}

impl Names {
    fn contains(&self, name: usize) -> bool {
        if self.len > self.small.len() {
            self.large.contains(&name)
        } else {
            self.small[..self.len].contains(&name)
        }
    }

    fn insert(&mut self, name: usize) {
        if self.len > self.small.len() {
            self.large.insert(name);
        } else if !self.small[..self.len].contains(&name) {
            if self.len == self.small.len() {
                self.large.extend(self.small);
                self.large.insert(name);
            } else {
                self.small[self.len] = name;
            }
            self.len += 1;
        }
    }

    fn clear(&mut self) {
        if self.len > self.small.len() {
            self.large.clear();
        }
        self.len = 0;
    }
}

impl Held {
    fn clear(&mut self) {
        self.barriers.clear();
        self.names.clear();
    }
}

// SAFETY: borrowed interface pointers of free-threaded objects.
unsafe impl Send for Held {}

/// Since the last frame-rate line: barrier calls asked for while held, and
/// calls made of them.
pub(crate) static STATS: [std::sync::atomic::AtomicU64; 2] =
    [const { std::sync::atomic::AtomicU64::new(0) }; 2];

pub(crate) struct Rec {
    list: ID3D12GraphicsCommandList,
    any: AtomicBool,
    held: Mutex<Held>,
}

impl Rec {
    pub(crate) fn new(list: ID3D12GraphicsCommandList) -> Self {
        Self {
            list,
            any: AtomicBool::new(false),
            held: Mutex::new(Held::default()),
        }
    }

    /// Records `barriers` now, or holds them for the next use of the list.
    ///
    /// # Safety
    /// As `ResourceBarrier`'s: an open list, live resources.
    pub(crate) unsafe fn barriers(&self, barriers: &[D3D12_RESOURCE_BARRIER]) {
        if barriers.is_empty() {
            return;
        }
        if !on() {
            // SAFETY: the caller's.
            unsafe { self.list.ResourceBarrier(barriers) };
            return;
        }
        let mut held = self.held.lock().unwrap_or_else(|e| e.into_inner());
        // A resource whose state changes again: what is held goes first, so
        // that no call holds two changes of one resource.
        if barriers.iter().filter_map(named).any(|r| held.names.contains(r)) {
            // SAFETY: as in `flush`.
            unsafe { self.list.ResourceBarrier(&held.barriers) };
            held.clear();
            STATS[1].fetch_add(1, Relaxed);
        }
        // SAFETY: a plain copy of the descriptions; nothing is released
        // through them (their pointers are borrowed, `ManuallyDrop`).
        held.barriers
            .extend(barriers.iter().map(|b| unsafe { std::ptr::read(b) }));
        for name in barriers.iter().filter_map(named) {
            held.names.insert(name);
        }
        STATS[0].fetch_add(1, Relaxed);
        self.any.store(true, Relaxed);
    }

    /// What is held goes to the list, in one call.
    fn flush(&self) {
        let mut held = self.held.lock().unwrap_or_else(|e| e.into_inner());
        self.any.store(false, Relaxed);
        if held.barriers.is_empty() {
            return;
        }
        // SAFETY: the barriers were asked for on this open list, in order;
        // their resources are alive (`Held`).
        unsafe { self.list.ResourceBarrier(&held.barriers) };
        held.clear();
        STATS[1].fetch_add(1, Relaxed);
    }
}

#[cfg(test)]
#[test]
fn names_index_preserves_conflict_boundaries() {
    let mut index = Names::default();
    let mut reference = Vec::new();
    let mut seed = 123u64;
    for i in 0..4096usize {
        // Exercise both many distinct resources and repeated resources,
        // including duplicates within a single incoming barrier call.
        let mut incoming = Vec::new();
        for _ in 0..(i % 7 + 1) {
            seed = seed.wrapping_mul(6364136223846793005).wrapping_add(1);
            incoming.push(((seed >> 32) as usize % 128 + 1) * 16);
        }
        let old_conflict = incoming.iter().any(|r| reference.contains(r));
        let new_conflict = incoming.iter().any(|&r| index.contains(r));
        assert_eq!(new_conflict, old_conflict, "call {i}");
        if old_conflict || i % 37 == 0 {
            index.clear();
            reference.clear();
        }
        for r in incoming {
            index.insert(r);
            reference.push(r);
        }
        for r in 1..=128 {
            assert_eq!(index.contains(r * 16), reference.contains(&(r * 16)));
        }
    }
    index.clear();
    for r in 1..=32 {
        index.insert(r);
    }
    assert!(index.len > index.small.len());
    for r in 1..=32 {
        assert!(index.contains(r));
    }
    index.clear();
    assert!((1..=32).all(|r| !index.contains(r)));
    index.insert(32);
    assert!(index.contains(32));
    assert!(!index.contains(1));
}

/// The resource a state change or aliasing names (its interface pointer).
fn named(b: &D3D12_RESOURCE_BARRIER) -> Option<usize> {
    // SAFETY: the union's member is the one `Type` says; a pointer read.
    unsafe {
        let p: Option<&ID3D12Resource> = match b.Type {
            D3D12_RESOURCE_BARRIER_TYPE_TRANSITION => b.Anonymous.Transition.pResource.as_ref(),
            D3D12_RESOURCE_BARRIER_TYPE_ALIASING => b.Anonymous.Aliasing.pResourceAfter.as_ref(),
            _ => None,
        };
        p.map(|r| windows::core::Interface::as_raw(r) as usize)
    }
}

impl std::ops::Deref for Rec {
    type Target = ID3D12GraphicsCommandList;

    /// The list, with what is held recorded first.
    fn deref(&self) -> &ID3D12GraphicsCommandList {
        if self.any.load(Relaxed) {
            self.flush();
        }
        &self.list
    }
}

/// For the frame-rate line.
pub(crate) fn line(frames: f64) {
    let [asked, made] = [0, 1].map(|i| STATS[i].swap(0, Relaxed) as f64 / frames);
    if asked > 0.0 {
        tracing::info!(
            "barrier calls per frame (VICTORY_JOIN_BARRIERS): {asked:.0} asked for, {made:.0} made of them"
        );
    }
}
