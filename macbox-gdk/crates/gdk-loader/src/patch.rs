//! Small fixed patches to a title's code or data at known RVAs.

/// Replaces the bytes at `rva` of the image mapped at `base` with
/// `replacement` if `original` is there, before any title thread runs.
/// False if the bytes differ (another build) or the page could not be made
/// writable.
pub fn patch_code(base: u64, rva: u32, original: &[u8], replacement: &[u8]) -> bool {
    use windows_sys::Win32::System::Diagnostics::Debug::FlushInstructionCache;
    use windows_sys::Win32::System::Memory::{PAGE_EXECUTE_READWRITE, VirtualProtect};
    use windows_sys::Win32::System::Threading::GetCurrentProcess;
    if original.len() != replacement.len() {
        return false;
    }
    let at = (base + u64::from(rva)) as *mut u8;
    // SAFETY: an RVA inside the mapped image; read before any change.
    let found = unsafe { std::slice::from_raw_parts(at, original.len()) };
    if found != original {
        return false;
    }
    let mut old = 0;
    // SAFETY: the title's code, writable for the moment of the write.
    unsafe {
        if VirtualProtect(at.cast(), original.len(), PAGE_EXECUTE_READWRITE, &mut old) == 0 {
            return false;
        }
        std::ptr::copy_nonoverlapping(replacement.as_ptr(), at, replacement.len());
        VirtualProtect(at.cast(), original.len(), old, &mut old);
        FlushInstructionCache(GetCurrentProcess(), at.cast(), original.len());
    }
    true
}

fn decode_hex(s: &str) -> Option<Vec<u8>> {
    let s = s.trim().strip_prefix("0x").or_else(|| s.trim().strip_prefix("0X")).unwrap_or(s.trim());
    if s.is_empty() || !s.len().is_multiple_of(2) {
        return None;
    }
    let mut out = Vec::with_capacity(s.len() / 2);
    for chunk in s.as_bytes().chunks_exact(2) {
        let pair = std::str::from_utf8(chunk).ok()?;
        out.push(u8::from_str_radix(pair, 16).ok()?);
    }
    Some(out)
}

/// Applies user-supplied byte patches from a text file (`MACBOX_PATCH_BYTES`).
/// Each non-empty, non-`#` line is `<hex_rva> <expected_hex> <replacement_hex>`.
/// Returns `(applied, refused)`.
pub fn patch_file(base: u64, path: &std::path::Path) -> (usize, usize) {
    let Ok(text) = std::fs::read_to_string(path) else {
        tracing::warn!(?path, "MACBOX_PATCH_BYTES: patch file cannot be read");
        return (0, 0);
    };
    let (mut ok, mut bad) = (0usize, 0usize);
    for raw in text.lines() {
        let line = raw.split('#').next().unwrap_or("").trim();
        if line.is_empty() {
            continue;
        }
        let mut parts = line.split_whitespace();
        let Some(rva_s) = parts.next() else { continue };
        let Some(orig_s) = parts.next() else {
            bad += 1;
            continue;
        };
        let Some(repl_s) = parts.next() else {
            bad += 1;
            continue;
        };
        let rva_hex = rva_s.strip_prefix("0x").or_else(|| rva_s.strip_prefix("0X")).unwrap_or(rva_s);
        let (Ok(rva), Some(orig), Some(repl)) =
            (u32::from_str_radix(rva_hex, 16), decode_hex(orig_s), decode_hex(repl_s))
        else {
            bad += 1;
            continue;
        };
        if patch_code(base, rva, &orig, &repl) {
            ok += 1;
        } else {
            tracing::warn!(rva = format_args!("{rva:#x}"), "MACBOX_PATCH_BYTES: bytes differed or not writable");
            bad += 1;
        }
    }
    (ok, bad)
}
