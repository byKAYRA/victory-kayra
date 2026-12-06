//! `victory.exe` exports `D3D12SDKVersion` and `D3D12SDKPath` (`main.rs`) so
//! Windows can load a newer Microsoft D3D12 Agility SDK from `D3D12\` beside
//! the executable on Windows 10 22H2 while falling back cleanly to Windows'
//! own `System32\D3D12Core.dll` on Windows 11 when no `D3D12\` folder exists.
//!
//! Direct3D 12 reads `D3D12SDKVersion` when `d3d12.dll` is loaded, so we
//! delay-load `d3d12.dll` until `match_d3d12_core()` updates the version in
//! `main()` (ported from `trustno1-coder/VIctory-NVIDIA`).
fn main() {
    if std::env::var("CARGO_CFG_TARGET_ENV").as_deref() == Ok("msvc") {
        println!("cargo:rustc-link-arg-bins=/EXPORT:D3D12SDKVersion,DATA");
        println!("cargo:rustc-link-arg-bins=/EXPORT:D3D12SDKPath,DATA");
        println!("cargo:rustc-link-arg-bins=/DELAYLOAD:d3d12.dll");
        println!("cargo:rustc-link-arg-bins=delayimp.lib");
    }
}
