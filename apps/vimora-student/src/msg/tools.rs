//! Teacher-visible messages from the student helper modules: `firewall.rs`, `devices.rs`,
//! `netcontrol.rs`, `updates.rs`, `apps.rs`, `secinfo.rs`, `system.rs`, `inputlock.rs`,
//! `sysmon.rs`, `closewin.rs`. Keys are prefixed `tool_` to keep this table separate from the
//! other groups.
//!
//! Row shape: `(key, uz, ru, en, es)`. The Uzbek column is the old hard-coded text, byte for
//! byte; placeholders `{}` keep the same count and order in every language.
use super::Row;

pub(super) static TABLE: &[Row] = &[
    // firewall.rs
    ("tool_fw_internet_off", "internet o'chirildi (mahalliy tarmoq ishlaydi)", "интернет отключён (локальная сеть работает)", "internet is off (local network works)", "internet desactivado (la red local funciona)"),
    ("tool_fw_ports_closed", "{} ta port yopildi", "закрыто портов: {}", "{} ports closed", "{} puertos cerrados"),
    ("tool_fw_no_limit", "Tarmoq: cheklov yo'q", "Сеть: ограничений нет", "Network: no limits", "Red: sin restricciones"),
    ("tool_fw_limit", "Tarmoq: {}", "Сеть: {}", "Network: {}", "Red: {}"),
    // devices.rs
    ("tool_dev_usb_ro", "USB (faqat o'qish)", "USB (только чтение)", "USB (read-only)", "USB (solo lectura)"),
    ("tool_dev_printer", "printer", "принтер", "printer", "impresora"),
    ("tool_dev_camera", "kamera", "камера", "camera", "cámara"),
    ("tool_dev_microphone", "mikrofon", "микрофон", "microphone", "micrófono"),
    ("tool_dev_sound", "ovoz", "звук", "sound", "sonido"),
    ("tool_dev_all_allowed", "Qurilmalar: hammasiga ruxsat", "Устройства: разрешено всё", "Devices: all allowed", "Dispositivos: todo permitido"),
    ("tool_dev_blocked", "Qurilmalar cheklandi: {}", "Устройства ограничены: {}", "Devices limited: {}", "Dispositivos restringidos: {}"),
    // netcontrol.rs
    ("tool_net_domains", "{} ta domen", "доменов: {}", "{} domains", "{} dominios"),
    ("tool_net_keywords", "{} ta kalit so'z", "ключевых слов: {}", "{} keywords", "{} palabras clave"),
    ("tool_net_disabled", "NetControl o'chirildi", "NetControl отключён", "NetControl is off", "NetControl desactivado"),
    ("tool_net_enabled", "NetControl: {}", "NetControl: {}", "NetControl: {}", "NetControl: {}"),
    ("tool_net_partial", "{} (faqat brauzer siyosati; hosts: {})", "{} (только политика браузеров; hosts: {})", "{} (browser policy only; hosts: {})", "{} (solo política del navegador; hosts: {})"),
    ("tool_net_allow_cleared", "Saytlar: oq ro'yxat o'chirildi", "Сайты: белый список удалён", "Sites: allow list cleared", "Sitios: lista blanca eliminada"),
    ("tool_net_allow_only", "Saytlar: faqat {} ta saytga ruxsat", "Сайты: разрешено только сайтов: {}", "Sites: only {} sites allowed", "Sitios: solo {} sitios permitidos"),
    ("tool_net_hosts_write", "{} ga yozib bo'lmadi (installer huquq bermagan?)", "не удалось записать в {} (установщик не дал прав?)", "could not write to {} (installer did not grant access?)", "no se pudo escribir en {} (¿el instalador no concedió permisos?)"),
    // updates.rs
    ("tool_upd_os_auto", "avtomatik", "автоматически", "automatic", "automático"),
    ("tool_upd_os_manual", "faqat o'qituvchidan", "только от учителя", "teacher only", "solo del profesor"),
    ("tool_upd_os_off", "o'chirilgan", "отключена", "disabled", "desactivado"),
    ("tool_upd_apps_auto", "avtomatik", "автоматически", "automatic", "automáticas"),
    ("tool_upd_apps_manual", "o'qituvchidan", "от учителя", "from the teacher", "del profesor"),
    ("tool_upd_policy", "Yangilanish siyosati: tizim — {}, dasturlar — {}", "Политика обновлений: система — {}, программы — {}", "Update policy: system — {}, apps — {}", "Política de actualizaciones: sistema — {}, aplicaciones — {}"),
    ("tool_upd_none_selected", "yangilanish tanlanmagan", "обновления не выбраны", "no updates selected", "no se seleccionó ninguna actualización"),
    ("tool_upd_win_installed", "Windows: {} ta yangilanish o'rnatildi", "Windows: установлено обновлений: {}", "Windows: {} updates installed", "Windows: {} actualizaciones instaladas"),
    ("tool_upd_win_error", "Windows Update xatosi: {}", "Ошибка Windows Update: {}", "Windows Update error: {}", "Error de Windows Update: {}"),
    ("tool_upd_win_ready", "Windows: tayyor", "Windows: готово", "Windows: ready", "Windows: listo"),
    ("tool_upd_win_found", "Windows: {} ta yangilanish", "Windows: обновлений: {}", "Windows: {} updates", "Windows: {} actualizaciones"),
    ("tool_upd_win_no_response", "Windows Update javob bermadi: {}", "Windows Update не ответил: {}", "Windows Update did not respond: {}", "Windows Update no respondió: {}"),
    ("tool_upd_linux_packages", "{} ta paket yangilandi", "обновлено пакетов: {}", "{} packages updated", "{} paquetes actualizados"),
    ("tool_upd_apt_updated", "apt: yangilandi", "apt: обновлено", "apt: updated", "apt: actualizado"),
    // apps.rs
    ("tool_apps_bad", "dastur noto'g'ri", "неверная программа", "invalid app", "aplicación no válida"),
    ("tool_apps_upgraded", "{} ta dastur yangilandi", "обновлено программ: {}", "{} apps updated", "{} aplicaciones actualizadas"),
    ("tool_apps_upgraded_partial", "{} ta dastur yangilandi, {} tasi o'rnatilmadi ({})", "обновлено программ: {}, не установлено: {} ({})", "{} apps updated, {} not installed ({})", "{} aplicaciones actualizadas, {} no instaladas ({})"),
    ("tool_apps_installer_error", "o'rnatuvchi xatosi ({})", "ошибка установщика ({})", "installer error ({})", "error del instalador ({})"),
    ("tool_apps_uninstall_failed", "o'chirilmadi: {}", "не удалось удалить: {}", "could not uninstall: {}", "no se pudo desinstalar: {}"),
    ("tool_apps_uninstalled", "{} o'chirildi", "{} удалена", "{} uninstalled", "{} desinstalada"),
    ("tool_apps_list_failed", "winget ro'yxat bermadi: {}", "winget не выдал список: {}", "winget did not return a list: {}", "winget no devolvió la lista: {}"),
    ("tool_apps_summary", "dasturlar: {}/{} yangilandi", "программы: обновлено {}/{}", "apps: {}/{} updated", "aplicaciones: {}/{} actualizadas"),
    // secinfo.rs
    ("tool_sec_bad_service", "noto'g'ri xizmat nomi", "неверное имя службы", "invalid service name", "nombre de servicio no válido"),
    ("tool_sec_svc_started", "{}: ishga tushirildi", "{}: запущена", "{}: started", "{}: iniciado"),
    ("tool_sec_svc_stopped", "{}: to'xtatildi", "{}: остановлена", "{}: stopped", "{}: detenido"),
    ("tool_sec_truncated", "\n… (davomi qirqildi)", "\n… (обрезано)", "\n… (truncated)", "\n… (recortado)"),
    ("tool_sec_done_empty", "(bajarildi, natija bo'sh)", "(выполнено, результат пуст)", "(done, empty result)", "(ejecutado, resultado vacío)"),
    ("tool_sec_error", "(xato)", "(ошибка)", "(error)", "(error)"),
    // system.rs
    ("tool_sys_bad_url", "only http(s) links are allowed", "разрешены только ссылки http(s)", "only http(s) links are allowed", "solo se permiten enlaces http(s)"),
    ("tool_sys_no_browser_window", "brauzer ishga tushirildi, lekin oyna paydo bo'lmadi (brauzer o'rnatilmagan yoki bloklangan bo'lishi mumkin)", "браузер запущен, но окно не появилось (возможно, браузер не установлен или заблокирован)", "the browser started but no window appeared (the browser may be missing or blocked)", "el navegador se inició, pero no apareció ninguna ventana (puede que el navegador no esté instalado o esté bloqueado)"),
    ("tool_sys_browser_open_failed", "brauzerni ochib bo'lmadi: {}", "не удалось открыть браузер: {}", "could not open the browser: {}", "no se pudo abrir el navegador: {}"),
    ("tool_sys_cannot_start", "cannot start {}", "не удалось запустить {}", "cannot start {}", "no se pudo iniciar {}"),
    ("tool_sys_prog_failed", "{} failed", "{} завершился с ошибкой", "{} failed", "{} falló"),
    ("tool_sys_file_not_found", "fayl topilmadi: {}", "файл не найден: {}", "file not found: {}", "archivo no encontrado: {}"),
    ("tool_sys_opened", "ochildi: {}", "открыто: {}", "opened: {}", "abierto: {}"),
    // inputlock.rs
    ("tool_input_unblocked", "klaviatura va sichqoncha ochildi", "клавиатура и мышь разблокированы", "keyboard and mouse unblocked", "teclado y ratón desbloqueados"),
    ("tool_input_blocked", "klaviatura va sichqoncha bloklandi", "клавиатура и мышь заблокированы", "keyboard and mouse blocked", "teclado y ratón bloqueados"),
    ("tool_input_kb_blocked", "klaviatura bloklandi", "клавиатура заблокирована", "keyboard blocked", "teclado bloqueado"),
    ("tool_input_mouse_blocked", "sichqoncha bloklandi", "мышь заблокирована", "mouse blocked", "ratón bloqueado"),
    ("tool_input_windows_only", "klaviatura/sichqonchani alohida bloklash hozircha faqat Windows'da", "раздельная блокировка клавиатуры/мыши пока только в Windows", "blocking keyboard and mouse separately is currently Windows-only", "bloquear teclado y ratón por separado solo está disponible en Windows por ahora"),
    // sysmon.rs
    ("tool_sysmon_not_found", "jarayon topilmadi (PID {})", "процесс не найден (PID {})", "process not found (PID {})", "proceso no encontrado (PID {})"),
    ("tool_sysmon_kill_denied", "{} (PID {}) ni yopib bo'lmadi: huquq yetmaydi", "{} (PID {}) не удалось закрыть: недостаточно прав", "{} (PID {}) could not be closed: insufficient permissions", "no se pudo cerrar {} (PID {}): permisos insuficientes"),
    ("tool_sysmon_killed", "{} (PID {}) yopildi", "{} (PID {}) закрыт", "{} (PID {}) closed", "{} (PID {}) cerrado"),
    // closewin.rs
    ("tool_close_count", "{} ta oyna yopildi", "закрыто окон: {}", "{} windows closed", "{} ventanas cerradas"),
    ("tool_close_unsupported", "bu tizimda ishlamaydi", "на этой системе не работает", "does not work on this system", "no funciona en este sistema"),
];
