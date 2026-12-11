//! `vimora-student setup-wizard <installer>`: Vimora's own setup window, started by the
//! Windows installer instead of its plain pages.
//!
//! Language (with flags) → teacher or student → it runs the installer silently with those
//! choices and shows the progress. Nothing else is asked: the program starts by itself.
//!
//! Exit code: 0 installed, 1 closed by the user, 2 no window could be opened (the installer then
//! shows its own pages). A window is tried with OpenGL first, then Direct3D / Vulkan, each in a
//! process of its own (a failed graphics start can't be retried inside one process).

use crate::smallwin;
use eframe::egui::{self, pos2, vec2, Align2, Color32, FontId, Rect, Sense, Stroke};
use std::process::{Child, Command};
use vimora_ui::{icons, Kind};

const SIZE: [f32; 2] = [640.0, 380.0];
/// Exit code of a window process whose graphics could not start.
const NO_WINDOW: i32 = 3;

pub fn run(installer: String, marker: Option<String>) -> anyhow::Result<()> {
    // The window process itself.
    if std::env::var_os("VIMORA_WIZARD_WINDOW").is_some() {
        let code = match window(installer) {
            Ok(code) => code,
            Err(_) => NO_WINDOW,
        };
        std::process::exit(code);
    }
    // Proof that this program started at all: the installer checks the file afterwards. When the
    // antivirus quarantines the copy in the temporary folder, no marker appears and the installer
    // falls back to its plain pages (exit code 1 alone would look like "closed by the user").
    if let Some(path) = &marker {
        let _ = std::fs::write(path, "ok");
    }
    let me = std::env::current_exe()?;
    for renderer in ["glow", "wgpu"] {
        let code = Command::new(&me)
            .args(["setup-wizard", &installer])
            .env("VIMORA_WIZARD_WINDOW", "1")
            .env("VIMORA_RENDERER", renderer)
            .status()
            .ok()
            .and_then(|s| s.code())
            .unwrap_or(NO_WINDOW);
        if code != NO_WINDOW {
            std::process::exit(code);
        }
    }
    std::process::exit(2);
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum Lang {
    Uz,
    Ru,
    En,
    Es,
}

impl Lang {
    fn code(self) -> &'static str {
        match self {
            Lang::Uz => "uz",
            Lang::Ru => "ru",
            Lang::En => "en",
            Lang::Es => "es",
        }
    }
}

/// The window's few texts in the four languages.
fn t(l: Lang, key: &str) -> &'static str {
    match (key, l) {
        ("lang", _) => "Til · Язык · Language · Español",
        ("who", Lang::Uz) => "Qaysi dastur o'rnatilsin?",
        ("who", Lang::Ru) => "Какую программу установить?",
        ("who", Lang::En) => "Which program?",
        ("who", Lang::Es) => "¿Qué programa instalar?",
        ("teacher", Lang::Uz) => "O'qituvchi",
        ("teacher", Lang::Ru) => "Учитель",
        ("teacher", Lang::En) => "Teacher",
        ("teacher", Lang::Es) => "Profesor",
        ("teacher_d", Lang::Uz) => "Sinfni boshqarish",
        ("teacher_d", Lang::Ru) => "Управление классом",
        ("teacher_d", Lang::En) => "Runs the classroom",
        ("teacher_d", Lang::Es) => "Gestiona el aula",
        ("student", Lang::Uz) => "O'quvchi",
        ("student", Lang::Ru) => "Ученик",
        ("student", Lang::En) => "Student",
        ("student", Lang::Es) => "Alumno",
        ("student_d", Lang::Uz) => "Sinfdagi kompyuter",
        ("student_d", Lang::Ru) => "Компьютер в классе",
        ("student_d", Lang::En) => "A classroom computer",
        ("student_d", Lang::Es) => "Un equipo del aula",
        ("back", Lang::Uz) => "Orqaga",
        ("back", Lang::Ru) => "Назад",
        ("back", Lang::En) => "Back",
        ("back", Lang::Es) => "Atrás",
        ("installing", Lang::Uz) => "O'rnatilmoqda…",
        ("installing", Lang::Ru) => "Установка…",
        ("installing", Lang::En) => "Installing…",
        ("installing", Lang::Es) => "Instalando…",
        ("step_start", Lang::Uz) => "Tayyorlanmoqda…",
        ("step_start", Lang::Ru) => "Подготовка…",
        ("step_start", Lang::En) => "Preparing…",
        ("step_start", Lang::Es) => "Preparando…",
        ("step_files", Lang::Uz) => "Fayllar o'rnatilmoqda…",
        ("step_files", Lang::Ru) => "Установка файлов…",
        ("step_files", Lang::En) => "Installing files…",
        ("step_files", Lang::Es) => "Instalando archivos…",
        ("step_setup", Lang::Uz) => "Sozlanmoqda…",
        ("step_setup", Lang::Ru) => "Настройка…",
        ("step_setup", Lang::En) => "Setting up…",
        ("step_setup", Lang::Es) => "Configurando…",
        ("step_done", Lang::Uz) => "Tugatilmoqda…",
        ("step_done", Lang::Ru) => "Завершение…",
        ("step_done", Lang::En) => "Finishing…",
        ("step_done", Lang::Es) => "Finalizando…",
        ("done", Lang::Uz) => "Tayyor",
        ("done", Lang::Ru) => "Готово",
        ("done", Lang::En) => "Done",
        ("done", Lang::Es) => "Listo",
        ("done_d", Lang::Uz) => "VIMORA o'rnatildi va ishga tushdi.",
        ("done_d", Lang::Ru) => "VIMORA установлена и запущена.",
        ("done_d", Lang::En) => "VIMORA is installed and running.",
        ("done_d", Lang::Es) => "VIMORA se ha instalado y está en marcha.",
        ("close", Lang::Uz) => "Yopish",
        ("close", Lang::Ru) => "Закрыть",
        ("close", Lang::En) => "Close",
        ("close", Lang::Es) => "Cerrar",
        ("failed", Lang::Uz) => "O'rnatib bo'lmadi",
        ("failed", Lang::Ru) => "Не удалось установить",
        ("failed", Lang::En) => "Could not install",
        ("failed", Lang::Es) => "No se pudo instalar",
        ("retry", Lang::Uz) => "Qayta urinish",
        ("retry", Lang::Ru) => "Повторить",
        ("retry", Lang::En) => "Try again",
        ("retry", Lang::Es) => "Reintentar",
        ("next", Lang::Uz) => "Keyingi",
        ("next", Lang::Ru) => "Далее",
        ("next", Lang::En) => "Next",
        ("next", Lang::Es) => "Siguiente",
        ("install", Lang::Uz) => "O'rnatish",
        ("install", Lang::Ru) => "Установить",
        ("install", Lang::En) => "Install",
        ("install", Lang::Es) => "Instalar",
        ("s_lang", Lang::Uz) => "Til",
        ("s_lang", Lang::Ru) => "Язык",
        ("s_lang", Lang::En) => "Language",
        ("s_lang", Lang::Es) => "Idioma",
        ("s_role", Lang::Uz) => "Dastur",
        ("s_role", Lang::Ru) => "Программа",
        ("s_role", Lang::En) => "Program",
        ("s_role", Lang::Es) => "Programa",
        ("s_install", Lang::Uz) => "O'rnatish",
        ("s_install", Lang::Ru) => "Установка",
        ("s_install", Lang::En) => "Install",
        ("s_install", Lang::Es) => "Instalación",
        ("clean_ask", Lang::Uz) => "Avvalgi dastur o'chiriladi, bog'lanish saqlanadi.",
        ("clean_ask", Lang::Ru) => "Старая программа будет удалена, привязка сохранится.",
        ("clean_ask", Lang::En) => "The previous program is removed first; the pairing is kept.",
        ("clean_ask", Lang::Es) => "Se elimina la versión anterior; se conserva la vinculación.",
        ("clean", Lang::Uz) => "Toza o'rnatish",
        ("clean", Lang::Ru) => "Чистая установка",
        ("clean", Lang::En) => "Clean install",
        ("clean", Lang::Es) => "Reinstalación limpia",
        ("clean_d", Lang::Uz) => "Avvalgi dastur o'chiriladi, bog'lanish saqlanadi.",
        ("clean_d", Lang::Ru) => "Старая программа будет удалена, привязка сохранится.",
        ("clean_d", Lang::En) => "The previous program is removed first; the pairing is kept.",
        ("clean_d", Lang::Es) => "Se elimina la versión anterior; se conserva la vinculación.",
        _ => "",
    }
}

enum Step {
    Language,
    Role,
    Installing(Child, bool),
    Done,
    Failed(bool),
}

struct Wizard {
    installer: String,
    lang: Lang,
    /// Chosen program: Some(true) teacher, Some(false) student.
    role: Option<bool>,
    /// Remove the previous Vimora before installing (keeps the pairing). On by default when an
    /// old installation is found: a stuck old copy (a running program, a watchdog) is what
    /// usually makes an in-place update fail.
    clean: bool,
    step: Step,
    exit: i32,
}

/// Whether a Vimora from an earlier version is installed (old folder or the fixed one).
fn has_old_install() -> bool {
    let pf = std::env::var("ProgramFiles(x86)")
        .or_else(|_| std::env::var("ProgramFiles"))
        .unwrap_or_default();
    let pf64 = std::env::var("ProgramFiles").unwrap_or_default();
    [
        format!("{pf}\\Vimora\\vimora-student.exe"),
        format!("{pf}\\Vimora\\vimora-client.exe"),
        format!("{pf}\\Vimora\\vimora-teacher.exe"),
        format!("{pf64}\\Vimora\\vimora-student.exe"),
        format!("{pf64}\\Vimora\\vimora-client.exe"),
        format!("{pf64}\\Vimora\\vimora-teacher.exe"),
        format!("{pf64}\\Vimora\\vimora-server.exe"),
    ]
    .iter()
    .any(|p| std::path::Path::new(p).exists())
}

/// Appends one line to `C:\Windows\Temp\vimora-wizard.log`, next to the installer's own
/// `vimora-install-trace.log`, so a failed install on a PC can be diagnosed.
fn trace(line: &str) {
    let dir = std::env::var_os("WINDIR")
        .map(std::path::PathBuf::from)
        .unwrap_or_else(std::env::temp_dir);
    if let Ok(mut f) = std::fs::OpenOptions::new()
        .create(true)
        .append(true)
        .open(dir.join("vimora-wizard.log"))
    {
        use std::io::Write;
        let _ = writeln!(f, "[{}] {line}", env!("CARGO_PKG_VERSION"));
    }
}

fn window(installer: String) -> anyhow::Result<i32> {
    let code = std::sync::Arc::new(std::sync::atomic::AtomicI32::new(1));
    let code2 = code.clone();
    eframe::run_native(
        "vimora-setup",
        smallwin::options("vimora-setup", SIZE, None),
        Box::new(move |cc| {
            smallwin::style(&cc.egui_ctx);
            let old = has_old_install();
            trace(&format!(
                "window opened: installer={installer} old_install={old}"
            ));
            let mut w = Wizard {
                installer,
                lang: Lang::Uz,
                role: Some(false),
                clean: old,
                step: Step::Language,
                exit: 1,
            };
            // Dev aid (screenshots): VIMORA_WIZARD_STEP=role|done.
            match std::env::var("VIMORA_WIZARD_STEP").as_deref() {
                Ok("role") => {
                    w.step = Step::Role;
                    w.role = Some(false);
                }
                Ok("done") => w.step = Step::Done,
                _ => {}
            }
            Ok(Box::new(Exit(w, code2)))
        }),
    )
    .map_err(|e| anyhow::anyhow!("{e}"))?;
    Ok(code.load(std::sync::atomic::Ordering::Relaxed))
}

/// Hands the exit code out of the window when it closes.
struct Exit(Wizard, std::sync::Arc<std::sync::atomic::AtomicI32>);

impl eframe::App for Exit {
    fn update(&mut self, ctx: &egui::Context, frame: &mut eframe::Frame) {
        self.0.update(ctx, frame);
        self.1
            .store(self.0.exit, std::sync::atomic::Ordering::Relaxed);
    }
}

impl Wizard {
    fn start(&mut self, teacher: bool) {
        // The last install's step file must not pass for this one.
        if let Some(dir) = std::env::var_os("ProgramData") {
            let _ = std::fs::remove_file(
                std::path::Path::new(&dir)
                    .join("Vimora")
                    .join("updates")
                    .join("install-step.txt"),
            );
        }
        let role = if teacher { "teacher" } else { "student" };
        let comp = if teacher { "teacher" } else { "agent" };
        let mut args: Vec<String> = vec![
            "/VERYSILENT".into(),
            "/SUPPRESSMSGBOXES".into(),
            "/NORESTART".into(),
            format!("/TYPE={role}"),
            format!("/COMPONENTS={comp}"),
            format!("/LANG={}", self.lang.code()),
        ];
        if self.clean {
            // Remove the old program first, then install: the only way past an old copy that
            // keeps restarting itself.
            args.push("/CLEAN".into());
        }
        args.push("/LAUNCH".into());
        trace(&format!(
            "start: lang={} teacher={teacher} args={args:?}",
            self.lang.code()
        ));
        let child = Command::new(&self.installer).args(&args).spawn();
        match &child {
            Ok(c) => trace(&format!("installer started: pid={}", c.id())),
            Err(e) => trace(&format!("installer could not start: {e}")),
        }
        self.step = match child {
            Ok(c) => Step::Installing(c, teacher),
            Err(_) => Step::Failed(teacher),
        };
    }

    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        smallwin::screenshot(ctx);
        let busy = matches!(self.step, Step::Installing(..));
        if smallwin::title_bar(ctx, "VIMORA") && !busy {
            ctx.send_viewport_cmd(egui::ViewportCommand::Close);
        }
        // The installer finished?
        if let Step::Installing(child, teacher) = &mut self.step {
            let teacher = *teacher;
            match child.try_wait() {
                Ok(Some(st)) if st.success() => {
                    self.exit = 0;
                    self.step = Step::Done;
                }
                Ok(Some(_)) | Err(_) => self.step = Step::Failed(teacher),
                Ok(None) => ctx.request_repaint_after(std::time::Duration::from_millis(200)),
            }
        }
        let p = vimora_ui::palette(ctx);
        let l = self.lang;
        let step_no = match self.step {
            Step::Language => 0,
            Step::Role => 1,
            _ => 2,
        };

        // Left: the steps.
        egui::SidePanel::left("steps")
            .exact_width(170.0)
            .resizable(false)
            .frame(
                egui::Frame::none()
                    .fill(p.panel)
                    .inner_margin(egui::Margin::same(20.0)),
            )
            .show(ctx, |ui| {
                ui.add_space(4.0);
                for (i, key) in ["s_lang", "s_role", "s_install"].into_iter().enumerate() {
                    let (r, _) =
                        ui.allocate_exact_size(vec2(ui.available_width(), 34.0), Sense::hover());
                    let (ink, num_fill, num_ink) = match i.cmp(&step_no) {
                        std::cmp::Ordering::Less => (p.muted, p.accent, p.invert_fg),
                        std::cmp::Ordering::Equal => (p.strong, p.accent, p.invert_fg),
                        std::cmp::Ordering::Greater => (p.faint, p.sunken, p.faint),
                    };
                    let dot = Rect::from_center_size(
                        pos2(r.left() + 11.0, r.center().y),
                        vec2(22.0, 22.0),
                    );
                    ui.painter().rect_filled(dot, 0.0, num_fill);
                    ui.painter().text(
                        dot.center(),
                        Align2::CENTER_CENTER,
                        if i < step_no {
                            icons::CHECK.to_string()
                        } else {
                            (i + 1).to_string()
                        },
                        if i < step_no {
                            FontId::proportional(12.0)
                        } else {
                            FontId::new(12.0, vimora_ui::mono_bold())
                        },
                        num_ink,
                    );
                    ui.painter().text(
                        pos2(dot.right() + 12.0, r.center().y),
                        Align2::LEFT_CENTER,
                        t(l, key),
                        FontId::new(13.5, vimora_ui::bold()),
                        ink,
                    );
                    ui.add_space(6.0);
                }
            });

        // Bottom: back / next.
        egui::TopBottomPanel::bottom("nav")
            .exact_height(56.0)
            .frame(
                egui::Frame::none()
                    .fill(p.bg)
                    .inner_margin(egui::Margin::symmetric(20.0, 11.0)),
            )
            .show(ctx, |ui| {
                let r = ui.max_rect();
                ui.painter()
                    .hline(r.x_range(), r.top() - 11.0, Stroke::new(1.0_f32, p.line));
                ui.horizontal(|ui| match &self.step {
                    Step::Language => {
                        ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                            if vimora_ui::button(
                                ui,
                                Some(icons::CHEVRON_RIGHT),
                                t(l, "next"),
                                Kind::Primary,
                            )
                            .clicked()
                            {
                                self.step = Step::Role;
                            }
                        });
                    }
                    Step::Role => {
                        if vimora_ui::button(
                            ui,
                            Some(icons::CHEVRON_LEFT),
                            t(l, "back"),
                            Kind::Outline,
                        )
                        .clicked()
                        {
                            self.step = Step::Language;
                        }
                        let role = self.role;
                        let clean_msg = if self.clean { t(l, "clean_ask") } else { "" };
                        ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                            if self.clean {
                                ui.label(clean_msg);
                            }
                            ui.add_enabled_ui(role.is_some(), |ui| {
                                if vimora_ui::button(
                                    ui,
                                    Some(icons::DOWNLOAD),
                                    t(l, "install"),
                                    Kind::Primary,
                                )
                                .clicked()
                                {
                                    if let Some(teacher) = role {
                                        self.start(teacher);
                                    }
                                }
                            });
                        });
                    }
                    Step::Installing(..) => {}
                    Step::Done => {
                        ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                            if vimora_ui::button(
                                ui,
                                Some(icons::CHECK),
                                t(l, "close"),
                                Kind::Primary,
                            )
                            .clicked()
                            {
                                ctx.send_viewport_cmd(egui::ViewportCommand::Close);
                            }
                        });
                    }
                    Step::Failed(teacher) => {
                        let teacher = *teacher;
                        ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                            if vimora_ui::button(
                                ui,
                                Some(icons::REFRESH_CW),
                                t(l, "retry"),
                                Kind::Primary,
                            )
                            .clicked()
                            {
                                self.start(teacher);
                            }
                        });
                    }
                });
            });

        // The step itself.
        egui::CentralPanel::default()
            .frame(
                egui::Frame::none()
                    .fill(p.bg)
                    .inner_margin(egui::Margin::symmetric(26.0, 22.0)),
            )
            .show(ctx, |ui| match &self.step {
                Step::Language => {
                    heading(ui, &p, t(l, "lang"));
                    for (lang, name) in [
                        (Lang::Uz, "O'zbekcha"),
                        (Lang::Ru, "Русский"),
                        (Lang::En, "English"),
                        (Lang::Es, "Español"),
                    ] {
                        let picked = self.lang == lang;
                        if choice(
                            ui,
                            &p,
                            picked,
                            |painter, r| flag(painter, r, lang),
                            name,
                            None,
                            42.0,
                        ) {
                            self.lang = lang;
                        }
                        ui.add_space(4.0);
                    }
                }
                Step::Role => {
                    heading(ui, &p, t(l, "who"));
                    ui.horizontal(|ui| {
                        ui.spacing_mut().item_spacing.x = 10.0;
                        let w = (ui.available_width() - 10.0) / 2.0;
                        for (teacher, icon) in
                            [(true, icons::GRADUATION_CAP), (false, icons::MONITOR)]
                        {
                            let (name, desc) = if teacher {
                                (t(l, "teacher"), t(l, "teacher_d"))
                            } else {
                                (t(l, "student"), t(l, "student_d"))
                            };
                            if role_card(ui, &p, w, self.role == Some(teacher), icon, name, desc) {
                                self.role = Some(teacher);
                            }
                        }
                    });
                    ui.add_space(10.0);
                    let mut clean = self.clean;
                    if ui
                        .checkbox(
                            &mut clean,
                            egui::RichText::new(t(l, "clean"))
                                .size(12.5)
                                .color(p.strong),
                        )
                        .changed()
                    {
                        self.clean = clean;
                    }
                    ui.label(
                        egui::RichText::new(t(l, "clean_d"))
                            .size(11.0)
                            .color(p.muted),
                    );
                }
                Step::Installing(..) => {
                    ui.add_space(56.0);
                    ui.vertical_centered(|ui| {
                        ui.label(vimora_ui::icon(icons::DOWNLOAD, 34.0, p.accent));
                        ui.add_space(12.0);
                        ui.label(
                            egui::RichText::new(t(l, "installing"))
                                .family(vimora_ui::bold())
                                .size(15.0)
                                .color(p.strong),
                        );
                    });
                    ui.add_space(22.0);
                    // Where the installer is (it writes its step into a small file): always a
                    // bar that moves, never a frozen window.
                    let (pct, key) = match install_step().as_deref() {
                        Some("files") => (0.35, "step_files"),
                        Some("restart") | Some("setup") => (0.7, "step_setup"),
                        Some("done") => (0.95, "step_done"),
                        _ => (0.12, "step_start"),
                    };
                    let (row, _) =
                        ui.allocate_exact_size(vec2(ui.available_width(), 24.0), Sense::hover());
                    // Creeps on between steps so the bar never stands still.
                    let t_s = ctx.input(|i| i.time) as f32;
                    let creep = (t_s * 0.02).fract() * 0.1;
                    let shown = (pct + creep).min(0.97) * 100.0;
                    let _ = key;
                    vimora_ui::progress(ui, row, vimora_ui::Progress::Percent(shown));
                    ui.add_space(6.0);
                    ui.label(egui::RichText::new(t(l, key)).size(12.5).color(p.muted));
                    ctx.request_repaint_after(std::time::Duration::from_millis(100));
                }
                Step::Done => {
                    ui.add_space(50.0);
                    ui.vertical_centered(|ui| {
                        ui.label(vimora_ui::icon(icons::CIRCLE_CHECK, 40.0, p.accent));
                        ui.add_space(10.0);
                        ui.label(
                            egui::RichText::new(t(l, "done"))
                                .family(vimora_ui::bold())
                                .size(18.0)
                                .color(p.strong),
                        );
                        ui.add_space(4.0);
                        ui.label(
                            egui::RichText::new(t(l, "done_d"))
                                .size(12.5)
                                .color(p.muted),
                        );
                    });
                }
                Step::Failed(_) => {
                    ui.add_space(56.0);
                    ui.vertical_centered(|ui| {
                        ui.label(vimora_ui::icon(icons::TRIANGLE_ALERT, 38.0, p.danger));
                        ui.add_space(10.0);
                        ui.label(
                            egui::RichText::new(t(l, "failed"))
                                .family(vimora_ui::bold())
                                .size(16.0)
                                .color(p.strong),
                        );
                    });
                }
            });
    }
}

/// The step the installer wrote last (`install-step.txt` in the service's update folder).
fn install_step() -> Option<String> {
    let dir = std::env::var_os("ProgramData")?;
    std::fs::read_to_string(
        std::path::Path::new(&dir)
            .join("Vimora")
            .join("updates")
            .join("install-step.txt"),
    )
    .ok()
    .map(|s| s.trim().to_string())
}

fn heading(ui: &mut egui::Ui, p: &vimora_ui::Palette, text: &str) {
    ui.label(
        egui::RichText::new(text)
            .family(vimora_ui::bold())
            .size(15.0)
            .color(p.strong),
    );
    ui.add_space(12.0);
}

/// One clickable row: a picture on the left (a flag), a title. The chosen one: accent border and
/// a check mark.
fn choice(
    ui: &mut egui::Ui,
    p: &vimora_ui::Palette,
    picked: bool,
    picture: impl FnOnce(&egui::Painter, Rect),
    title: &str,
    _desc: Option<&str>,
    h: f32,
) -> bool {
    let (r, resp) = ui.allocate_exact_size(vec2(ui.available_width(), h), Sense::click());
    let hover = resp.hovered();
    ui.painter().rect(
        r,
        0.0,
        if picked || hover { p.card } else { p.bg },
        Stroke::new(
            1.0_f32,
            if picked {
                p.accent
            } else if hover {
                p.line_strong
            } else {
                p.line
            },
        ),
    );
    let pic = Rect::from_center_size(pos2(r.left() + 30.0, r.center().y), vec2(30.0, 20.0));
    picture(ui.painter(), pic);
    ui.painter().text(
        pos2(r.left() + 58.0, r.center().y),
        Align2::LEFT_CENTER,
        title,
        FontId::new(13.5, vimora_ui::bold()),
        if picked { p.strong } else { p.text },
    );
    if picked {
        ui.painter().text(
            pos2(r.right() - 18.0, r.center().y),
            Align2::CENTER_CENTER,
            icons::CHECK,
            FontId::proportional(15.0),
            p.accent,
        );
    }
    if hover {
        ui.ctx().set_cursor_icon(egui::CursorIcon::PointingHand);
    }
    resp.clicked()
}

/// One of the two programs: icon, name, a short line. The chosen one: accent border and a check.
fn role_card(
    ui: &mut egui::Ui,
    p: &vimora_ui::Palette,
    w: f32,
    picked: bool,
    icon: &str,
    name: &str,
    desc: &str,
) -> bool {
    let (r, resp) = ui.allocate_exact_size(vec2(w, 132.0), Sense::click());
    let hover = resp.hovered();
    ui.painter().rect(
        r,
        0.0,
        if picked || hover { p.card } else { p.bg },
        Stroke::new(
            1.0_f32,
            if picked {
                p.accent
            } else if hover {
                p.line_strong
            } else {
                p.line
            },
        ),
    );
    ui.painter().text(
        pos2(r.left() + 18.0, r.top() + 30.0),
        Align2::LEFT_CENTER,
        icon,
        FontId::proportional(24.0),
        if picked { p.accent } else { p.muted },
    );
    ui.painter().text(
        pos2(r.left() + 18.0, r.top() + 74.0),
        Align2::LEFT_CENTER,
        name,
        FontId::new(15.0, vimora_ui::bold()),
        p.strong,
    );
    ui.painter().text(
        pos2(r.left() + 18.0, r.top() + 98.0),
        Align2::LEFT_CENTER,
        desc,
        FontId::proportional(12.5),
        p.muted,
    );
    if picked {
        ui.painter().text(
            pos2(r.right() - 18.0, r.top() + 22.0),
            Align2::CENTER_CENTER,
            icons::CHECK,
            FontId::proportional(15.0),
            p.accent,
        );
    }
    if hover {
        ui.ctx().set_cursor_icon(egui::CursorIcon::PointingHand);
    }
    resp.clicked()
}

/// The four flags, drawn (no image files): Uzbekistan, Russia, United Kingdom, Spain.
fn flag(painter: &egui::Painter, r: Rect, lang: Lang) {
    let painter = painter.with_clip_rect(r);
    let band = |a: f32, b: f32, c: Color32| {
        painter.rect_filled(
            Rect::from_min_max(
                pos2(r.left(), r.top() + r.height() * a),
                pos2(r.right(), r.top() + r.height() * b),
            ),
            0.0,
            c,
        );
    };
    match lang {
        Lang::Uz => {
            let blue = Color32::from_rgb(0x00, 0x99, 0xB5);
            band(0.0, 0.32, blue);
            band(0.32, 0.35, Color32::from_rgb(0xCE, 0x11, 0x26));
            band(0.35, 0.65, Color32::WHITE);
            band(0.65, 0.68, Color32::from_rgb(0xCE, 0x11, 0x26));
            band(0.68, 1.0, Color32::from_rgb(0x1E, 0xB5, 0x3A));
            // Crescent and a row of stars.
            let c = pos2(r.left() + r.width() * 0.16, r.top() + r.height() * 0.16);
            let rad = r.height() * 0.12;
            painter.circle_filled(c, rad, Color32::WHITE);
            painter.circle_filled(c + vec2(rad * 0.42, 0.0), rad * 0.86, blue);
            for i in 0..3 {
                painter.circle_filled(
                    pos2(
                        r.left() + r.width() * (0.34 + i as f32 * 0.09),
                        r.top() + r.height() * 0.16,
                    ),
                    r.height() * 0.035,
                    Color32::WHITE,
                );
            }
        }
        Lang::Ru => {
            band(0.0, 1.0 / 3.0, Color32::WHITE);
            band(1.0 / 3.0, 2.0 / 3.0, Color32::from_rgb(0x00, 0x39, 0xA6));
            band(2.0 / 3.0, 1.0, Color32::from_rgb(0xD5, 0x2B, 0x1E));
        }
        Lang::En => {
            let red = Color32::from_rgb(0xC8, 0x10, 0x2E);
            painter.rect_filled(r, 0.0, Color32::from_rgb(0x01, 0x21, 0x69));
            let h = r.height();
            for (a, b) in [
                (r.left_top(), r.right_bottom()),
                (r.left_bottom(), r.right_top()),
            ] {
                painter.line_segment([a, b], Stroke::new(h * 0.2, Color32::WHITE));
                painter.line_segment([a, b], Stroke::new(h * 0.07, red));
            }
            painter.line_segment(
                [pos2(r.center().x, r.top()), pos2(r.center().x, r.bottom())],
                Stroke::new(h * 0.33, Color32::WHITE),
            );
            painter.line_segment(
                [pos2(r.left(), r.center().y), pos2(r.right(), r.center().y)],
                Stroke::new(h * 0.33, Color32::WHITE),
            );
            painter.line_segment(
                [pos2(r.center().x, r.top()), pos2(r.center().x, r.bottom())],
                Stroke::new(h * 0.2, red),
            );
            painter.line_segment(
                [pos2(r.left(), r.center().y), pos2(r.right(), r.center().y)],
                Stroke::new(h * 0.2, red),
            );
        }
        Lang::Es => {
            band(0.0, 0.25, Color32::from_rgb(0xAA, 0x15, 0x1B));
            band(0.25, 0.75, Color32::from_rgb(0xF1, 0xBF, 0x00));
            band(0.75, 1.0, Color32::from_rgb(0xAA, 0x15, 0x1B));
        }
    }
    painter.rect_stroke(r, 0.0, Stroke::new(1.0_f32, Color32::from_black_alpha(40)));
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Every key the window asks for.
    const KEYS: [&str; 22] = [
        "lang",
        "who",
        "teacher",
        "teacher_d",
        "student",
        "student_d",
        "back",
        "installing",
        "step_start",
        "step_files",
        "step_setup",
        "step_done",
        "done",
        "done_d",
        "close",
        "failed",
        "retry",
        "next",
        "install",
        "s_lang",
        "s_role",
        "s_install",
    ];

    #[test]
    fn every_key_is_translated_in_every_language() {
        for key in KEYS {
            for l in [Lang::Uz, Lang::Ru, Lang::En, Lang::Es] {
                assert!(!t(l, key).is_empty(), "\"{key}\" missing for {}", l.code());
            }
        }
    }

    #[test]
    fn language_codes_cover_spanish() {
        assert_eq!(
            [Lang::Uz, Lang::Ru, Lang::En, Lang::Es].map(Lang::code),
            ["uz", "ru", "en", "es"]
        );
    }

    #[test]
    fn spanish_texts() {
        assert_eq!(t(Lang::Es, "who"), "¿Qué programa instalar?");
        assert_eq!(t(Lang::Es, "teacher"), "Profesor");
        assert_eq!(t(Lang::Es, "student"), "Alumno");
        assert_eq!(t(Lang::Es, "student_d"), "Un equipo del aula");
        assert_eq!(t(Lang::Es, "next"), "Siguiente");
        assert_eq!(t(Lang::Es, "install"), "Instalar");
        assert_eq!(t(Lang::Es, "s_lang"), "Idioma");
        assert_eq!(t(Lang::Es, "s_role"), "Programa");
        assert_eq!(t(Lang::Es, "s_install"), "Instalación");
        assert_eq!(t(Lang::Es, "failed"), "No se pudo instalar");
    }
}
