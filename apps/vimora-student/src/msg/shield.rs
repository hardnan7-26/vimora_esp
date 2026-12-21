//! Teacher-visible messages from the freeze/shield subsystem: `shield/mod.rs`, `shield/sd.rs`,
//! `shield/uwf.rs`, `shield/overlayroot.rs`. Keys are prefixed `shield_` to keep this table
//! separate from the other groups.
//!
//! Row shape: `(key, uz, ru, en, es)`. The Uzbek column is the old hard-coded text, byte for
//! byte; placeholders `{}` keep the same count and order in every language.
use super::Row;

pub(super) static TABLE: &[Row] = &[
    // ── shield/mod.rs: commit cycle, changes, commit, engine, boot/arming, self-healing ──
    ("shield_queue_unprotected", "Shadow rejim yoqilmagan — vazifani to'g'ridan-to'g'ri bajaring", "Режим Shadow не включён — выполните задачу напрямую", "Shadow mode is not on — do the task directly", "El modo Shadow no está activado — realice la tarea directamente"),
    ("shield_queue_commit_cycle", "Commit sikli: qayta yuklanganda himoyasiz bajariladi va Shadow yana yoqiladi", "Цикл Commit: после перезагрузки задача выполнится без защиты, и Shadow снова включится", "Commit cycle: the task runs unprotected after a restart, and Shadow turns back on", "Ciclo de Commit: tras reiniciar, la tarea se ejecuta sin protección y Shadow se vuelve a activar"),
    ("shield_changes_not_active", "Shadow hozir ishlamayapti — o'zgarishlar allaqachon doim saqlanmoqda", "Shadow сейчас не работает — изменения уже сохраняются навсегда", "Shadow is not running now — changes are already being kept permanently", "Shadow no está activo ahora — los cambios ya se conservan de forma permanente"),
    ("shield_commit_failed", "commit bajarilmadi — {}", "Commit не выполнен — {}", "Commit failed — {}", "No se pudo hacer Commit — {}"),
    ("shield_commit_added", "Commit: {} ta o'zgarish Shadow ichiga qo'shildi", "Commit: в Shadow добавлено изменений: {}", "Commit: {} changes added to Shadow", "Commit: {} cambios añadidos a Shadow"),
    ("shield_commit_partial", "Commit: {} ta saqlandi, {} ta xato — {}", "Commit: сохранено {}, ошибок {} — {}", "Commit: {} saved, {} failed — {}", "Commit: {} guardados, {} con error — {}"),
    ("shield_engine_sd", "Muzlatish usuli: Shadow Defender", "Способ заморозки: Shadow Defender", "Freeze method: Shadow Defender", "Método de congelación: Shadow Defender"),
    ("shield_engine_uwf", "Muzlatish usuli: UWF (Windows)", "Способ заморозки: UWF (Windows)", "Freeze method: UWF (Windows)", "Método de congelación: UWF (Windows)"),
    ("shield_engine_auto", "Muzlatish usuli: avtomatik", "Способ заморозки: автоматически", "Freeze method: automatic", "Método de congelación: automático"),
    ("shield_cycle_done", "Commit sikli tugadi — Shadow qayta yoqilmoqda", "Цикл Commit завершён — Shadow снова включается", "Commit cycle finished — Shadow is turning back on", "Ciclo de Commit terminado — Shadow se vuelve a activar"),
    ("shield_reboot_failed", "qayta yuklab bo'lmadi: {}", "не удалось перезагрузить: {}", "could not restart: {}", "no se pudo reiniciar: {}"),
    ("shield_rearm_failed", "Shadow ni qayta yoqib bo'lmadi: {}", "не удалось снова включить Shadow: {}", "could not turn Shadow back on: {}", "no se pudo volver a activar Shadow: {}"),
    ("shield_freeze_armed", "Muzlatish yoqildi: endi qayta yuklanganda barcha o'zgarishlar o'chadi", "Заморозка включена: теперь при перезагрузке все изменения исчезнут", "Freeze is on: from now on every change is discarded on restart", "Congelación activada: a partir de ahora, todos los cambios se descartan al reiniciar"),
    ("shield_arm_failed", "Muzlatishni yoqib bo'lmadi: 3 marta qayta yuklandi, filtr ishga tushmadi", "Не удалось включить заморозку: 3 перезагрузки подряд, фильтр не запустился", "Could not turn Freeze on: 3 restarts in a row, the filter did not start", "No se pudo activar la congelación: 3 reinicios seguidos, el filtro no arrancó"),
    ("shield_arm_config_failed", "Muzlatishni sozlab bo'lmadi: {}", "Не удалось настроить заморозку: {}", "Could not configure Freeze: {}", "No se pudo configurar la congelación: {}"),
    ("shield_arm_configured", "Muzlatish sozlandi — kompyuter qayta yuklanmoqda", "Заморозка настроена — компьютер перезагружается", "Freeze is configured — the computer is restarting", "Congelación configurada — el equipo se está reiniciando"),
    ("shield_healed", "Shadow himoyasi o'chirilgan edi — avtomatik qayta yoqildi", "Защита Shadow была отключена — автоматически включена снова", "Shadow protection had been turned off — it was turned back on automatically", "La protección Shadow estaba desactivada — se volvió a activar automáticamente"),
    ("shield_heal_failed", "Shadow himoyasini tiklab bo'lmadi: {}", "Не удалось восстановить защиту Shadow: {}", "Could not restore Shadow protection: {}", "No se pudo restaurar la protección Shadow: {}"),
    ("shield_kept_failed", "Doim saqlanadigan: {} ta fayl saqlanmadi ({})", "Всегда сохраняемые: не сохранено файлов: {} ({})", "Always kept: {} file(s) were not saved ({})", "Siempre conservados: no se guardaron {} archivo(s) ({})"),
    ("shield_capacity", "Shadow xotirasi {}% ({} / {} MB) {}", "Память Shadow {}% ({} / {} МБ) {}", "Shadow storage {}% ({} / {} MB) {}", "Memoria de Shadow {}% ({} / {} MB) {}"),
    ("shield_capacity_almost_full", "deyarli to'ldi — kompyuterni qayta yuklang", "почти заполнена — перезагрузите компьютер", "almost full — restart the computer", "casi llena — reinicie el equipo"),
    ("shield_capacity_filling", "to'lib bormoqda", "заполняется", "filling up", "llenándose"),
    // ── shield/sd.rs: Shadow Defender backend ──
    ("shield_sd_cmd_missing", "Shadow Defender o'rnatilmagan (CmdTool.exe topilmadi)", "Shadow Defender не установлен (CmdTool.exe не найден)", "Shadow Defender is not installed (CmdTool.exe not found)", "Shadow Defender no está instalado (no se encontró CmdTool.exe)"),
    ("shield_sd_cmd_failed", "Shadow Defender buyrug'i bajarilmadi ({}, kod {}) — parol to'g'rimi? {}", "Команда Shadow Defender не выполнена ({}, код {}) — пароль верный? {}", "Shadow Defender command failed ({}, code {}) — is the password correct? {}", "El comando de Shadow Defender falló ({}, código {}) — ¿la contraseña es correcta? {}"),
    ("shield_sd_missing_note", "Shadow Defender o'rnatilmagan — uni shu kompyuterga o'rnating (shadowdefender.com)", "Shadow Defender не установлен — установите его на этот компьютер (shadowdefender.com)", "Shadow Defender is not installed — install it on this computer (shadowdefender.com)", "Shadow Defender no está instalado — instálelo en este equipo (shadowdefender.com)"),
    ("shield_sd_no_answer_note", "Shadow Defender javob bermadi (holat taxminiy)", "Shadow Defender не ответил (состояние приблизительное)", "Shadow Defender did not respond (state is approximate)", "Shadow Defender no respondió (estado aproximado)"),
    ("shield_sd_answer_note", "Shadow Defender: {}", "Shadow Defender: {}", "Shadow Defender: {}", "Shadow Defender: {}"),
    ("shield_sd_enabled_now", "Shadow Defender yoqildi — himoya darhol ishlaydi", "Shadow Defender включён — защита действует сразу", "Shadow Defender is on — protection works immediately", "Shadow Defender activado — la protección funciona de inmediato"),
    ("shield_sd_enabled_reboot", "Shadow Defender yoqildi — qayta yuklash kerak", "Shadow Defender включён — требуется перезагрузка", "Shadow Defender is on — restart needed", "Shadow Defender activado — requiere reinicio"),
    ("shield_sd_disabled", "Shadow Defender o'chirildi — qayta yuklash kerak", "Shadow Defender отключён — требуется перезагрузка", "Shadow Defender is off — restart needed", "Shadow Defender desactivado — requiere reinicio"),
    ("shield_kept_count", "{} ta fayl/papka doim saqlanadi", "Всегда сохраняется файлов/папок: {}", "{} files/folders are always kept", "{} archivos/carpetas se conservan siempre"),
    // ── shield/uwf.rs: Unified Write Filter backend ──
    ("shield_uwf_not_installed", "UWF o'rnatilmagan", "UWF не установлен", "UWF is not installed", "UWF no está instalado"),
    ("shield_uwf_note_pending", "UWF o'rnatildi — qayta yuklash kerak", "UWF установлен — требуется перезагрузка", "UWF installed — restart needed", "UWF instalado — requiere reinicio"),
    ("shield_uwf_note_missing", "UWF yo'q: Windows 10/11 Education yoki Enterprise kerak (Muzlatish yoqilsa, VIMORA o'zi o'rnatadi)", "UWF нет: нужны Windows 10/11 Education или Enterprise (если включить заморозку, VIMORA установит UWF сама)", "UWF missing: Windows 10/11 Education or Enterprise is required (when Freeze is turned on, VIMORA installs it itself)", "UWF no disponible: se necesita Windows 10/11 Education o Enterprise (al activar la congelación, VIMORA lo instala solo)"),
    ("shield_uwf_installed_restart", "UWF komponenti o'rnatildi — kompyuter qayta yuklanadi, keyin muzlatish o'zi sozlanadi", "Компонент UWF установлен — компьютер перезагрузится, затем заморозка настроится сама", "The UWF component was installed — the computer will restart, then Freeze configures itself", "Componente UWF instalado — el equipo se reiniciará y después la congelación se configura sola"),
    ("shield_uwf_missing_windows", "bu Windows nashrida UWF yo'q (Education yoki Enterprise kerak): {}", "в этой версии Windows нет UWF (нужны Education или Enterprise): {}", "this Windows edition has no UWF (Education or Enterprise is required): {}", "esta edición de Windows no tiene UWF (se necesita Education o Enterprise): {}"),
    ("shield_uwf_enabled", "Muzlatish (UWF) yoqildi — qayta yuklash kerak: {}", "Заморозка (UWF) включена — требуется перезагрузка: {}", "Freeze (UWF) is on — restart needed: {}", "Congelación (UWF) activada — requiere reinicio: {}"),
    ("shield_uwf_disabled", "Muzlatish (UWF) o'chirildi — qayta yuklash kerak", "Заморозка (UWF) отключена — требуется перезагрузка", "Freeze (UWF) is off — restart needed", "Congelación (UWF) desactivada — requiere reinicio"),
    ("shield_uwf_commit_path_failed", "{} dagi fayllarni saqlab bo'lmadi: {}", "не удалось сохранить файлы в {}: {}", "could not save the files in {}: {}", "no se pudieron guardar los archivos en {}: {}"),
    ("shield_uwf_persistent_add_failed", "{} ta yo'lni saqlanadiganlar ro'yxatiga qo'shib bo'lmadi ({})", "не удалось добавить путей в список всегда сохраняемых: {} ({})", "could not add {} path(s) to the always-kept list ({})", "no se pudieron añadir {} ruta(s) a la lista de conservación permanente ({})"),
    ("shield_uwf_error", "UWF: {}", "UWF: {}", "UWF: {}", "UWF: {}"),
    ("shield_uwf_unknown_error", "xato", "ошибка", "error", "error"),
    // ── shield/overlayroot.rs: Ubuntu overlayroot backend ──
    ("shield_overlay_not_installed_note", "overlayroot paketi birinchi yoqishda o'rnatiladi", "пакет overlayroot устанавливается при первом включении", "the overlayroot package is installed on first enable", "el paquete overlayroot se instala al activarlo por primera vez"),
    ("shield_overlay_missing", "overlayroot o'rnatilmagan", "overlayroot не установлен", "overlayroot is not installed", "overlayroot no está instalado"),
    ("shield_shadow_enabled", "Shadow rejim yoqildi — qayta yuklash kerak", "Режим Shadow включён — требуется перезагрузка", "Shadow mode is on — restart needed", "Modo Shadow activado — requiere reinicio"),
    ("shield_shadow_disabled", "Shadow rejim o'chirildi — qayta yuklash kerak", "Режим Shadow отключён — требуется перезагрузка", "Shadow mode is off — restart needed", "Modo Shadow desactivado — requiere reinicio"),
    ("shield_folder_absolute_required", "papka yo'li to'liq bo'lishi kerak: {}", "путь к папке должен быть полным: {}", "the folder path must be absolute: {}", "la ruta de la carpeta debe ser absoluta: {}"),
    ("shield_folders_kept_count", "{} ta papka doim saqlanadi", "Всегда сохраняется папок: {}", "{} folders are always kept", "{} carpetas se conservan siempre"),
];
