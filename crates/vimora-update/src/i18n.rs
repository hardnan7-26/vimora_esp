//! User-facing messages of the self-updater: Uzbek (source text), Russian, English and Spanish.
//!
//! Source strings are written in Uzbek and double as lookup keys (gettext style). The apps set the
//! PC language once at start-up with [`set_lang`]; [`t`] returns the text of a template for the
//! current language and falls back to the Uzbek source when a row is missing, so a forgotten string
//! never breaks an update. Templates with `{}` slots are filled in order by [`tf`].
//!
//! The Uzbek column is kept byte-identical to the old hard-coded text: a PC set to `uz` sees exactly
//! what it saw before. Two rows (`{cmd} ishga tushmadi`, `{cmd}: {}`) keep the old `{cmd}` named
//! placeholder; the caller fills it, because [`tf`] substitutes `{}` slots only, like the student's
//! `msg::tf`.

use std::sync::atomic::{AtomicU8, Ordering};

/// One row per message: `(uz_template, ru, en, es)`. The Uzbek template is the lookup key.
static ROWS: &[(&str, &str, &str, &str)] = &[
    (
        "imzo fayli buzilgan",
        "файл подписи повреждён",
        "signature file is corrupted",
        "el archivo de firma está dañado",
    ),
    (
        "yangilanish imzosi noto'g'ri — o'rnatilmaydi",
        "неверная подпись обновления — установка не выполняется",
        "invalid update signature — not installing",
        "firma de actualización no válida — no se instalará",
    ),
    (
        "so'nggi reliz topilmadi",
        "последний релиз не найден",
        "latest release not found",
        "no se encontró la última versión",
    ),
    (
        "GitHub bilan bog'lanib bo'lmadi",
        "не удалось связаться с GitHub",
        "could not connect to GitHub",
        "no se pudo conectar con GitHub",
    ),
    (
        "GitHub javobi tushunarsiz",
        "непонятный ответ GitHub",
        "unreadable GitHub response",
        "respuesta de GitHub incomprensible",
    ),
    (
        "so'nggi reliz hali tayyor emas",
        "последний релиз ещё не готов",
        "latest release is not ready yet",
        "la última versión aún no está lista",
    ),
    (
        "yuklab olib bo'lmadi (internet yoki GitHub javob bermadi)",
        "не удалось скачать (нет интернета или GitHub не отвечает)",
        "could not download (no internet or GitHub did not respond)",
        "no se pudo descargar (sin internet o GitHub no respondió)",
    ),
    (
        "yuklab olish to'xtab qoldi: 20 soniya davomida ma'lumot kelmadi",
        "скачивание остановилось: 20 секунд не поступали данные",
        "download stalled: no data received for 20 seconds",
        "la descarga se detuvo: no llegaron datos durante 20 segundos",
    ),
    (
        "relizda SHA256SUMS yo'q",
        "в релизе нет SHA256SUMS",
        "SHA256SUMS is missing from the release",
        "falta SHA256SUMS en la versión",
    ),
    (
        "relizda imzo (SHA256SUMS.sig) yo'q",
        "в релизе нет подписи (SHA256SUMS.sig)",
        "signature (SHA256SUMS.sig) is missing from the release",
        "falta la firma (SHA256SUMS.sig) en la versión",
    ),
    (
        "imzolangan ro'yxatda o'rnatuvchi topilmadi",
        "в подписанном списке не найден установщик",
        "no installer found in the signed list",
        "no se encontró el instalador en la lista firmada",
    ),
    (
        "fayl buzilgan (SHA-256 mos kelmadi)",
        "файл повреждён (SHA-256 не совпадает)",
        "file is corrupted (SHA-256 mismatch)",
        "el archivo está dañado (SHA-256 no coincide)",
    ),
    (
        "fayl imzolangan ro'yxatda yo'q",
        "файла нет в подписанном списке",
        "file is not in the signed list",
        "el archivo no está en la lista firmada",
    ),
    (
        "fayl nomida versiya yo'q",
        "в имени файла нет версии",
        "version is missing from the file name",
        "falta la versión en el nombre del archivo",
    ),
    (
        "yangilanish faylini saqlab bo'lmadi: {}",
        "не удалось сохранить файл обновления: {}",
        "could not save the update file: {}",
        "no se pudo guardar el archivo de actualización: {}",
    ),
    (
        "o'rnatuvchini ishga tushirib bo'lmadi",
        "не удалось запустить установщик",
        "could not start the installer",
        "no se pudo iniciar el instalador",
    ),
    (
        "pkexec topilmadi",
        "pkexec не найден",
        "pkexec not found",
        "no se encontró pkexec",
    ),
    (
        "o'rnatish bekor qilindi yoki xato bilan tugadi",
        "установка отменена или завершилась с ошибкой",
        "installation was cancelled or failed",
        "la instalación se canceló o terminó con un error",
    ),
    (
        "yangilanish papkasi yo'q",
        "нет папки обновления",
        "update folder is missing",
        "falta la carpeta de actualización",
    ),
    (
        "o'rnatuvchini ishga tushirib bo'lmadi ({})",
        "не удалось запустить установщик ({})",
        "could not start the installer ({})",
        "no se pudo iniciar el instalador ({})",
    ),
    (
        "{cmd} ishga tushmadi",
        "{cmd} не запустился",
        "{cmd} did not start",
        "{cmd} no se inició",
    ),
    ("{cmd}: {}", "{cmd}: {}", "{cmd}: {}", "{cmd}: {}"),
];

/// 0 = uz (default), 1 = ru, 2 = en, 3 = es.
static LANG: AtomicU8 = AtomicU8::new(0);

/// Sets the interface language: `"uz"`, `"ru"`, `"en"` or `"es"`; anything else is Uzbek.
pub fn set_lang(code: &str) {
    LANG.store(
        match code {
            "ru" => 1,
            "en" => 2,
            "es" => 3,
            _ => 0,
        },
        Ordering::Relaxed,
    );
}

/// The text of `uz` in the current language: the Uzbek template itself for `uz` (or an unknown key).
pub fn t(uz: &'static str) -> &'static str {
    let lang = LANG.load(Ordering::Relaxed);
    if lang == 0 {
        return uz;
    }
    match ROWS.iter().find(|r| r.0 == uz) {
        Some(row) => match lang {
            1 => row.1,
            2 => row.2,
            3 => row.3,
            _ => uz,
        },
        None => uz,
    }
}

/// Like [`t`], filling each `{}` in the template with the next argument, in order. A template with
/// more `{}` than arguments leaves the extra slots as they are; extra arguments are ignored.
pub fn tf(uz: &'static str, args: &[&dyn std::fmt::Display]) -> String {
    let tmpl = t(uz);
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

/// True when `msg` is the "cannot reach GitHub" / "latest release not found" error, in any of the
/// four languages (the app formats it as `{e:#}`, so the matched text is embedded in `msg`). No
/// internet is normal in a classroom: the student skips the teacher alarm for these.
pub fn is_offline_error(msg: &str) -> bool {
    const OFFLINE: [&str; 2] = ["GitHub bilan bog'lanib bo'lmadi", "so'nggi reliz topilmadi"];
    ROWS.iter()
        .filter(|row| OFFLINE.contains(&row.0))
        .flat_map(|row| [row.0, row.1, row.2, row.3])
        .any(|text| msg.contains(text))
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::collections::HashSet;
    use std::sync::{Mutex, MutexGuard};

    /// The language is process-wide; tests that change it take turns.
    static LOCK: Mutex<()> = Mutex::new(());

    fn lock() -> MutexGuard<'static, ()> {
        LOCK.lock().unwrap_or_else(|e| e.into_inner())
    }

    fn row(uz: &str) -> (&'static str, &'static str, &'static str, &'static str) {
        *ROWS
            .iter()
            .find(|r| r.0 == uz)
            .unwrap_or_else(|| panic!("missing translation row {uz:?}"))
    }

    #[test]
    fn rows_are_well_formed() {
        let mut seen = HashSet::new();
        for r in ROWS {
            let cols = [r.0, r.1, r.2, r.3];
            for (i, col) in cols.iter().enumerate() {
                assert!(!col.trim().is_empty(), "empty column {i} in {:?}", r.0);
            }
            assert!(seen.insert(r.0), "duplicate uz key {:?}", r.0);
            let slots = r.0.matches("{}").count();
            for (i, col) in cols.iter().enumerate().skip(1) {
                assert_eq!(
                    col.matches("{}").count(),
                    slots,
                    "`{{}}` count differs in column {i} of {:?}",
                    r.0
                );
            }
            let named = r.0.matches("{cmd}").count();
            for (i, col) in cols.iter().enumerate().skip(1) {
                assert_eq!(
                    col.matches("{cmd}").count(),
                    named,
                    "`{{cmd}}` count differs in column {i} of {:?}",
                    r.0
                );
            }
        }
        assert!(
            ROWS.len() >= 22,
            "expected at least 22 rows, got {}",
            ROWS.len()
        );
    }

    #[test]
    fn every_language_uses_its_column() {
        let _g = lock();
        for (code, col) in [("uz", 0usize), ("ru", 1), ("en", 2), ("es", 3)] {
            set_lang(code);
            for r in ROWS {
                let want = match col {
                    0 => r.0,
                    1 => r.1,
                    2 => r.2,
                    _ => r.3,
                };
                assert_eq!(t(r.0), want, "{code}: {}", r.0);
            }
        }
        set_lang("uz");
    }

    #[test]
    fn unknown_language_and_unknown_key_fall_back_to_uzbek() {
        let _g = lock();
        let key = "imzo fayli buzilgan";
        for code in ["", "fr", "de", "uz", "UZ", "es-ES"] {
            set_lang(code);
            assert_eq!(
                t(key),
                row(key).0,
                "code {code:?} should fall back to Uzbek"
            );
        }
        set_lang("es");
        assert_eq!(t("yo'q"), "yo'q");
        assert_eq!(t("key not in table"), "key not in table");
        set_lang("uz");
    }

    #[test]
    fn tf_fills_slots_in_order_and_keeps_leftovers() {
        let _g = lock();
        let save = "yangilanish faylini saqlab bo'lmadi: {}";
        set_lang("uz");
        assert_eq!(
            tf(save, &[&"C:\\Users\\Vimora\\x.exe"]),
            "yangilanish faylini saqlab bo'lmadi: C:\\Users\\Vimora\\x.exe"
        );
        set_lang("ru");
        assert_eq!(tf(save, &[&7]), "не удалось сохранить файл обновления: 7");
        set_lang("en");
        assert_eq!(tf(save, &[&"a"]), "could not save the update file: a");
        set_lang("es");
        assert_eq!(
            tf(save, &[&"a"]),
            "no se pudo guardar el archivo de actualización: a"
        );
        // Leftover `{}` slots stay literal; extra arguments are ignored.
        assert_eq!(tf("{} va {}", &[&1]), "1 va {}");
        assert_eq!(
            tf("pkexec topilmadi", &[&"ignored"]),
            "no se encontró pkexec"
        );
        // `{cmd}` is a named placeholder of the old format strings, not a `{}` slot.
        assert_eq!(tf("{cmd}: {}", &[&"boom"]), "{cmd}: boom");
        set_lang("uz");
    }

    #[test]
    fn is_offline_error_covers_every_language() {
        let _g = lock();
        let keys = ["GitHub bilan bog'lanib bo'lmadi", "so'nggi reliz topilmadi"];
        for (code, col) in [("uz", 0usize), ("ru", 1), ("en", 2), ("es", 3)] {
            set_lang(code);
            for key in keys {
                let r = row(key);
                let text = match col {
                    0 => r.0,
                    1 => r.1,
                    2 => r.2,
                    _ => r.3,
                };
                assert!(is_offline_error(text), "{code}: {text}");
                // The app wraps the error as `{e:#}` ("<message>: <detail>").
                assert!(
                    is_offline_error(&format!("{text}: connection refused")),
                    "{code}: {text}"
                );
            }
        }
        // The check does not depend on the language currently set.
        set_lang("en");
        assert!(is_offline_error("GitHub bilan bog'lanib bo'lmadi"));
        set_lang("uz");
        assert!(is_offline_error("no se pudo conectar con GitHub"));
        set_lang("ru");
        assert!(is_offline_error("no se encontró la última versión"));
        set_lang("es");
        assert!(is_offline_error("последний релиз не найден"));
        // Other errors are not offline errors.
        for code in ["uz", "ru", "en", "es"] {
            set_lang(code);
            assert!(!is_offline_error(t("imzo fayli buzilgan")));
            assert!(!is_offline_error(t("GitHub javobi tushunarsiz")));
        }
        assert!(!is_offline_error(""));
        set_lang("uz");
    }
}
