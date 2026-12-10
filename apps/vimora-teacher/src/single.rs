//! One teacher per computer. A second start (desktop shortcut, menu, autostart) doesn't open a
//! second teacher — it asks the running one to show its window and exits.

use std::io::{Read, Write};
use std::net::{TcpListener, TcpStream};
use std::time::Duration;

/// Local-only port the running teacher listens on for "show yourself".
const PORT: u16 = 47803;

/// `Some(listener)`: we are the first teacher. `None`: another one is running and was asked
/// to come to the front (the caller should exit).
pub fn claim() -> Option<TcpListener> {
    if std::env::var_os("VIMORA_SCREENSHOT").is_some() || std::env::var_os("VIMORA_MULTI").is_some()
    {
        // Dev runs next to a live teacher.
        return TcpListener::bind(("127.0.0.1", 0)).ok();
    }
    // The port can be held for a few seconds after the previous teacher quits (a slow
    // exit, or the system keeping the socket a moment). Give it several chances instead
    // of giving up at once: a fast reopen used to knock on a door that was already
    // closing and silently do nothing.
    for _ in 0..8 {
        match TcpListener::bind(("127.0.0.1", PORT)) {
            Ok(l) => return Some(l),
            Err(_) => {
                if knock() {
                    // A live teacher answered: it was asked to show its window.
                    return None;
                }
                // Nobody answered: the holder is probably on its way out. Wait, then
                // try to take the port again.
                std::thread::sleep(Duration::from_millis(400));
            }
        }
    }
    None
}

/// Asks the running teacher to show its window. `true` if someone answered.
fn knock() -> bool {
    match TcpStream::connect_timeout(&([127, 0, 0, 1], PORT).into(), Duration::from_millis(700)) {
        Ok(mut s) => {
            let _ = s.write_all(b"show");
            true
        }
        Err(_) => false,
    }
}

/// Brings the window back whenever another start knocks.
pub fn serve(listener: TcpListener, ctx: eframe::egui::Context) {
    use eframe::egui::ViewportCommand as V;
    std::thread::spawn(move || {
        for stream in listener.incoming().flatten() {
            let mut buf = [0u8; 4];
            let mut s = stream;
            let _ = s.set_read_timeout(Some(Duration::from_secs(2)));
            if s.read_exact(&mut buf).is_ok() && &buf == b"show" {
                // A hidden window never runs a frame, so queued egui commands would wait for a
                // repaint that never comes: show it with Win32 right here (same as the tray).
                #[cfg(windows)]
                crate::app::show_teacher_window();
                ctx.send_viewport_cmd(V::Visible(true));
                ctx.send_viewport_cmd(V::Minimized(false));
                ctx.send_viewport_cmd(V::Focus);
                ctx.request_repaint();
            }
        }
    });
}
