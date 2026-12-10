//! Embeds the Vimora icon and version info into the Windows executable.

fn main() {
    println!("cargo:rerun-if-changed=../../assets/brand/vimora.ico");
    // Build scripts run for the HOST: `cfg(windows)` is false when cross-compiling on Linux,
    // which used to leave the Windows programs without an icon or version resource. Ask Cargo
    // for the target OS instead.
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() != Ok("windows") {
        return;
    }
    let mut res = winresource::WindowsResource::new();
    res.set_icon("../../assets/brand/vimora.ico");
    if let Err(e) = res.compile() {
        println!("cargo:warning=icon not embedded: {e}");
    }
}
