/// Local strings for windows created by the student program.
///
/// Text received from the teacher is already localized and must not pass
/// through this table. Unknown languages keep the Uzbek fallback used by
/// `layout::language()`.
pub(crate) fn at(lang: &str, key: &'static str) -> &'static str {
    use Key::*;

    let key = match key {
        "chat.title" => ChatTitle,
        "teacher" => Teacher,
        "reply_placeholder" => ReplyPlaceholder,
        "send" => Send,
        "message_sent" => MessageSent,
        "got_it" => GotIt,
        "from_teacher" => FromTeacher,
        "message.title" => MessageTitle,
        "assignment_folder" => AssignmentFolder,
        "search_blocked" => SearchBlocked,
        "search_blocked_body" => SearchBlockedBody,
        "watching" => Watching,
        "question.title" => QuestionTitle,
        "question" => Question,
        "test.title" => TestTitle,
        "previous" => Previous,
        "next" => Next,
        "submit" => Submit,
        "teacher_loading" => TeacherLoading,
        "unlocked" => Unlocked,
        "too_many_attempts" => TooManyAttempts,
        "wrong_code" => WrongCode,
        "enter_code" => EnterCode,
        "screen_locked" => ScreenLocked,
        "listen_to_teacher" => ListenToTeacher,
        _ => return key,
    };

    match lang {
        "ru" => match key {
            ChatTitle => "VIMORA — сообщения",
            Teacher => "Учитель",
            ReplyPlaceholder => "Напишите ответ…",
            Send => "Отправить",
            MessageSent => "Сообщение отправлено",
            GotIt => "Понятно",
            FromTeacher => "От учителя",
            MessageTitle => "VIMORA — сообщение",
            AssignmentFolder => "Задания",
            SearchBlocked => "Поиск запрещён",
            SearchBlockedBody => {
                "Нельзя искать слово {} — страница закрывается, а учитель получает уведомление."
            }
            Watching => "Учитель наблюдает за вашим экраном",
            QuestionTitle => "VIMORA — вопрос",
            Question => "ВОПРОС",
            TestTitle => "VIMORA — тест",
            Previous => "Назад",
            Next => "Далее",
            Submit => "Отправить",
            TeacherLoading => "Экран учителя загружается…",
            Unlocked => "Разблокировано",
            TooManyAttempts => "Слишком много попыток. Повторите через {} секунд",
            WrongCode => "Неверный код",
            EnterCode => "Введите код разблокировки",
            ScreenLocked => "Внимание! Экран заблокирован",
            ListenToTeacher => "Пожалуйста, слушайте учителя.",
        },
        "en" => match key {
            ChatTitle => "VIMORA — messages",
            Teacher => "Teacher",
            ReplyPlaceholder => "Type your reply…",
            Send => "Send",
            MessageSent => "Message sent",
            GotIt => "Got it",
            FromTeacher => "From your teacher",
            MessageTitle => "VIMORA — message",
            AssignmentFolder => "Assignments",
            SearchBlocked => "Search blocked",
            SearchBlockedBody => {
                "You cannot search for {} — the page will close and your teacher will be notified."
            }
            Watching => "Your teacher is watching your screen",
            QuestionTitle => "VIMORA — question",
            Question => "QUESTION",
            TestTitle => "VIMORA - test",
            Previous => "Previous",
            Next => "Next",
            Submit => "Submit",
            TeacherLoading => "Teacher's screen is loading…",
            Unlocked => "Unlocked",
            TooManyAttempts => "Too many attempts. Try again in {} seconds",
            WrongCode => "Incorrect code",
            EnterCode => "Enter the unlock code",
            ScreenLocked => "Attention! Screen locked",
            ListenToTeacher => "Please listen to your teacher.",
        },
        "es" => match key {
            ChatTitle => "VIMORA — mensajes",
            Teacher => "Profesor",
            ReplyPlaceholder => "Escriba su respuesta…",
            Send => "Enviar",
            MessageSent => "Mensaje enviado",
            GotIt => "Entendido",
            FromTeacher => "Del profesor",
            MessageTitle => "VIMORA — mensaje",
            AssignmentFolder => "Tareas",
            SearchBlocked => "Búsqueda bloqueada",
            SearchBlockedBody => {
                "No se puede buscar {}: la página se cerrará y se avisará al profesor."
            }
            Watching => "El profesor está observando su pantalla",
            QuestionTitle => "VIMORA — pregunta",
            Question => "PREGUNTA",
            TestTitle => "VIMORA — prueba",
            Previous => "Anterior",
            Next => "Siguiente",
            Submit => "Enviar",
            TeacherLoading => "La pantalla del profesor se está cargando…",
            Unlocked => "Desbloqueado",
            TooManyAttempts => "Demasiados intentos. Vuelva a intentarlo en {} segundos",
            WrongCode => "Código incorrecto",
            EnterCode => "Introduzca el código de desbloqueo",
            ScreenLocked => "¡Atención! Pantalla bloqueada",
            ListenToTeacher => "Por favor, preste atención al profesor.",
        },
        _ => match key {
            ChatTitle => "VIMORA — xabarlar",
            Teacher => "O'qituvchi",
            ReplyPlaceholder => "Javob yozing…",
            Send => "Yuborish",
            MessageSent => "Xabar yuborildi",
            GotIt => "Tushundim",
            FromTeacher => "O'qituvchidan",
            MessageTitle => "VIMORA — xabar",
            AssignmentFolder => "Topshiriq",
            SearchBlocked => "Qidiruv taqiqlangan",
            SearchBlockedBody => {
                "{} so‘zi bilan qidirish mumkin emas — sahifa yopiladi va o‘qituvchiga xabar beriladi."
            }
            Watching => "O'qituvchi ekraningizni kuzatmoqda",
            QuestionTitle => "VIMORA — savol",
            Question => "SAVOL",
            TestTitle => "VIMORA — test",
            Previous => "Oldingi",
            Next => "Keyingi",
            Submit => "Topshirish",
            TeacherLoading => "O'qituvchi ekrani yuklanmoqda…",
            Unlocked => "Ochildi",
            TooManyAttempts => "Juda ko'p urinish. {} soniyadan keyin qayta urining",
            WrongCode => "Kod noto'g'ri",
            EnterCode => "Ochish kodini kiriting",
            ScreenLocked => "Diqqat! Ekran qulflangan",
            ListenToTeacher => "Iltimos, o'qituvchini tinglang.",
        },
    }
}

#[derive(Clone, Copy)]
enum Key {
    ChatTitle,
    Teacher,
    ReplyPlaceholder,
    Send,
    MessageSent,
    GotIt,
    FromTeacher,
    MessageTitle,
    AssignmentFolder,
    SearchBlocked,
    SearchBlockedBody,
    Watching,
    QuestionTitle,
    Question,
    TestTitle,
    Previous,
    Next,
    Submit,
    TeacherLoading,
    Unlocked,
    TooManyAttempts,
    WrongCode,
    EnterCode,
    ScreenLocked,
    ListenToTeacher,
}

#[cfg(test)]
mod tests {
    use super::at;

    const KEYS: &[&str] = &[
        "chat.title",
        "teacher",
        "reply_placeholder",
        "send",
        "message_sent",
        "got_it",
        "from_teacher",
        "message.title",
        "assignment_folder",
        "search_blocked",
        "search_blocked_body",
        "watching",
        "question.title",
        "question",
        "test.title",
        "previous",
        "next",
        "submit",
        "teacher_loading",
        "unlocked",
        "too_many_attempts",
        "wrong_code",
        "enter_code",
        "screen_locked",
        "listen_to_teacher",
    ];

    #[test]
    fn every_local_string_has_four_translations() {
        for &key in KEYS {
            let uz = at("uz", key);
            assert_ne!(uz, key, "missing Uzbek translation for {key}");
            for lang in ["ru", "en", "es"] {
                let translated = at(lang, key);
                assert_ne!(translated, key, "missing {lang} translation for {key}");
                assert_ne!(translated, uz, "{lang} still uses Uzbek for {key}");
            }
        }
    }

    #[test]
    fn spanish_ui_uses_student_and_teacher_terms() {
        assert_eq!(at("es", "chat.title"), "VIMORA — mensajes");
        assert_eq!(at("es", "teacher"), "Profesor");
        assert_eq!(at("es", "reply_placeholder"), "Escriba su respuesta…");
        assert_eq!(at("es", "send"), "Enviar");
        assert_eq!(at("es", "message_sent"), "Mensaje enviado");
        assert_eq!(at("es", "got_it"), "Entendido");
        assert_eq!(at("es", "from_teacher"), "Del profesor");
        assert_eq!(at("es", "message.title"), "VIMORA — mensaje");
        assert_eq!(at("es", "assignment_folder"), "Tareas");
        assert_eq!(at("es", "search_blocked"), "Búsqueda bloqueada");
        assert_eq!(
            at("es", "watching"),
            "El profesor está observando su pantalla"
        );
        assert_eq!(at("es", "test.title"), "VIMORA — prueba");
        assert_eq!(at("es", "previous"), "Anterior");
        assert_eq!(at("es", "next"), "Siguiente");
        assert_eq!(at("es", "submit"), "Enviar");
        assert_eq!(at("es", "wrong_code"), "Código incorrecto");
        assert_eq!(at("es", "screen_locked"), "¡Atención! Pantalla bloqueada");
    }

    #[test]
    fn placeholders_survive_every_translation() {
        for lang in ["uz", "ru", "en", "es"] {
            for key in ["search_blocked_body", "too_many_attempts"] {
                assert_eq!(
                    at(lang, key).matches("{}").count(),
                    1,
                    "{lang}/{key} must keep exactly one placeholder"
                );
            }
        }
        assert_eq!(
            at("es", "search_blocked_body").replacen("{}", "«contraseña»", 1),
            "No se puede buscar «contraseña»: la página se cerrará y se avisará al profesor."
        );
        assert_eq!(
            at("es", "too_many_attempts").replacen("{}", "30", 1),
            "Demasiados intentos. Vuelva a intentarlo en 30 segundos"
        );
    }

    #[test]
    fn unknown_language_uses_uzbek_and_unknown_key_is_unchanged() {
        assert_eq!(at("fr", "teacher"), at("uz", "teacher"));
        assert_eq!(at("es", "unlisted.key"), "unlisted.key");
    }
}
