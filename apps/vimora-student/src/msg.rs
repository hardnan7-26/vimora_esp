// Localized user-facing messages for the student program.
//
// The teacher shows the strings the student pushes (busy status and results), so they have to be
// in the language the PC is set to — not in the source language. Every string lives here as a row
// `(key, uz, ru, en, es)`; `t()` picks the column for a language and `tf()` fills `{}` slots in
// order. The Uzbek column is kept byte-identical to the old hard-coded text so that a PC set to
// `uz` sees exactly what it saw before.
//
// Coupling to be aware of: a few strings are PARSED, not just shown (the student closes its window
// while a string contains the "installing" verb; the teacher matches the progress string by the app
// id). Those parsers must compare against `t(lang, …)` in the SAME language that produced the
// string — see `installing_verb` and the `forms.rs` progress match. Do not translate a parsed
// string in one place without updating its parser.

/// The language this PC is set to (registry on Windows, `/etc/vimora/language` elsewhere).
pub fn lang() -> &'static str {
    crate::layout::language()
}

mod agent;
mod shield;
mod tools;

/// One table row: `(key, uz, ru, en, es)`.
pub(super) type Row = (
    &'static str,
    &'static str,
    &'static str,
    &'static str,
    &'static str,
);

/// Every table: the core rows below plus one module per group of source files. Keeping the
/// groups in separate files lets the bulk translations be edited without touching each other.
static ALL: &[&[Row]] = &[CORE, agent::TABLE, tools::TABLE, shield::TABLE];

fn find(key: &str) -> Option<&'static Row> {
    ALL.iter().flat_map(|t| t.iter()).find(|row| row.0 == key)
}

/// The message for `key` in `lang`, falling back to Uzbek for an unknown key or language.
pub fn t<'a>(lang: &str, key: &'a str) -> &'a str {
    find(key)
        .map(|row| match lang {
            "ru" => row.2,
            "en" => row.3,
            "es" => row.4,
            _ => row.1,
        })
        .unwrap_or(key)
}

/// Like [`t`], filling each `{}` in the template with the next argument, in order. A template with
/// more `{}` than arguments leaves the extra slots as they are; extra arguments are ignored.
pub fn tf(lang: &str, key: &str, args: &[&dyn std::fmt::Display]) -> String {
    let tmpl = t(lang, key);
    let mut out = String::with_capacity(tmpl.len() + 16);
    let mut it = args.iter();
    let mut rest = tmpl;
    while let Some(pos) = rest.find("{}") {
        out.push_str(&rest[..pos]);
        match it.next() {
            Some(a) => out.push_str(&a.to_string()),
            None => {
                out.push_str(&rest[pos..]);
                return out;
            }
        }
        rest = &rest[pos + 2..];
    }
    out.push_str(rest);
    out
}

/// `(key, uz, ru, en, es)`. The Uzbek column must stay byte-identical to the previous hard-coded
/// text; the other three are translations of the same message.
static CORE: &[Row] = &[
    // ── busy: what the student is doing right now (shown to the teacher) ──
    (
        "vimora_updating",
        "VIMORA yangilanmoqda",
        "VIMORA обновляется",
        "VIMORA updating",
        "VIMORA actualizándose",
    ),
    (
        "vimora_updating_swap",
        "VIMORA yangilanmoqda (2-usul)",
        "VIMORA обновляется (способ 2)",
        "VIMORA updating (method 2)",
        "VIMORA actualizándose (método 2)",
    ),
    (
        "vimora_checking",
        "VIMORA yangilanishi tekshirilmoqda",
        "Проверка обновлений VIMORA",
        "Checking for VIMORA updates",
        "Comprobando actualizaciones de VIMORA",
    ),
    (
        "checking_updates",
        "Yangilanishlar tekshirilmoqda",
        "Проверка обновлений",
        "Checking for updates",
        "Comprobando actualizaciones",
    ),
    (
        "installing_updates",
        "Yangilanishlar o'rnatilmoqda",
        "Установка обновлений",
        "Installing updates",
        "Instalando actualizaciones",
    ),
    (
        "fetching_apps",
        "Dasturlar ro'yxati olinmoqda",
        "Получение списка программ",
        "Fetching the program list",
        "Obteniendo la lista de programas",
    ),
    (
        "apps_updating",
        "Dasturlar yangilanmoqda",
        "Обновление программ",
        "Updating programs",
        "Actualizando aplicaciones",
    ),
    (
        "apps_updating_progress",
        "Dasturlar yangilanmoqda: {} ({}/{}) {}%",
        "Обновление программ: {} ({}/{}) {}%",
        "Updating programs: {} ({}/{}) {}%",
        "Actualizando aplicaciones: {} ({}/{}) {}%",
    ),
    (
        "vimora_installing",
        "VIMORA {} o'rnatilmoqda",
        "VIMORA {} устанавливается",
        "VIMORA {} installing",
        "VIMORA {} instalando",
    ),
    (
        "vimora_installing_swap",
        "VIMORA {} o'rnatilmoqda (2-usul)",
        "VIMORA {} устанавливается (способ 2)",
        "VIMORA {} installing (method 2)",
        "VIMORA {} instalando (método 2)",
    ),
    (
        "vimora_installing_step",
        "VIMORA {} o'rnatilmoqda · {}",
        "VIMORA {} устанавливается · {}",
        "VIMORA {} installing · {}",
        "VIMORA {} instalando · {}",
    ),
    (
        "vimora_downloading",
        "VIMORA {} yuklanmoqda {}%",
        "VIMORA {} скачивается {}%",
        "VIMORA {} downloading {}%",
        "VIMORA {} descargando {}%",
    ),
    (
        "vimora_downloading_swap",
        "VIMORA {} yuklanmoqda (2-usul) {}%",
        "VIMORA {} скачивается (способ 2) {}%",
        "VIMORA {} downloading (method 2) {}%",
        "VIMORA {} descargando (método 2) {}%",
    ),
    (
        "vimora_powering_off",
        "VIMORA o'chirilmoqda",
        "VIMORA выключается",
        "VIMORA powering off",
        "VIMORA apagándose",
    ),
    (
        "uninstalling_app",
        "Dastur o'chirilmoqda",
        "Удаление программы",
        "Uninstalling the program",
        "Desinstalando la aplicación",
    ),
    // words for the installer's current step, appended after "VIMORA X o'rnatilmoqda · …"
    (
        "step_files",
        "fayllar almashtirilmoqda",
        "замена файлов",
        "replacing files",
        "reemplazando archivos",
    ),
    (
        "step_setup",
        "sozlanmoqda",
        "настройка",
        "configuring",
        "configurando",
    ),
    (
        "step_done",
        "tugatilmoqda",
        "завершение",
        "finishing",
        "finalizando",
    ),
    // the "installing" verb on its own: used to build the busy strings above AND as the marker the
    // student/about-window parsers look for. Keep it a substring of every *installing* busy string.
    (
        "installing_verb",
        "o'rnatilmoqda",
        "устанавливается",
        "installing",
        "instalando",
    ),
    // ── results: one-shot messages pushed to the teacher ──
    (
        "changes_found",
        "{} ta o'zgarish topildi",
        "Найдено изменений: {}",
        "{} changes found",
        "{} cambios encontrados",
    ),
    (
        "updates_count",
        "Yangilanishlar: tizim {} ta, dasturlar {} ta",
        "Обновлений: {} системных, {} программ",
        "Updates: {} system, {} programs",
        "Actualizaciones: {} del sistema, {} programas",
    ),
    (
        "vimora_not_updated",
        "VIMORA yangilanmadi: {}",
        "VIMORA не обновился: {}",
        "VIMORA did not update: {}",
        "VIMORA no se actualizó: {}",
    ),
    (
        "vimora_installed",
        "VIMORA {} o'rnatildi",
        "VIMORA {} установлен",
        "VIMORA {} installed",
        "VIMORA {} instalado",
    ),
    (
        "vimora_install_retry",
        "VIMORA {} o'rnatilmadi ({}, {}-urinish) — keyinroq yana urinib ko'riladi",
        "VIMORA {} не удалось установить ({}, попытка {}) — повторим позже",
        "VIMORA {} could not be installed ({}, attempt {}) — will try again later",
        "VIMORA {} no se pudo instalar ({}, intento {}) — se reintentará más tarde",
    ),
    (
        "vimora_latest",
        "VIMORA {} — eng so'nggi versiya",
        "VIMORA {} — последняя версия",
        "VIMORA {} — latest version",
        "VIMORA {} — última versión",
    ),
    (
        "vimora_installed_restarting",
        "VIMORA {} o'rnatildi — qayta ishga tushmoqda",
        "VIMORA {} установлен — перезапуск",
        "VIMORA {} installed — restarting",
        "VIMORA {} instalado — reiniciando",
    ),
    (
        "restarting",
        "{} — qayta yuklanmoqda",
        "{} — перезагрузка",
        "{} — reloading",
        "{} — reiniciando",
    ),
    (
        "unpaired",
        "O'qituvchidan ajratildi",
        "Отключено от учителя",
        "Unpaired from the teacher",
        "Desconectado del profesor",
    ),
    (
        "app_updates_changed",
        "Dastur yangilanishlari: {} ta o'zgardi ({} ta o'chirildi)",
        "Обновления программ: {} изменилось ({} удалено)",
        "App updates: {} changed ({} removed)",
        "Actualizaciones de aplicaciones: {} cambiaron ({} eliminadas)",
    ),
    (
        "computer_name",
        "Kompyuter nomi: {}{}",
        "Имя компьютера: {}{}",
        "Computer name: {}{}",
        "Nombre del equipo: {}{}",
    ),
    (
        "computer_name_plain",
        "Kompyuter nomi: {}",
        "Имя компьютера: {}",
        "Computer name: {}",
        "Nombre del equipo: {}",
    ),
    (
        "after_reboot",
        " (qayta yuklangandan keyin)",
        " (после перезагрузки)",
        " (after reboot)",
        " (tras reiniciar)",
    ),
    (
        "vimora_already_updating",
        "VIMORA allaqachon yangilanmoqda",
        "VIMORA уже обновляется",
        "VIMORA is already updating",
        "VIMORA ya se está actualizando",
    ),
    (
        "already_started",
        " (allaqachon boshlangan)",
        " (уже запущено)",
        " (already started)",
        " (ya iniciado)",
    ),
    (
        "uac_enabled",
        "UAC yoqildi — kompyuter qayta yuklangach kuchga kiradi",
        "UAC включён — вступит в силу после перезагрузки",
        "UAC enabled — takes effect after the computer restarts",
        "UAC activado — surte efecto tras reiniciar el equipo",
    ),
    (
        "uac_disabled",
        "UAC o'chirildi — kompyuter qayta yuklangach kuchga kiradi",
        "UAC отключён — вступит в силу после перезагрузки",
        "UAC disabled — takes effect after the computer restarts",
        "UAC desactivado — surte efecto tras reiniciar el equipo",
    ),
    // ── errors the teacher sees (bail! / job failures) ──
    (
        "another_job_running",
        "hozir boshqa jarayon ketmoqda: {}",
        "уже выполняется другой процесс: {}",
        "another process is running: {}",
        "ya hay otro proceso en curso: {}",
    ),
    (
        "bad_name",
        "noto'g'ri nom: 1–15 ta harf, raqam yoki '-'",
        "неверное имя: 1–15 букв, цифр или '-'",
        "invalid name: 1–15 letters, digits or '-'",
        "nombre no válido: 1–15 letras, dígitos o '-'",
    ),
    (
        "installer_frozen",
        "o'rnatuvchi qotib qoldi va to'xtatildi{}",
        "установщик завис и был остановлен{}",
        "the installer froze and was stopped{}",
        "el instalador se congeló y se detuvo{}",
    ),
    (
        "installer_error_code",
        "o'rnatuvchi xato kodi {}{}",
        "установщик вернул код ошибки {}{}",
        "the installer returned error code {}{}",
        "el instalador devolvió el código de error {}{}",
    ),
    (
        "installer_incomplete",
        "o'rnatuvchi tugamadi{}",
        "установщик не завершился{}",
        "the installer did not finish{}",
        "el instalador no terminó{}",
    ),
    (
        "last_step",
        ", oxirgi qadam: {}",
        ", последний шаг: {}",
        ", last step: {}",
        ", último paso: {}",
    ),
    (
        "installer_not_started",
        ", o'rnatuvchi umuman ishga tushmadi",
        ", установщик вообще не запустился",
        ", the installer never started",
        ", el instalador ni siquiera se inició",
    ),
    (
        "update_file_read",
        "yangilanish faylini o'qib bo'lmadi",
        "не удалось прочитать файл обновления",
        "could not read the update file",
        "no se pudo leer el archivo de actualización",
    ),
    (
        "file_name_missing",
        "fayl nomi yo'q",
        "нет имени файла",
        "no file name",
        "falta el nombre del archivo",
    ),
    (
        "setup_start_failed",
        "setup ishga tushmadi",
        "не удалось запустить setup",
        "could not start setup",
        "no se pudo iniciar setup",
    ),
    (
        "setup_status_read",
        "setup holatini o'qib bo'lmadi",
        "не удалось прочитать состояние setup",
        "could not read the setup state",
        "no se pudo leer el estado de setup",
    ),
    (
        "setup_error_code",
        "setup xato kodi {}",
        "код ошибки setup {}",
        "setup error code {}",
        "código de error de setup {}",
    ),
    (
        "setup_timeout",
        "setup 90 soniyada tugamadi",
        "setup не завершился за 90 секунд",
        "setup did not finish within 90 seconds",
        "setup no terminó en 90 segundos",
    ),
    // ── IPC: replies to the teacher's commands (service.rs) ──
    (
        "not_connected",
        "o'qituvchi bilan bog'lanmagan",
        "нет связи с учителем",
        "not connected to the teacher",
        "sin conexión con el profesor",
    ),
    (
        "no_teacher_session",
        "o'qituvchi sessiyasi yo'q",
        "нет сессии учителя",
        "no teacher session",
        "sin sesión del profesor",
    ),
    (
        "bad_signature",
        "imzo noto'g'ri — buyruq rad etildi",
        "неверная подпись — команда отклонена",
        "invalid signature — command rejected",
        "firma no válida — comando rechazado",
    ),
    (
        "bad_command",
        "noto'g'ri buyruq: {}",
        "неверная команда: {}",
        "invalid command: {}",
        "comando no válido: {}",
    ),
    (
        "disconnected_from_teacher",
        "Kompyuter o'qituvchidan ajratildi",
        "Компьютер отключён от учителя",
        "The computer was disconnected from the teacher",
        "El equipo fue desconectado del profesor",
    ),
    (
        "bsod_reboot",
        "Kompyuter ko'k ekran (BSOD) bilan qayta yuklangan ({}): {}",
        "Компьютер перезагрузился с синим экраном (BSOD) ({}): {}",
        "The computer rebooted with a blue screen (BSOD) ({}): {}",
        "El equipo se reinició con pantalla azul (BSOD) ({}): {}",
    ),
];

#[cfg(test)]
mod tests {
    use super::*;

    fn rows() -> impl Iterator<Item = &'static Row> {
        ALL.iter().flat_map(|t| t.iter())
    }

    #[test]
    fn every_key_has_four_languages() {
        for row in rows() {
            let (key, uz, ru, en, es) = *row;
            for (lang, s) in [("uz", uz), ("ru", ru), ("en", en), ("es", es)] {
                assert!(!s.is_empty(), "{key} empty for {lang}");
                assert_ne!(s, key, "{key} fell back to the key for {lang}");
            }
        }
    }

    #[test]
    fn no_duplicate_keys() {
        let mut keys: Vec<&str> = rows().map(|r| r.0).collect();
        let n = keys.len();
        keys.sort();
        keys.dedup();
        assert_eq!(keys.len(), n, "duplicate key in the msg tables");
    }

    /// Every translation must have the same number of `{}` slots as the Uzbek source, so `tf`
    /// fills the same arguments in every language.
    #[test]
    fn placeholders_match_in_every_language() {
        for row in rows() {
            let (key, uz, ru, en, es) = *row;
            let want = uz.matches("{}").count();
            for (lang, s) in [("ru", ru), ("en", en), ("es", es)] {
                assert_eq!(
                    want,
                    s.matches("{}").count(),
                    "{key}: {} slot count differs for {lang}",
                    "{}"
                );
            }
        }
    }

    /// `tf` counts `{}` in the template; a translation using different placeholder syntax would
    /// leave the argument unfilled. Catch `{0}`, `{name}`-style leftovers early.
    #[test]
    fn no_named_placeholder_syntax() {
        for row in rows() {
            let (key, ..) = *row;
            for s in [row.1, row.2, row.3, row.4] {
                let rest = s.replace("{}", "");
                assert!(
                    !rest.contains('{') && !rest.contains('}'),
                    "{key}: braces left after removing {{}} in {s:?}"
                );
            }
        }
    }

    #[test]
    fn unknown_language_falls_back_to_uzbek() {
        assert_eq!(t("fr", "vimora_installed"), t("uz", "vimora_installed"));
        assert_eq!(t("xx", "unpaired"), "O'qituvchidan ajratildi");
    }

    #[test]
    fn tf_fills_slots_in_order() {
        let v = "0.3.85";
        assert_eq!(
            tf("es", "vimora_installed", &[&v]),
            "VIMORA 0.3.85 instalado"
        );
        let (id, a, b, p) = ("Edge", "1", "3", "45");
        assert_eq!(
            tf("es", "apps_updating_progress", &[&id, &a, &b, &p]),
            "Actualizando aplicaciones: Edge (1/3) 45%"
        );
        // too few args: the leftover slot stays literal, nothing panics
        let name = "PC-01";
        assert_eq!(
            tf("es", "computer_name", &[&name]),
            "Nombre del equipo: PC-01{}"
        );
    }

    #[test]
    fn uzbek_column_matches_the_old_hardcoded_text() {
        // the strings the student used to build by hand, byte for byte
        let v = "0.3.85";
        assert_eq!(
            tf("uz", "vimora_installing", &[&v]),
            "VIMORA 0.3.85 o'rnatilmoqda"
        );
        let n = "3";
        assert_eq!(tf("uz", "changes_found", &[&n]), "3 ta o'zgarish topildi");
        assert_eq!(t("uz", "installing_verb"), "o'rnatilmoqda");
        // every *installing* busy string must contain the verb the parsers look for
        for key in [
            "vimora_installing",
            "vimora_installing_swap",
            "vimora_installing_step",
            "installing_updates",
        ] {
            assert!(
                t("uz", key).contains(t("uz", "installing_verb")),
                "{key} does not contain the installing verb"
            );
        }
    }

    /// The teacher reads the progress percent from the last space-separated token of a busy
    /// string (`… 45%`), in every language.
    #[test]
    fn progress_strings_end_with_a_percent_token() {
        for key in [
            "apps_updating_progress",
            "vimora_downloading",
            "vimora_downloading_swap",
        ] {
            for lang in ["uz", "ru", "en", "es"] {
                let s = t(lang, key);
                let last = s.rsplit(' ').next().unwrap_or("");
                assert!(
                    last.ends_with('%'),
                    "{key} ({lang}): {s:?} does not end with a percent token"
                );
            }
        }
    }

    /// The teacher keys its "VIMORA update running/failed" state off the word VIMORA in the
    /// message, so every VIMORA-update string keeps it.
    #[test]
    fn vimora_messages_keep_the_vimora_word() {
        for key in [
            "vimora_updating",
            "vimora_updating_swap",
            "vimora_checking",
            "vimora_installing",
            "vimora_installing_swap",
            "vimora_installing_step",
            "vimora_downloading",
            "vimora_downloading_swap",
            "vimora_powering_off",
            "vimora_not_updated",
            "vimora_installed",
            "vimora_install_retry",
            "vimora_latest",
            "vimora_installed_restarting",
            "vimora_already_updating",
        ] {
            for lang in ["uz", "ru", "en", "es"] {
                assert!(
                    t(lang, key).to_lowercase().contains("vimora"),
                    "{key} ({lang}) lost the VIMORA word: {:?}",
                    t(lang, key)
                );
            }
        }
    }
}
