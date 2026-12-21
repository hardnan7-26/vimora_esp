//! Teacher-visible messages from the student agent core: `sh.rs`, `agent/*`, `privileged.rs`,
//! `service.rs`. Keys are prefixed `ag_` to keep this table separate from the other groups.
//!
//! Row shape: `(key, uz, ru, en, es)`. The Uzbek column is the old hard-coded text, byte for
//! byte; placeholders `{}` keep the same count and order in every language.
use super::Row;

pub(super) static TABLE: &[Row] = &[
    // ── sh.rs: system tools run on the student PC ──
    ("ag_sh_not_found", "{} topilmadi", "программа {} не найдена", "{} not found", "no se encontró {}"),
    ("ag_sh_failed", "{} xato: {}", "ошибка {}: {}", "{} error: {}", "error de {}: {}"),
    ("ag_sh_reboot_notice", "VIMORA: kompyuter qayta yuklanmoqda", "VIMORA: компьютер перезагружается", "VIMORA: the computer is restarting", "VIMORA: el equipo se está reiniciando"),
    // ── service.rs: IPC to the Vimora service ──
    ("ag_service_no_reply", "VIMORA xizmati javob bermadi", "служба VIMORA не ответила", "the VIMORA service did not respond", "el servicio VIMORA no respondió"),
    // ── agent/session.rs ──
    ("ag_tamper_restart", "VIMORA jarayoni to'xtatilgan edi va qayta ishga tushirildi", "процесс VIMORA был остановлен и запущен заново", "the VIMORA process had been stopped and was restarted", "el proceso VIMORA se había detenido y se reinició"),
    ("ag_allow_cleared", "dasturlar: oq ro'yxat o'chirildi", "программы: белый список очищен", "programs: allowlist cleared", "programas: lista blanca borrada"),
    ("ag_allow_only_n", "faqat {} ta dasturga ruxsat", "разрешено программ: {}", "only {} programs allowed", "solo se permiten {} programas"),
    ("ag_allow_windows_only", "oq ro'yxat faqat Windows'da ishlaydi", "белый список работает только в Windows", "the allowlist works only on Windows", "la lista blanca solo funciona en Windows"),
    ("ag_blocked_n", "{} ta dastur bloklandi", "заблокировано программ: {}", "{} programs blocked", "{} programas bloqueados"),
    ("ag_old_teacher_version", "eski o'qituvchi versiyasi: o'qituvchini yangilang", "старая версия учителя: обновите программу учителя", "old teacher version: update the teacher program", "versión antigua del profesor: actualice el programa del profesor"),
    ("ag_chat_delivered", "xabar yetkazildi", "сообщение доставлено", "message delivered", "mensaje entregado"),
    ("ag_open_url", "ochildi: {}", "открыто: {}", "opened: {}", "abierto: {}"),
    ("ag_program_started", "ishga tushdi: {}", "запущено: {}", "started: {}", "iniciado: {}"),
    ("ag_file_saved", "saqlandi: {}", "сохранено: {}", "saved: {}", "guardado: {}"),
    ("ag_bad_file_name", "fayl nomi noto'g'ri", "неверное имя файла", "invalid file name", "nombre de archivo no válido"),
    ("ag_service_bad_reply", "VIMORA xizmati noto'g'ri javob berdi", "служба VIMORA вернула неверный ответ", "the VIMORA service gave a wrong reply", "el servicio VIMORA dio una respuesta incorrecta"),
    ("ag_service_unreachable", "VIMORA xizmatiga ulanib bo'lmadi: {} — bu kompyuterda bajarilganda: {}", "не удалось подключиться к службе VIMORA: {} — при выполнении на этом компьютере: {}", "could not connect to the VIMORA service: {} — when run on this computer: {}", "no se pudo conectar al servicio VIMORA: {} — al ejecutarlo en este equipo: {}"),
    ("ag_not_paired_yet", "kompyuter hali o'qituvchiga bog'lanmagan", "компьютер ещё не подключён к учителю", "the computer is not connected to the teacher yet", "el equipo aún no está conectado al profesor"),
    // Power results: what the teacher reads after Shutdown / Restart / Logoff was carried out.
    ("ag_power_shutdown", "O'chirilmoqda", "Выключение", "Shutting down", "Apagando"),
    ("ag_power_restart", "Qayta yuklanmoqda", "Перезагрузка", "Restarting", "Reiniciando"),
    ("ag_power_logoff", "Seansdan chiqarilmoqda", "Выход из сеанса", "Logging off", "Cerrando sesión"),
    // ── agent/tasks.rs: keyword watcher alert ──
    ("ag_keyword_blocked", "taqiqlangan so'z \"{}\" — {}", "запрещённое слово «{}» — {}", "forbidden word \"{}\" — {}", "palabra prohibida \"{}\" — {}"),
    // ── agent/mod.rs: graphics probe fault ──
    ("ag_no_graphics", "Bu kompyuterda oynalarni chizib bo'lmadi (grafik drayver?) — qulf ekrani va xabarlar ishlamasligi mumkin", "на этом компьютере не удалось отрисовать окна (проблема с графическим драйвером?) — экран блокировки и сообщения могут не работать", "windows could not be drawn on this computer (graphics driver?) — the lock screen and messages may not work", "no se pudieron dibujar las ventanas en este equipo (¿controlador gráfico?) — la pantalla de bloqueo y los mensajes pueden no funcionar"),
    // ── agent/overlay_supervisor.rs: lock screen could not open ──
    ("ag_lock_screen_no_open", "Qulf ekrani bu kompyuterda ochilmayapti: grafik drayverni yangilang ({})", "экран блокировки не открывается на этом компьютере: обновите графический драйвер ({})", "the lock screen does not open on this computer: update the graphics driver ({})", "la pantalla de bloqueo no se abre en este equipo: actualice el controlador gráfico ({})"),
    // ── agent/chat_supervisor.rs: chat panel could not be spawned ──
    ("ag_chat_no_stdin", "no stdin", "нет stdin", "no stdin", "sin stdin"),
    ("ag_chat_no_stdout", "no stdout", "нет stdout", "no stdout", "sin stdout"),
    // ── agent/lesson_supervisor.rs: lesson window did not open ({what} = poll|banner|test) ──
    ("ag_window_not_opened", "{}: oyna ochilmadi", "{}: окно не открылось", "{}: window did not open", "{}: no se pudo abrir la ventana"),
    // ── privileged.rs: overlay content / Shadow mode ──
    ("ag_uwf_no_changes", "bu tizimda overlay tarkibini ko'rib bo'lmaydi (Windows UWF) — yo'lni qo'lda kiriting", "в этой системе нельзя просмотреть содержимое overlay (Windows UWF) — введите путь вручную", "the overlay content cannot be viewed on this system (Windows UWF) — enter the path manually", "en este sistema no se puede ver el contenido del overlay (Windows UWF) — introduzca la ruta manualmente"),
    // ── privileged.rs: update by swapping the program file ──
    ("ag_no_program_dir", "dastur papkasi yo'q", "нет папки программы", "no program folder", "no existe la carpeta del programa"),
    ("ag_new_file_not_copied", "yangi fayl nusxalanmadi", "новый файл не скопирован", "the new file was not copied", "no se copió el archivo nuevo"),
    ("ag_download_incomplete", "yuklangan fayl to'liq emas: {} / {} bayt", "загруженный файл неполный: {} / {} байт", "the downloaded file is incomplete: {} / {} bytes", "el archivo descargado está incompleto: {} / {} bytes"),
    ("ag_old_file_move", "eski faylni chetga surib bo'lmadi: {}", "не удалось отложить старый файл: {}", "could not move the old file aside: {}", "no se pudo apartar el archivo antiguo: {}"),
    ("ag_restore_old_file_failed", "QAYTARISH XATOSI: eski fayl {} joyiga qaytmadi: {}", "ОШИБКА ВОССТАНОВЛЕНИЯ: старый файл {} не вернулся на место: {}", "RESTORE ERROR: the old file {} could not be put back: {}", "ERROR DE RESTAURACIÓN: el archivo antiguo {} no se pudo devolver a su sitio: {}"),
    ("ag_new_file_swap_failed_restored", "yangi faylni joyiga qo'yib bo'lmadi: {}; eski versiya qaytarildi", "не удалось поместить новый файл на место: {}; старая версия восстановлена", "could not put the new file in place: {}; the old version was restored", "no se pudo colocar el archivo nuevo en su sitio: {}; se restauró la versión anterior"),
    ("ag_new_file_swap_failed", "yangi faylni joyiga qo'yib bo'lmadi: {}; {}", "не удалось поместить новый файл на место: {}; {}", "could not put the new file in place: {}; {}", "no se pudo colocar el archivo nuevo en su sitio: {}; {}"),
    ("ag_failed_file_move", "xato faylni chetga surish: {}", "отложить ошибочный файл: {}", "moving the failed file aside: {}", "apartar el archivo fallido: {}"),
    ("ag_restore_old_file", "eski faylni qaytarish: {}", "восстановление старого файла: {}", "restoring the old file: {}", "restaurar el archivo antiguo: {}"),
    ("ag_reregister_old_file", "eski faylni qayta ro'yxatdan o'tkazish: {}", "повторная регистрация старого файла: {}", "registering the old file again: {}", "volver a registrar el archivo antiguo: {}"),
    ("ag_old_version_restored", "eski versiya qaytarildi", "старая версия восстановлена", "the old version was restored", "se restauró la versión anterior"),
    ("ag_restore_error", "QAYTARISH XATOSI: {}", "ОШИБКА ВОССТАНОВЛЕНИЯ: {}", "RESTORE ERROR: {}", "ERROR DE RESTAURACIÓN: {}"),
    ("ag_setup_failed", "setup muvaffaqiyatsiz: {}; {}", "setup не удался: {}; {}", "setup failed: {}; {}", "setup falló: {}; {}"),
    // ── privileged.rs: application list / installs / power / uninstall / UAC ──
    ("ag_apps_found", "{} ta dastur topildi", "найдено программ: {}", "{} programs found", "{} programas encontrados"),
    ("ag_windows_only_file", "bu fayl faqat Windows uchun", "этот файл только для Windows", "this file is for Windows only", "este archivo es solo para Windows"),
    ("ag_frozen_install", "Muzlatish yoqilgan: VIMORA {} ni o'rnatish uchun avval uni o'chiring", "Заморозка включена: чтобы установить VIMORA {}, сначала отключите её", "Freeze is on: to install VIMORA {}, turn it off first", "La congelación está activada: para instalar VIMORA {}, desactívela primero"),
    ("ag_logoff_in_agent", "seansdan chiqarish foydalanuvchi agentida bajariladi", "выход из сеанса выполняется агентом пользователя", "logging off is done in the user agent", "el cierre de sesión se realiza en el agente del usuario"),
    ("ag_uninstaller_missing", "uninstall.exe topilmadi", "uninstall.exe не найден", "uninstall.exe not found", "no se encontró uninstall.exe"),
    ("ag_uac_windows_only", "UAC faqat Windowsda bor", "UAC есть только в Windows", "UAC is only available on Windows", "UAC solo existe en Windows"),
];
