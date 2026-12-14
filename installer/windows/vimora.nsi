; Vimora installer for Windows (NSIS 3) — builds on Linux too (`makensis`), no Windows needed.
;
; Two programs, one installer: the teacher program and the student program. Everything goes into
; one folder, C:\Program Files (x86)\Vimora (fixed, no folder page).
;
; Interactive: the installer starts Vimora's own small setup window (`vimora-student.exe
; setup-wizard`): language (with flags) -> teacher or student -> it runs this installer again
; silently and shows the progress. If that window can't open, the plain pages below are used.
;
; Silent (Vimora's updates and the setup window use these):
;   student:  setup.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /TYPE=student /COMPONENTS=agent
;   teacher:  setup.exe /SILENT /SUPPRESSMSGBOXES /NORESTART /TYPE=teacher /COMPONENTS=teacher
;   also:     /LANG=uz|ru|en|es  (program language)   /LAUNCH  (start the program afterwards)
; Old spellings stay accepted: /COMPONENTS=console (teacher), /COMPONENTS=agent (student).
;
; Up to 0.3.27 Vimora lived in C:\Program Files\Vimora (vimora-client.exe / vimora-server.exe).
; Such a computer is moved here — except a frozen student computer (UWF / Shadow Defender): it
; is updated in place, because a move would be thrown away at its next restart. The student
; service moves it once the freeze is off.
;
; A student computer's Vimora can only be removed by the teacher (uninstall.exe /BYTEACHER).
;
; Build:  makensis -DVERSION=0.3.28 -DBINDIR=target/x86_64-pc-windows-gnu/release installer/windows/vimora.nsi

!ifndef VERSION
  !define VERSION "0.0.0"
!endif
!ifndef BINDIR
  !define BINDIR "..\..\target\release"
!endif
!ifndef OUTFILE
  !define OUTFILE "..\..\dist\vimora-${VERSION}-windows-x64-setup.exe"
!endif

Unicode true
Name "Vimora"
OutFile "${OUTFILE}"
InstallDir "$PROGRAMFILES32\Vimora"
RequestExecutionLevel admin
SetCompressor /SOLID lzma
BrandingText "Vimora ${VERSION}"
ShowInstDetails nevershow
ShowUninstDetails nevershow

VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "Vimora"
VIAddVersionKey "FileDescription" "Vimora setup"
VIAddVersionKey "CompanyName" "VEYMAY"
VIAddVersionKey "LegalCopyright" "(c) 2026 VEYMAY"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"

!include "MUI2.nsh"
!include "nsDialogs.nsh"
!include "LogicLib.nsh"
!include "FileFunc.nsh"
!include "x64.nsh"

!define MUI_ICON "vimora.ico"
!define MUI_UNICON "vimora.ico"
!define MUI_ABORTWARNING

!define RUNKEY "Software\Microsoft\Windows\CurrentVersion\Run"
!define UNKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Vimora"
!define LEGACY "$PROGRAMFILES64\Vimora"

; One trace handle for the whole process. Each write is flushed so a failed install still
; leaves its last real operation on disk. The wizard opens this same file.
Var TraceFile
!macro Trace message
  FileWrite $TraceFile "${message}$\r$\n"
  System::Call 'kernel32::FlushFileBuffers(i $TraceFile)'
!macroend
!macro Step name
  ReadEnvStr $R8 ProgramData
  CreateDirectory "$R8\Vimora\updates"
  FileOpen $R9 "$R8\Vimora\updates\install-step.txt" w
  FileWrite $R9 "${name}"
  FileClose $R9
  !insertmacro Trace "step=${name}"
!macroend
; A failed install must leave the previous version able to run and update. KillPrevious leaves
; every Vimora task disabled (persistently), so before aborting the install re-enables them and
; runs the installed program's setup, which (re)creates every task enabled, then starts it.
!macro RestoreService
  nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service Watchdog" /enable'
  Pop $1
  nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service" /enable'
  Pop $1
  ${If} ${FileExists} "$INSTDIR\$ExeName"
    nsExec::Exec /TIMEOUT=180000 '"$INSTDIR\$ExeName" setup'
    Pop $1
  ${EndIf}
  nsExec::Exec '"$SYSDIR\schtasks.exe" /run /tn "Vimora Service"'
  Pop $1
!macroend
; Lighter recovery when the old program must keep its own pending work (e.g. a frozen PC whose
; purge runs after the restart): re-enable and start the service without running setup again.
!macro EnableServiceTasks
  nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service Watchdog" /enable'
  Pop $1
  nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service" /enable'
  Pop $1
  nsExec::Exec '"$SYSDIR\schtasks.exe" /run /tn "Vimora Service"'
  Pop $1
!macroend
; If the old agent cannot be stopped in this session, leave its tasks disabled so the next
; reboot starts Windows without it. The user can then run the installer again without fighting
; a permanently restarted guard, and the previous files have not been replaced yet.
!macro DisableVimoraTasks
  nsExec::Exec 'powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $$_.TaskName -match $\"Vimora$\" } | Disable-ScheduledTask -ErrorAction SilentlyContinue"'
  Pop $0
!macroend
; Stop the old version before writing next to it. Its guard may restart it, and an older
; install can leave the destination unwritable even for an elevated administrator. The SYSTEM
; helper stops it and repairs the destination ACL, so staging and replacement can proceed.
!macro StopOldBeforeFiles
  StrCpy $KillFull "0"
  Call KillPrevious
  ClearErrors
  FileOpen $0 "$WINDIR\Temp\vimora-kill-done-$9.txt" r
  ${If} ${Errors}
    !insertmacro DisableVimoraTasks
    !insertmacro Step "error"
    StrCpy $InstallFail "24"
    SetErrorLevel 24
    Abort "$(StopFailed)"
  ${EndIf}
  FileRead $0 $2
  FileClose $0
  Delete "$WINDIR\Temp\vimora-kill-done-$9.txt"
  StrCpy $2 $2 2
  ${If} $2 != "ok"
    !insertmacro DisableVimoraTasks
    !insertmacro Step "error"
    StrCpy $InstallFail "24"
    SetErrorLevel 24
    Abort "$(StopFailed)"
  ${EndIf}
!macroend

Var Role        ; "student" | "teacher"
Var Silent
Var Lang        ; "uz" | "ru" | "en" | "es" | ""
Var Launch
Var ExeName     ; the student program's file name (old name when updated in place)
Var InPlace
Var SwapOk      ; "1" only after the SYSTEM task verifies the replacement
Var KillFull    ; "1" when KillPrevious must also remove the old tasks and services for good
Var CleanInstall ; explicit destructive reinstall; never the update default
Var ByTeacher
Var RadioStudent
Var RadioTeacher
Var InstallMutex
Var InstallFail  ; "0" or the error code: Abort only leaves the current Function, so every
                 ; caller must check this flag or the install would continue after a failure.

; --- pages (only when Vimora's own setup window could not open) -------------------------------
Page custom RolePage RolePageLeave
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "Uzbek"
!insertmacro MUI_LANGUAGE "Russian"
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "Spanish"

LangString RoleTitle ${LANG_UZBEK} "Vimora"
LangString RoleTitle ${LANG_RUSSIAN} "Vimora"
LangString RoleTitle ${LANG_ENGLISH} "Vimora"
LangString RoleTitle ${LANG_SPANISH} "Vimora"
LangString RoleSub ${LANG_UZBEK} "Qaysi dastur o'rnatilsin?"
LangString RoleSub ${LANG_RUSSIAN} "Какую программу установить?"
LangString RoleSub ${LANG_ENGLISH} "Which program?"
LangString RoleSub ${LANG_SPANISH} "¿Qué programa desea instalar?"
LangString TypeStudent ${LANG_UZBEK} "O'quvchi — sinfdagi kompyuter"
LangString TypeStudent ${LANG_RUSSIAN} "Ученик — компьютер в классе"
LangString TypeStudent ${LANG_ENGLISH} "Student — a classroom computer"
LangString TypeStudent ${LANG_SPANISH} "Alumno — equipo del aula"
LangString TypeTeacher ${LANG_UZBEK} "O'qituvchi — sinfni boshqarish"
LangString TypeTeacher ${LANG_RUSSIAN} "Учитель — управление классом"
LangString TypeTeacher ${LANG_ENGLISH} "Teacher — runs the classroom"
LangString TypeTeacher ${LANG_SPANISH} "Profesor — gestiona el aula"
LangString UnTeacherOnly ${LANG_UZBEK} "Vimora'ni faqat o'qituvchi o'chira oladi."
LangString UnTeacherOnly ${LANG_RUSSIAN} "Удалить Vimora может только учитель."
LangString UnTeacherOnly ${LANG_ENGLISH} "Only the teacher can remove Vimora."
LangString UnTeacherOnly ${LANG_SPANISH} "Solo el profesor puede eliminar Vimora."
LangString UnFrozen ${LANG_UZBEK} "Bu kompyuter muzlatilgan. Muzlatish o'chirildi: kompyuter qayta yoqilgach Vimora o'zi o'chiriladi."
LangString UnFrozen ${LANG_RUSSIAN} "Компьютер заморожен. Заморозка отключена: после перезагрузки Vimora удалится сама."
LangString UnFrozen ${LANG_ENGLISH} "This computer is frozen. The freeze is off now: Vimora removes itself after the restart."
LangString UnFrozen ${LANG_SPANISH} "Este equipo está congelado. La congelación ya está desactivada: Vimora se eliminará solo después de reiniciar."

LangString UpdateDetected ${LANG_UZBEK} "Vimora allaqachon o'rnatilgan. Yangilash amalga oshiriladi."
LangString UpdateDetected ${LANG_RUSSIAN} "Vimora уже установлен. Будет выполнено обновление."
LangString UpdateDetected ${LANG_ENGLISH} "Vimora is already installed. An update will be performed."
LangString UpdateDetected ${LANG_SPANISH} "Vimora ya está instalado. Se realizará una actualización."
LangString SwapFailed ${LANG_UZBEK} "Dasturni almashtirib bo'lmadi: Vimora hali ochiq bo'lishi mumkin. Vimorani yoping va o'rnatuvchini qayta ishga tushiring (yoki toza o'rnatishni tanlang)."
LangString SwapFailed ${LANG_RUSSIAN} "Не удалось заменить программу: возможно, Vimora ещё запущена. Закройте Vimora и запустите установщик снова (или выберите чистую установку)."
LangString SwapFailed ${LANG_ENGLISH} "Could not replace the program: Vimora may still be running. Close Vimora and run the installer again (or pick the clean install)."
LangString SwapFailed ${LANG_SPANISH} "No se pudo reemplazar el programa: puede que Vimora siga abierto o la carpeta está bloqueada. Cierra Vimora, reinicia el equipo y vuelve a ejecutar el instalador (o elige la reinstalación limpia)."
LangString PermissionDenied ${LANG_UZBEK} "Faylga yozish mufaqsatsiz. Faylni admin sifatida ishga tushiring yoki to'zalashni tanlang."
LangString PermissionDenied ${LANG_RUSSIAN} "Не удалось записать в целевую папку. Запустите установщик от имени администратора или используйте чистую установку."
LangString PermissionDenied ${LANG_ENGLISH} "Could not write to the destination folder. Run the installer as administrator or use the clean install."
LangString PermissionDenied ${LANG_SPANISH} "No se pudo escribir en la carpeta de destino. Ejecuta el instalador como administrador o usa la reinstalación limpia."
LangString CleanAsk ${LANG_UZBEK} "Avvalgi Vimora butunlay o'chirilib, qaytadan o'rnatilsinmi? Juftlik va foydalanuvchi ma'lumotlari o'chadi."
LangString CleanAsk ${LANG_RUSSIAN} "Полностью удалить прежнюю Vimora и установить заново? Сопряжение и данные пользователей будут удалены."
LangString CleanAsk ${LANG_ENGLISH} "Completely remove the previous Vimora and reinstall? Pairing and per-user data will be deleted."
LangString CleanAsk ${LANG_SPANISH} "¿Eliminar por completo la versión anterior e instalar de nuevo? Se borrarán la vinculación y los datos de usuario. Úsalo si la instalación normal falla."
LangString InstallRunning ${LANG_UZBEK} "Boshqa Vimora o'rnatuvchisi ishlayapti. Uni tugatishini kuting."
LangString InstallRunning ${LANG_RUSSIAN} "Другой установщик Vimora уже работает. Дождитесь его завершения."
LangString InstallRunning ${LANG_ENGLISH} "Another Vimora installer is already running. Wait for it to finish."
LangString InstallRunning ${LANG_SPANISH} "Ya hay otro instalador de Vimora en ejecución. Espere a que termine."
LangString StopFailed ${LANG_UZBEK} "Eski Vimora nusxasini to'xtatib bo'lmadi. O'rnatish bekor qilindi; yangi fayl almashtirilmadi."
LangString StopFailed ${LANG_RUSSIAN} "Не удалось остановить прежнюю Vimora. Установка отменена; новый файл не заменялся."
LangString StopFailed ${LANG_ENGLISH} "The previous Vimora could not be stopped. Installation was cancelled before replacing it."
LangString StopFailed ${LANG_SPANISH} "No se pudo detener la versión anterior. La instalación se canceló antes de reemplazarla."
LangString SetupFailed ${LANG_UZBEK} "Dastur fayli yozildi, ammo xizmatni ro'yxatdan o'tkazib bo'lmadi. Registerni oching va qayta urinib ko'ring."
LangString SetupFailed ${LANG_RUSSIAN} "Файл программы записан, но не удалось зарегистрировать службу. Откройте журнал и повторите попытку."
LangString SetupFailed ${LANG_ENGLISH} "The program file was written, but service registration failed. Open the log and retry."
LangString SetupFailed ${LANG_SPANISH} "El archivo del programa se escribió, pero no se pudo registrar el servicio. Abra el registro y reintente."

; --- start-up: command line, then Vimora's own setup window ------------------------------------
Function .onInit
  StrCpy $Role "student"
  StrCpy $Silent "0"
  StrCpy $Lang ""
  StrCpy $Launch "0"
  StrCpy $SwapOk "0"
  StrCpy $KillFull "0"
  StrCpy $CleanInstall "0"
  StrCpy $InPlace "0"
  StrCpy $InstallFail "0"
  System::Call 'kernel32::GetTickCount() i .r9'
  ReadEnvStr $R8 ProgramData
  ${If} $R8 == ""
    StrCpy $R8 $TEMP
  ${EndIf}
  CreateDirectory "$R8\Vimora\updates"
  FileOpen $TraceFile "$R8\Vimora\updates\install-trace.log" w
  System::Call 'kernel32::GetCurrentProcessId() i .r7'
  ${GetParameters} $R0
  !insertmacro Trace "onInit version=${VERSION} pid=$R7 cmd=$R0"
  ClearErrors
  ${GetOptions} $R0 "/TYPE=" $R1
  ${IfNot} ${Errors}
    ${If} $R1 == "teacher"
      StrCpy $Role "teacher"
    ${EndIf}
  ${EndIf}
  ClearErrors
  ${GetOptions} $R0 "/COMPONENTS=" $R1
  ${IfNot} ${Errors}
    ${If} $R1 == "teacher"
    ${OrIf} $R1 == "console"
      StrCpy $Role "teacher"
    ${ElseIf} $R1 == "student"
    ${OrIf} $R1 == "agent"
      StrCpy $Role "student"
    ${EndIf}
  ${EndIf}
  ClearErrors
  ${GetOptions} $R0 "/LANG=" $R1
  ${IfNot} ${Errors}
    StrCpy $Lang $R1
  ${EndIf}
  ClearErrors
  ${GetOptions} $R0 "/LAUNCH" $R1
  ${IfNot} ${Errors}
    StrCpy $Launch "1"
  ${EndIf}
  ClearErrors
  ${GetOptions} $R0 "/CLEAN" $R1
  ${IfNot} ${Errors}
    StrCpy $CleanInstall "1"
  ${EndIf}
  ClearErrors
  ${GetOptions} $R0 "/VERYSILENT" $R1
  ${IfNot} ${Errors}
    StrCpy $Silent "1"
  ${EndIf}
  ClearErrors
  ${GetOptions} $R0 "/SILENT" $R1
  ${IfNot} ${Errors}
    StrCpy $Silent "1"
  ${EndIf}
  ${If} ${Silent}
    StrCpy $Silent "1"
  ${EndIf}
  ${If} $Lang == "ru"
    StrCpy $LANGUAGE ${LANG_RUSSIAN}
  ${ElseIf} $Lang == "en"
    StrCpy $LANGUAGE ${LANG_ENGLISH}
  ${ElseIf} $Lang == "uz"
    StrCpy $LANGUAGE ${LANG_UZBEK}
  ${ElseIf} $Lang == "es"
    StrCpy $LANGUAGE ${LANG_SPANISH}
  ${EndIf}
  ${If} ${RunningX64}
    SetRegView 64
    ${DisableX64FSRedirection}
  ${EndIf}
  ; The student program also serves as the setup window and the freeze check.
  InitPluginsDir
  SetOutPath "$PLUGINSDIR"
  File "${BINDIR}\vimora-student.exe"
  ${If} $Silent == "1"
    SetSilent silent
  ${Else}
    ; 0 = installed, 1 = cancelled: return the same status. 2/3 mean no window, so only
    ; those (and other pre-launch codes) fall back to the plain NSIS page. Real installer
    ; failures (20+) must never reopen a second installer and hide the original error.
    !insertmacro Trace "setup-wizard start"
    ; The wizard starts this same installer again. Close our handle while that child owns the
    ; log: two independent write offsets would overwrite each other's lines and corrupt the
    ; very trace needed to diagnose a failed install. Reopen in append mode afterwards.
    FileClose $TraceFile
    ExecWait '"$PLUGINSDIR\vimora-student.exe" setup-wizard "$EXEPATH"' $0
    FileOpen $TraceFile "$R8\Vimora\updates\install-trace.log" a
    !insertmacro Trace "setup-wizard exit=$0"
    ${If} $0 == 0
    ${OrIf} $0 == 1
      SetErrorLevel $0
      FileClose $TraceFile
      Quit
    ${EndIf}
    IntCmp $0 20 wizard_fatal wizard_fallback wizard_fallback
    wizard_fatal:
      SetErrorLevel $0
      FileClose $TraceFile
      Quit
    wizard_fallback:
  ${EndIf}
FunctionEnd

Function RolePage
  ${If} $Silent == "1"
    Abort
  ${EndIf}
  !insertmacro MUI_HEADER_TEXT "$(RoleTitle)" "$(RoleSub)"
  nsDialogs::Create 1018
  Pop $0
  ${NSD_CreateRadioButton} 10u 18u 280u 14u "$(TypeStudent)"
  Pop $RadioStudent
  ${NSD_CreateRadioButton} 10u 40u 280u 14u "$(TypeTeacher)"
  Pop $RadioTeacher
  ${If} $Role == "teacher"
    ${NSD_Check} $RadioTeacher
  ${Else}
    ${NSD_Check} $RadioStudent
  ${EndIf}
  nsDialogs::Show
FunctionEnd

Function RolePageLeave
  ${NSD_GetState} $RadioTeacher $0
  ${If} $0 == ${BST_CHECKED}
    StrCpy $Role "teacher"
  ${Else}
    StrCpy $Role "student"
  ${EndIf}
  StrCpy $Launch "1"

  ; Reinstalación limpia: primero se quita la versión anterior (a petición del usuario).
  ${If} ${FileExists} "$INSTDIR\vimora-student.exe"
  ${OrIf} ${FileExists} "$INSTDIR\vimora-client.exe"
  ${OrIf} ${FileExists} "$INSTDIR\vimora-teacher.exe"
    StrCpy $CleanInstall "0"
    MessageBox MB_YESNO|MB_ICONQUESTION "$(CleanAsk)" /SD IDNO IDYES clean_yes
    Goto clean_no
    clean_yes:
      StrCpy $CleanInstall "1"
    clean_no:
  ${EndIf}

  ; Detectar si ya existe una instalación y mostrar mensaje de actualización
  ${If} $Role == "student"
    ${If} ${FileExists} "$INSTDIR\vimora-student.exe"
      MessageBox MB_ICONINFORMATION|MB_OK "$(UpdateDetected)"
    ${ElseIf} ${FileExists} "$INSTDIR\vimora-client.exe"
      MessageBox MB_ICONINFORMATION|MB_OK "$(UpdateDetected)"
    ${EndIf}
  ${Else}
    ${If} ${FileExists} "$INSTDIR\vimora-teacher.exe"
      MessageBox MB_ICONINFORMATION|MB_OK "$(UpdateDetected)"
    ${EndIf}
  ${EndIf}
FunctionEnd

; --- install -------------------------------------------------------------------------------------
Function AcquireInstallLock
  ; ?e pops GetLastError right after CreateMutexW: the plugin's own API calls between two
  ; System::Call lines would overwrite the thread's last error, and ERROR_ALREADY_EXISTS
  ; (183) would be missed — two installers running at once.
  System::Call 'kernel32::CreateMutexW(i 0, i 0, w "Global\VimoraInstaller") i .r7 ?e'
  Pop $0
  StrCpy $InstallMutex $7
  ${If} $InstallMutex == 0
  ${OrIf} $0 == 183
    !insertmacro Trace "another installer is active"
    MessageBox MB_OK|MB_ICONSTOP "$(InstallRunning)" /SD IDOK
    StrCpy $InstallFail "25"
    SetErrorLevel 25
    Abort
  ${EndIf}
FunctionEnd

Section "Vimora"
  Call AcquireInstallLock
  ${If} $InstallFail != "0"
    Goto install_finish
  ${EndIf}
  !insertmacro Trace "install role=$Role clean=$CleanInstall silent=$Silent"
  ${If} $Role == "teacher"
    Call InstallTeacher
  ${Else}
    Call InstallStudent
  ${EndIf}
  ${If} $InstallFail == "0"
    ; The language both programs start in (chosen in the setup window).
    ${If} $Lang != ""
      WriteRegStr HKLM "Software\Vimora" "Language" $Lang
    ${EndIf}
    !insertmacro Trace "install finished"
  ${Else}
    ; Abort inside a Function only returns to this Section: never log success after a failure.
    !insertmacro Trace "install aborted code=$InstallFail"
  ${EndIf}
  install_finish:
  FileClose $TraceFile
  System::Call 'kernel32::CloseHandle(i $InstallMutex)'
SectionEnd

; Running programs can't be overwritten but can be renamed: move them aside, the new files go in.
Function InstallStudent
  !insertmacro Step "start"
  StrCpy $ExeName "vimora-student.exe"
  StrCpy $InPlace "0"
  ; A frozen legacy student stays in its old folder; every ordinary update keeps its config.
  ${If} ${FileExists} "${LEGACY}\vimora-client.exe"
  ${AndIf} "${LEGACY}" != "$INSTDIR"
    nsExec::Exec '"$PLUGINSDIR\vimora-student.exe" is-frozen'
    Pop $0
    ${If} $0 != "1"
      StrCpy $INSTDIR "${LEGACY}"
      StrCpy $ExeName "vimora-client.exe"
      StrCpy $InPlace "1"
    ${EndIf}
  ${EndIf}
  ; Migrating from the old 0.3.1x client: its guard only lets SYSTEM end it, so a plain
  ; taskkill from an admin installer can fail and leave the old agent running. Stop it with
  ; the same SYSTEM helper a normal update uses, and abort instead of installing two agents.
  ${If} "${LEGACY}" != "$INSTDIR"
  ${AndIf} ${FileExists} "${LEGACY}\vimora-client.exe"
  ${AndIf} $InPlace != "1"
    !insertmacro Trace "stopping legacy client"
    StrCpy $KillFull "0"
    Call KillPrevious
    ClearErrors
    FileOpen $0 "$WINDIR\Temp\vimora-kill-done-$9.txt" r
    ${If} ${Errors}
      !insertmacro RestoreService
      !insertmacro Step "error"
      StrCpy $InstallFail "24"
      Abort
    ${EndIf}
    FileRead $0 $2
    FileClose $0
    Delete "$WINDIR\Temp\vimora-kill-done-$9.txt"
    StrCpy $2 $2 2
    ${If} $2 != "ok"
      !insertmacro RestoreService
      !insertmacro Step "error"
      StrCpy $InstallFail "24"
      MessageBox MB_OK|MB_ICONSTOP "$(StopFailed)"
      Abort
    ${EndIf}
  ${EndIf}
  ${If} $CleanInstall == "1"
    Call CleanPreviousInstall
    ; A failed clean (or a frozen PC) must stop the whole install, not just that function.
    ${If} $InstallFail != "0"
      Abort
    ${EndIf}
  ${EndIf}
  ${If} $CleanInstall != "1"
    !insertmacro StopOldBeforeFiles
  ${EndIf}
  SetOutPath "$INSTDIR"
  ; Try to ensure write access. If no old version triggered the SYSTEM repair above, this
  ; still helps with a folder left behind by a failed installation.
  ${If} ${FileExists} "$INSTDIR"
    nsExec::Exec '"$SYSDIR\takeown.exe" /f "$INSTDIR" /r /d y'
    Pop $0
    nsExec::Exec '"$SYSDIR\icacls.exe" "$INSTDIR" /grant "*S-1-5-32-544:(OI)(CI)F" /T /C'
    Pop $0
  ${EndIf}
  !insertmacro Step "files"
  Delete "$INSTDIR\vimora-student.new.exe"
  ClearErrors
  File "/oname=vimora-student.new.exe" "${BINDIR}\vimora-student.exe"
  ${If} ${Errors}
  ${OrIfNot} ${FileExists} "$INSTDIR\vimora-student.new.exe"
    !insertmacro Trace "staging failed"
    !insertmacro RestoreService
    !insertmacro Step "error"
    StrCpy $InstallFail "22"
    MessageBox MB_OK|MB_ICONSTOP "$(PermissionDenied)"
    SetErrorLevel 22
    Abort "$(SwapFailed)"
  ${EndIf}
  !insertmacro Trace "staged student executable"
  ${If} ${FileExists} "$INSTDIR\$ExeName"
    Call SwapFromSystem
  ${Else}
    ClearErrors
    Rename "$INSTDIR\vimora-student.new.exe" "$INSTDIR\$ExeName"
    ${IfNot} ${Errors}
    ${AndIf} ${FileExists} "$INSTDIR\$ExeName"
      StrCpy $SwapOk "1"
    ${EndIf}
  ${EndIf}
  ${If} $SwapOk != "1"
    !insertmacro Trace "replacement failed; previous executable restored when possible"
    !insertmacro RestoreService
    !insertmacro Step "error"
    StrCpy $InstallFail "22"
    SetErrorLevel 22
    Abort "$(SwapFailed)"
  ${EndIf}
  ClearErrors
  File "/oname=vimora.ico" "vimora.ico"
  ${If} ${Errors}
    ; Cosmetic: the program works without the icon. Never abort an update over it.
    !insertmacro Trace "icon write failed (non-fatal)"
  ${EndIf}
  ClearErrors
  WriteUninstaller "$INSTDIR\uninstall.exe"
  ${If} ${Errors}
    !insertmacro Trace "uninstaller write failed"
    !insertmacro RestoreService
    !insertmacro Step "error"
    StrCpy $InstallFail "22"
    SetErrorLevel 22
    Abort "$(SwapFailed)"
  ${EndIf}
  ; setup is the transaction that recreates and starts service, watchdog, sign-in start,
  ; firewall and updater tasks. A missing/zero-looking marker is never treated as success.
  !insertmacro Step "setup"
  ; Capture setup's own error text: with rollback, this is the only thing that tells us
  ; which registration step failed on the affected PC.
  StrCpy $3 "$WINDIR\Temp\vimora-setup-$9.cmd"
  StrCpy $4 "$WINDIR\Temp\vimora-setup-$9.log"
  FileOpen $5 "$3" w
  FileWrite $5 '@echo off$\r$\n'
  FileWrite $5 '"$INSTDIR\$ExeName" setup > "$4" 2>&1$\r$\n'
  FileClose $5
  nsExec::Exec /TIMEOUT=180000 'cmd.exe /C "$3"'
  Pop $0
  ClearErrors
  FileOpen $5 "$4" r
  ${IfNot} ${Errors}
    StrCpy $6 ""
    FileRead $5 $6
    ${If} $6 != ""
      !insertmacro Trace "setup output: $6"
    ${EndIf}
    FileClose $5
  ${EndIf}
  Delete "$3"
  Delete "$4"
  !insertmacro Trace "setup exit=$0"
  ${If} $0 != "0"
    ${If} ${FileExists} "$INSTDIR\vimora-student.old-$9.exe"
      Delete "$INSTDIR\vimora-student.failed-$9.exe"
      ClearErrors
      Rename "$INSTDIR\$ExeName" "$INSTDIR\vimora-student.failed-$9.exe"
      ${If} ${Errors}
        ; Keep both files for recovery; never claim a rollback that did not happen.
        !insertmacro Trace "setup failed; could not move the failed new executable aside"
      ${Else}
        ClearErrors
        Rename "$INSTDIR\vimora-student.old-$9.exe" "$INSTDIR\$ExeName"
        ${If} ${Errors}
          Sleep 800
          ClearErrors
          Rename "$INSTDIR\vimora-student.old-$9.exe" "$INSTDIR\$ExeName"
        ${EndIf}
        ${IfNot} ${Errors}
          Delete "$INSTDIR\vimora-student.failed-$9.exe"
          !insertmacro Trace "setup failed; previous executable restored"
          nsExec::Exec /TIMEOUT=180000 '"$INSTDIR\$ExeName" setup'
          Pop $1
        ${Else}
          ; A last-resort boot restore is safer than leaving no executable at the registered
          ; path. The .old file is kept and the failure is still returned to the wizard.
          Rename /REBOOTOK "$INSTDIR\vimora-student.old-$9.exe" "$INSTDIR\$ExeName"
          !insertmacro Trace "rollback deferred to restart; previous executable preserved"
        ${EndIf}
      ${EndIf}
    ${EndIf}
    nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service Watchdog" /enable'
    Pop $1
    nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service" /enable'
    Pop $1
    nsExec::Exec '"$SYSDIR\schtasks.exe" /run /tn "Vimora Service"'
    Pop $1
    !insertmacro Step "error"
    StrCpy $InstallFail "23"
    SetErrorLevel 23
    Abort "$(SetupFailed)"
  ${EndIf}
  Call DeleteOldFiles
  nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service Watchdog" /enable'
  Pop $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service" /enable'
  Pop $0
  ${If} $InPlace != "1"
    Call RemoveLegacyStudent
  ${EndIf}
  !insertmacro Step "done"
  Exec '"$WINDIR\explorer.exe" "$INSTDIR\$ExeName"'
FunctionEnd

; Ends every running Vimora copy from the install folders (not the setup window, which also runs
; as vimora-student.exe from the temporary folder) after switching the old watchdog off. The
; agent's guard only lets SYSTEM end it, so this runs from a one-shot SYSTEM task.
; $KillFull == "1" also unregisters the old scheduled tasks and deletes its services: the
; program is about to be removed for good.
!macro KillPreviousFunction UN
Function ${UN}KillPrevious
  Delete "$WINDIR\Temp\vimora-kill-$9.cmd"
  Delete "$WINDIR\Temp\vimora-kill-done-$9.txt"
  ClearErrors
  FileOpen $0 "$WINDIR\Temp\vimora-kill-$9.cmd" w
  ${If} ${Errors}
    Return
  ${EndIf}
  FileWrite $0 "@echo off$\r$\n"
  FileWrite $0 "set $\"LOG=%WINDIR%\Temp\vimora-kill.log$\"$\r$\n"
  FileWrite $0 "set $\"D=$INSTDIR$\"$\r$\n"
  FileWrite $0 "echo --- %DATE% %TIME% install=$9 full=$KillFull dir=$\"%D%$\" >> $\"%LOG%$\"$\r$\n"
  FileWrite $0 "powershell -NoProfile -ExecutionPolicy Bypass -Command $\"Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $$_.TaskName -match 'Vimora' -and $$_.TaskName -notmatch 'Vimora (Kill|Swap)' } | Disable-ScheduledTask -ErrorAction SilentlyContinue$\" >> $\"%LOG%$\" 2>&1$\r$\n"
  ${If} $KillFull == "1"
    FileWrite $0 "powershell -NoProfile -ExecutionPolicy Bypass -Command $\"Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $$_.TaskName -match 'Vimora' -and $$_.TaskName -notmatch 'Vimora (Kill|Swap)' } | ForEach-Object { Unregister-ScheduledTask -TaskName $$_.TaskName -TaskPath $$_.TaskPath -Confirm:$$false -ErrorAction SilentlyContinue }$\" >> $\"%LOG%$\" 2>&1$\r$\n"
  ${EndIf}
  FileWrite $0 "powershell -NoProfile -ExecutionPolicy Bypass -Command $\"Get-Service -ErrorAction SilentlyContinue | Where-Object { $$_.Name -match 'Vimora' -or $$_.DisplayName -match 'Vimora' } | ForEach-Object { Stop-Service -Name $$_.Name -Force -ErrorAction SilentlyContinue }$\" >> $\"%LOG%$\" 2>&1$\r$\n"
  ${If} $KillFull == "1"
    FileWrite $0 "powershell -NoProfile -ExecutionPolicy Bypass -Command $\"Get-Service -ErrorAction SilentlyContinue | Where-Object { $$_.Name -match 'Vimora' -or $$_.DisplayName -match 'Vimora' } | ForEach-Object { $$null = sc.exe delete $$_.Name }$\" >> $\"%LOG%$\" 2>&1$\r$\n"
  ${EndIf}
  FileWrite $0 "for /l %%i in (1,1,25) do ($\r$\n"
  FileWrite $0 "  powershell -NoProfile -ExecutionPolicy Bypass -Command $\"Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $$_.ExecutablePath -match '\\Vimora\\' } | ForEach-Object { Stop-Process -Id $$_.ProcessId -Force -ErrorAction SilentlyContinue }$\" >> $\"%LOG%$\" 2>&1$\r$\n"
  FileWrite $0 "  ping -n 2 127.0.0.1 >nul$\r$\n"
  FileWrite $0 "  powershell -NoProfile -ExecutionPolicy Bypass -Command $\"if (@(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $$_.ExecutablePath -match '\\Vimora\\' }).Count -eq 0) { exit 0 } else { exit 1 }$\"$\r$\n"
  FileWrite $0 "  if not errorlevel 1 goto stopped$\r$\n"
  FileWrite $0 ")$\r$\n"
  FileWrite $0 "echo fail>$\"%WINDIR%\Temp\vimora-kill-done-$9.txt$\"$\r$\n"
  FileWrite $0 "exit /b 1$\r$\n"
  FileWrite $0 ":stopped$\r$\n"
  ; Repair the destination from SYSTEM. An older Vimora (or a broken ACL) can leave the
  ; install folder unwritable even for an elevated administrator; a SYSTEM task can take
  ; ownership and restore inherited permissions before the installer writes the new file.
  FileWrite $0 "if not exist $\"%D%$\" mkdir $\"%D%$\" >> $\"%LOG%$\" 2>&1$\r$\n"
  FileWrite $0 "takeown /f $\"%D%$\" /r /d y >> $\"%LOG%$\" 2>&1$\r$\n"
  FileWrite $0 "icacls $\"%D%$\" /reset /T /C >> $\"%LOG%$\" 2>&1$\r$\n"
  FileWrite $0 "icacls $\"%D%$\" /grant *S-1-5-32-544:(OI)(CI)F /T /C >> $\"%LOG%$\" 2>&1$\r$\n"
  ; The same repair for the old C:\Program Files\Vimora location. It can hold the other half
  ; of a 0.3.1x install (vimora-server.exe or vimora-client.exe) that survived earlier removals.
  FileWrite $0 "if exist $\"${LEGACY}$\" takeown /f $\"${LEGACY}$\" /r /d y >> $\"%LOG%$\" 2>&1$\r$\n"
  FileWrite $0 "if exist $\"${LEGACY}$\" icacls $\"${LEGACY}$\" /reset /T /C >> $\"%LOG%$\" 2>&1$\r$\n"
  FileWrite $0 "if exist $\"${LEGACY}$\" icacls $\"${LEGACY}$\" /grant *S-1-5-32-544:(OI)(CI)F /T /C >> $\"%LOG%$\" 2>&1$\r$\n"
  FileWrite $0 "echo ok>$\"%WINDIR%\Temp\vimora-kill-done-$9.txt$\"$\r$\n"
  FileWrite $0 "exit /b 0$\r$\n"
  FileClose $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /create /f /tn "Vimora Kill $9" /tr "cmd.exe /c $WINDIR\Temp\vimora-kill-$9.cmd" /sc once /st 00:00 /ru SYSTEM /rl HIGHEST'
  Pop $0
  ${If} $0 != "0"
    ; Never leave a half-created task behind: $9 changes on every run, so nobody would
    ; ever clean it up.
    nsExec::Exec '"$SYSDIR\schtasks.exe" /delete /f /tn "Vimora Kill $9"'
    Pop $0
    Delete "$WINDIR\Temp\vimora-kill-$9.cmd"
    Return
  ${EndIf}
  nsExec::Exec '"$SYSDIR\schtasks.exe" /run /tn "Vimora Kill $9"'
  Pop $0
  ${If} $0 != "0"
    nsExec::Exec '"$SYSDIR\schtasks.exe" /delete /f /tn "Vimora Kill $9"'
    Pop $0
    Delete "$WINDIR\Temp\vimora-kill-$9.cmd"
    Return
  ${EndIf}
  StrCpy $1 0
  ${Do}
    Sleep 500
    IntOp $1 $1 + 1
    ${If} ${FileExists} "$WINDIR\Temp\vimora-kill-done-$9.txt"
      ${Break}
    ${EndIf}
  ; The batch's worst case on a slow PC (an AV scanning every kill) is ~135 s: waiting only
  ; 90 s produced a false "stop failed" that aborted real updates.
  ${LoopUntil} $1 >= 300
  nsExec::Exec '"$SYSDIR\schtasks.exe" /delete /f /tn "Vimora Kill $9"'
  Pop $0
  Delete "$WINDIR\Temp\vimora-kill-$9.cmd"
FunctionEnd
!macroend
!insertmacro KillPreviousFunction ""
!insertmacro KillPreviousFunction "un."

; Ends the running student copies and swaps the staged vimora-student.new.exe into place. Runs
; from a one-shot SYSTEM task because the agent's guard denies PROCESS_TERMINATE to everyone
; but SYSTEM (see guard.rs), so an installer run by an administrator cannot end it.
; Sets $SwapOk to "1" when the new file is in place. The installer has already written
; vimora-student.new.exe next to the installed copy.
Function SwapFromSystem
  StrCpy $SwapOk "0"
  StrCpy $KillFull "0"
  Call KillPrevious
  ClearErrors
  FileOpen $0 "$WINDIR\Temp\vimora-kill-done-$9.txt" r
  ${If} ${Errors}
    !insertmacro Trace "stop task produced no result"
    Return
  ${EndIf}
  FileRead $0 $2
  FileClose $0
  StrCpy $2 $2 2
  ${If} $2 != "ok"
    !insertmacro Trace "stop task failed"
    Return
  ${EndIf}
  Delete "$WINDIR\Temp\vimora-kill-done-$9.txt"
  Delete "$WINDIR\Temp\vimora-swap-$9.cmd"
  Delete "$WINDIR\Temp\vimora-swap-done-$9.txt"
  ClearErrors
  FileOpen $0 "$WINDIR\Temp\vimora-swap-$9.cmd" w
  ${If} ${Errors}
    Return
  ${EndIf}
  FileWrite $0 "@echo off$\r$\n"
  FileWrite $0 "set $\"D=$INSTDIR$\"$\r$\n"
  FileWrite $0 "set $\"N=$ExeName$\"$\r$\n"
  FileWrite $0 "set $\"O=vimora-student.old-$9.exe$\"$\r$\n"
  FileWrite $0 "set $\"DONE=%WINDIR%\Temp\vimora-swap-done-$9.txt$\"$\r$\n"
  FileWrite $0 "set $\"LOG=%WINDIR%\Temp\vimora-swap.log$\"$\r$\n"
  FileWrite $0 "echo --- %DATE% %TIME% dir=$\"%D%$\" exe=$\"%N%$\" >> $\"%LOG%$\"$\r$\n"
  FileWrite $0 "if not exist $\"%D%\vimora-student.new.exe$\" goto fail$\r$\n"
  FileWrite $0 "powershell -NoProfile -ExecutionPolicy Bypass -Command $\"Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $$_.ExecutablePath -match '\\Vimora\\' } | ForEach-Object { Stop-Process -Id $$_.ProcessId -Force -ErrorAction SilentlyContinue }$\" >> $\"%LOG%$\" 2>&1$\r$\n"
  FileWrite $0 "ping -n 2 127.0.0.1 >nul$\r$\n"
  FileWrite $0 "if exist $\"%D%\%N%$\" move /y $\"%D%\%N%$\" $\"%D%\%O%$\" >> $\"%LOG%$\" 2>&1$\r$\n"
  FileWrite $0 "if errorlevel 1 goto fail$\r$\n"
  FileWrite $0 "move /y $\"%D%\vimora-student.new.exe$\" $\"%D%\%N%$\" >> $\"%LOG%$\" 2>&1$\r$\n"
  FileWrite $0 "if errorlevel 1 goto restore_fail$\r$\n"
  FileWrite $0 "if exist $\"%D%\vimora-student.new.exe$\" goto restore_fail$\r$\n"
  FileWrite $0 "if not exist $\"%D%\%N%$\" goto restore_fail$\r$\n"
  FileWrite $0 "echo ok>$\"%DONE%$\"$\r$\n"
  FileWrite $0 "echo swap-ok >> $\"%LOG%$\"$\r$\n"
  FileWrite $0 "exit /b 0$\r$\n"
  FileWrite $0 ":restore_fail$\r$\n"
  FileWrite $0 "if exist $\"%D%\%O%$\" move /y $\"%D%\%O%$\" $\"%D%\%N%$\" >> $\"%LOG%$\" 2>&1$\r$\n"
  FileWrite $0 ":fail$\r$\n"
  FileWrite $0 "echo fail>$\"%DONE%$\"$\r$\n"
  FileWrite $0 "echo swap-fail >> $\"%LOG%$\"$\r$\n"
  FileWrite $0 "exit /b 1$\r$\n"
  FileClose $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /create /f /tn "Vimora Swap $9" /tr "cmd.exe /c $WINDIR\Temp\vimora-swap-$9.cmd" /sc once /st 00:00 /ru SYSTEM /rl HIGHEST'
  Pop $0
  ${If} $0 != "0"
    !insertmacro Trace "swap task create exit=$0"
    Return
  ${EndIf}
  nsExec::Exec '"$SYSDIR\schtasks.exe" /run /tn "Vimora Swap $9"'
  Pop $0
  ${If} $0 != "0"
    !insertmacro Trace "swap task run exit=$0"
    Goto swap_cleanup
  ${EndIf}
  StrCpy $1 0
  ${Do}
    Sleep 500
    IntOp $1 $1 + 1
    ${If} ${FileExists} "$WINDIR\Temp\vimora-swap-done-$9.txt"
      ${Break}
    ${EndIf}
  ${LoopUntil} $1 >= 120
  ClearErrors
  FileOpen $0 "$WINDIR\Temp\vimora-swap-done-$9.txt" r
  ${IfNot} ${Errors}
    FileRead $0 $2
    FileClose $0
    StrCpy $2 $2 2
    ${If} $2 == "ok"
    ${AndIfNot} ${FileExists} "$INSTDIR\vimora-student.new.exe"
    ${AndIf} ${FileExists} "$INSTDIR\$ExeName"
      StrCpy $SwapOk "1"
    ${EndIf}
  ${EndIf}
  swap_cleanup:
  !insertmacro Trace "swap verified=$SwapOk"
  nsExec::Exec '"$SYSDIR\schtasks.exe" /delete /f /tn "Vimora Swap $9"'
  Pop $0
  Delete "$WINDIR\Temp\vimora-swap-$9.cmd"
  Delete "$WINDIR\Temp\vimora-swap-done-$9.txt"
  ${If} $SwapOk != "1"
    ${IfNot} ${FileExists} "$INSTDIR\$ExeName"
    ${AndIf} ${FileExists} "$INSTDIR\vimora-student.old-$9.exe"
      Rename "$INSTDIR\vimora-student.old-$9.exe" "$INSTDIR\$ExeName"
    ${EndIf}
  ${EndIf}
FunctionEnd

; The 0.3.27 student program in C:\Program Files\Vimora (this computer was just moved here).
Function RemoveLegacyStudent
  ${If} "${LEGACY}" == "$INSTDIR"
    Return
  ${EndIf}
  ; Never leave one half of an old 0.3.1x installation behind. The old client and server
  ; shared this folder; keeping either one lets the old version start again and reinstall
  ; itself after the new version is uninstalled.
  nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM vimora-client.exe'
  Pop $0
  nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM vimora-server.exe'
  Pop $0
  Sleep 1000
  RMDir /r /REBOOTOK "${LEGACY}"
FunctionEnd

; Reinstalación limpia: solo tras /CLEAN y su confirmación. Pasa el desinstalador de la versión
; anterior (silencioso, con /BYTEACHER), borra lo que quede y también la vinculación y los datos
; por usuario. Una actualización normal nunca entra aquí y conserva toda la configuración.
Function CleanPreviousInstall
  ; Explicit destructive choice only. Ordinary updates never enter this function and never
  ; delete service.json, pairing or per-user configuration.
  !insertmacro Trace "explicit clean install started"
  StrCpy $KillFull "0"
  Call KillPrevious
  ClearErrors
  FileOpen $0 "$WINDIR\Temp\vimora-kill-done-$9.txt" r
  ${If} ${Errors}
    !insertmacro RestoreService
    StrCpy $InstallFail "24"
    SetErrorLevel 24
    Abort "$(StopFailed)"
  ${EndIf}
  FileRead $0 $2
  FileClose $0
  StrCpy $2 $2 2
  ${If} $2 != "ok"
    !insertmacro RestoreService
    StrCpy $InstallFail "24"
    SetErrorLevel 24
    Abort "$(StopFailed)"
  ${EndIf}
  Delete "$WINDIR\Temp\vimora-kill-done-$9.txt"
  nsExec::Exec '"$SYSDIR\takeown.exe" /f "$INSTDIR" /r /d y'
  Pop $0
  nsExec::Exec '"$SYSDIR\icacls.exe" "$INSTDIR" /reset /T /C'
  Pop $0
  ${If} ${FileExists} "$INSTDIR\uninstall.exe"
    nsExec::Exec '"$INSTDIR\uninstall.exe" /S /BYTEACHER'
    Pop $0
    ${If} $0 == "3"
      !insertmacro EnableServiceTasks
      StrCpy $InstallFail "24"
      SetErrorLevel 24
      Abort "$(UnFrozen)"
    ${EndIf}
    StrCpy $1 0
    ${Do}
      Sleep 1000
      IntOp $1 $1 + 1
      ${IfNot} ${FileExists} "$INSTDIR\vimora-student.exe"
      ${AndIfNot} ${FileExists} "$INSTDIR\vimora-client.exe"
      ${AndIfNot} ${FileExists} "$INSTDIR\uninstall.exe"
        ${Break}
      ${EndIf}
    ${LoopUntil} $1 >= 45
  ${ElseIf} ${FileExists} "$INSTDIR\$ExeName"
    nsExec::Exec /TIMEOUT=90000 '"$INSTDIR\$ExeName" purge'
    Pop $0
    ${If} $0 == "3"
      !insertmacro EnableServiceTasks
      StrCpy $InstallFail "24"
      SetErrorLevel 24
      Abort "$(UnFrozen)"
    ${EndIf}
  ${EndIf}
  StrCpy $KillFull "1"
  Call KillPrevious
  StrCpy $KillFull "0"
  ClearErrors
  FileOpen $0 "$WINDIR\Temp\vimora-kill-done-$9.txt" r
  ${If} ${Errors}
    !insertmacro RestoreService
    StrCpy $InstallFail "24"
    SetErrorLevel 24
    Abort "$(StopFailed)"
  ${EndIf}
  FileRead $0 $2
  FileClose $0
  StrCpy $2 $2 2
  ${If} $2 != "ok"
    !insertmacro RestoreService
    StrCpy $InstallFail "24"
    SetErrorLevel 24
    Abort "$(StopFailed)"
  ${EndIf}
  Delete "$WINDIR\Temp\vimora-kill-done-$9.txt"
  StrCpy $1 0
  ${Do}
    RMDir /r "$INSTDIR"
    Sleep 500
    IntOp $1 $1 + 1
    ${IfNot} ${FileExists} "$INSTDIR\vimora-student.exe"
    ${AndIfNot} ${FileExists} "$INSTDIR\vimora-client.exe"
    ${AndIfNot} ${FileExists} "$INSTDIR\uninstall.exe"
      ${Break}
    ${EndIf}
  ${LoopUntil} $1 >= 10
  ${If} ${FileExists} "$INSTDIR\vimora-student.exe"
  ${OrIf} ${FileExists} "$INSTDIR\vimora-client.exe"
  ${OrIf} ${FileExists} "$INSTDIR\uninstall.exe"
    !insertmacro RestoreService
    StrCpy $InstallFail "24"
    SetErrorLevel 24
    Abort "$(StopFailed)"
  ${EndIf}
  !insertmacro Trace "explicit clean install removed previous files and configuration"
FunctionEnd

Function InstallTeacher
  ; The same explicit clean choice shown for a student also applies to a teacher. Previously
  ; the wizard confirmed deletion but this path silently ignored /CLEAN.
  ${If} $CleanInstall == "1"
    Call CleanPreviousInstall
    ${If} $InstallFail != "0"
      Abort
    ${EndIf}
  ${Else}
    !insertmacro StopOldBeforeFiles
  ${EndIf}
  SetOutPath "$INSTDIR"
  ${If} ${FileExists} "$INSTDIR"
    nsExec::Exec '"$SYSDIR\takeown.exe" /f "$INSTDIR" /r /d y'
    Pop $0
    nsExec::Exec '"$SYSDIR\icacls.exe" "$INSTDIR" /grant "*S-1-5-32-544:(OI)(CI)F" /T /C'
    Pop $0
  ${EndIf}
  !insertmacro Step "files"
  Delete "$INSTDIR\vimora-teacher.new.exe"
  ClearErrors
  File "/oname=vimora-teacher.new.exe" "${BINDIR}\vimora-teacher.exe"
  ${If} ${Errors}
  ${OrIfNot} ${FileExists} "$INSTDIR\vimora-teacher.new.exe"
    !insertmacro Trace "teacher staging failed"
    StrCpy $InstallFail "22"
    MessageBox MB_OK|MB_ICONSTOP "$(PermissionDenied)"
    SetErrorLevel 22
    Abort "$(SwapFailed)"
  ${EndIf}
  nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM vimora-teacher.exe'
  Pop $0
  Sleep 500
  ${If} ${FileExists} "$INSTDIR\vimora-teacher.exe"
    ClearErrors
    Rename "$INSTDIR\vimora-teacher.exe" "$INSTDIR\vimora-teacher.old-$9.exe"
    ${If} ${Errors}
      StrCpy $InstallFail "22"
      SetErrorLevel 22
      Abort "$(SwapFailed)"
    ${EndIf}
  ${EndIf}
  ClearErrors
  Rename "$INSTDIR\vimora-teacher.new.exe" "$INSTDIR\vimora-teacher.exe"
  ${If} ${Errors}
    ${If} ${FileExists} "$INSTDIR\vimora-teacher.old-$9.exe"
      Rename "$INSTDIR\vimora-teacher.old-$9.exe" "$INSTDIR\vimora-teacher.exe"
    ${EndIf}
    StrCpy $InstallFail "22"
    SetErrorLevel 22
    Abort "$(SwapFailed)"
  ${EndIf}
  ClearErrors
  File "/oname=vimora.ico" "vimora.ico"
  ${If} ${Errors}
    ; Cosmetic, same as the student: never fail a teacher update over the icon.
    !insertmacro Trace "icon write failed (non-fatal)"
  ${EndIf}
  ClearErrors
  WriteUninstaller "$INSTDIR\uninstall.exe"
  ${If} ${Errors}
    !insertmacro Trace "teacher uninstaller write failed"
    StrCpy $InstallFail "22"
    MessageBox MB_OK|MB_ICONSTOP "$(PermissionDenied)"
    SetErrorLevel 22
    Abort "$(SwapFailed)"
  ${EndIf}
  ; Student computers connect on TCP 47801.
  nsExec::Exec '"$SYSDIR\netsh.exe" advfirewall firewall delete rule name="Vimora Console"'
  Pop $0
  nsExec::Exec '"$SYSDIR\netsh.exe" advfirewall firewall delete rule name="Vimora Teacher"'
  Pop $0
  nsExec::Exec '"$SYSDIR\netsh.exe" advfirewall firewall add rule name="Vimora Teacher" dir=in action=allow protocol=TCP localport=47801 program="$INSTDIR\vimora-teacher.exe"'
  Pop $0
  CreateShortcut "$SMPROGRAMS\Vimora.lnk" "$INSTDIR\vimora-teacher.exe"
  CreateShortcut "$DESKTOP\Vimora.lnk" "$INSTDIR\vimora-teacher.exe"
  ; Starts with Windows and keeps running (in the taskbar / tray).
  DeleteRegValue HKLM "${RUNKEY}" "VimoraConsole"
  WriteRegStr HKLM "${RUNKEY}" "VimoraTeacher" '"$INSTDIR\vimora-teacher.exe"'
  WriteRegStr HKLM "${UNKEY}" "DisplayName" "Vimora"
  WriteRegStr HKLM "${UNKEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKLM "${UNKEY}" "Publisher" "VEYMAY"
  WriteRegStr HKLM "${UNKEY}" "DisplayIcon" "$INSTDIR\vimora.ico"
  WriteRegStr HKLM "${UNKEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKLM "${UNKEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegStr HKLM "${UNKEY}" "URLInfoAbout" "https://github.com/veymay/vimora"
  WriteRegDWORD HKLM "${UNKEY}" "NoModify" 1
  WriteRegDWORD HKLM "${UNKEY}" "NoRepair" 1
  DeleteRegValue HKLM "${UNKEY}" "NoRemove"
  DeleteRegValue HKLM "${UNKEY}" "SystemComponent"
  ; The 0.3.1x programs used vimora-client.exe / vimora-server.exe. Remove both aliases even
  ; when the update happened in place: a surviving old server or client can start again later
  ; and restore Vimora after an uninstall. The new program uses vimora-student.exe or
  ; vimora-teacher.exe, so these names in the legacy folder are always the old copy.
  ${If} ${FileExists} "${LEGACY}\vimora-server.exe"
    nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM vimora-server.exe'
    Pop $0
    Sleep 500
    Delete /REBOOTOK "${LEGACY}\vimora-server.exe"
  ${EndIf}
  ${If} ${FileExists} "${LEGACY}\vimora-client.exe"
    nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM vimora-client.exe'
    Pop $0
    Sleep 500
    Delete /REBOOTOK "${LEGACY}\vimora-client.exe"
  ${EndIf}
  ${If} "${LEGACY}" != "$INSTDIR"
    RMDir /r /REBOOTOK "${LEGACY}"
  ${EndIf}
  ; After its own update (silent) the program comes back; a new install starts it too.
  ${If} $Silent == "1"
  ${OrIf} $Launch == "1"
    Exec '"$WINDIR\explorer.exe" "$INSTDIR\vimora-teacher.exe"'
  ${EndIf}
FunctionEnd

; Deletes the files earlier updates moved aside (those still running are skipped).
Function DeleteOldFiles
  Delete "$INSTDIR\vimora-client.old.exe"
  Delete "$INSTDIR\vimora-server.old.exe"
  FindFirst $0 $1 "$INSTDIR\vimora-*.old-*.exe"
  ${DoWhile} $1 != ""
    Delete "$INSTDIR\$1"
    FindNext $0 $1
  ${Loop}
  FindClose $0
FunctionEnd

; --- uninstall -----------------------------------------------------------------------------------
Function un.onInit
  StrCpy $ByTeacher "0"
  StrCpy $KillFull "0"
  System::Call 'kernel32::GetTickCount() i .r9'
  ${GetParameters} $R0
  ClearErrors
  ${GetOptions} $R0 "/BYTEACHER" $R1
  ${IfNot} ${Errors}
    StrCpy $ByTeacher "1"
  ${EndIf}
  ; On a student computer only the teacher removes Vimora (the service runs this with
  ; /BYTEACHER when the teacher asks for it).
  ${If} ${FileExists} "$INSTDIR\vimora-student.exe"
  ${OrIf} ${FileExists} "$INSTDIR\vimora-client.exe"
    ${If} $ByTeacher != "1"
      MessageBox MB_OK|MB_ICONSTOP "$(UnTeacherOnly)" /SD IDOK
      Abort
    ${EndIf}
  ${EndIf}
FunctionEnd

Section "Uninstall"
  ${If} ${RunningX64}
    SetRegView 64
    ${DisableX64FSRedirection}
  ${EndIf}
  nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM vimora-teacher.exe'
  Pop $0
  nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM vimora-server.exe'
  Pop $0
  ; Stop protected student processes as SYSTEM before purge/delete. On a frozen PC keep the
  ; registrations intact: purge disables the filter and the service finishes after restart.
  StrCpy $ExeName ""
  ${If} ${FileExists} "$INSTDIR\vimora-student.exe"
    StrCpy $ExeName "vimora-student.exe"
  ${ElseIf} ${FileExists} "$INSTDIR\vimora-client.exe"
    StrCpy $ExeName "vimora-client.exe"
  ${EndIf}
  ${If} $ExeName != ""
    nsExec::Exec '"$INSTDIR\$ExeName" is-frozen'
    Pop $0
    ${If} $0 == "0"
      nsExec::Exec /TIMEOUT=90000 '"$INSTDIR\$ExeName" purge'
      Pop $0
      nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service Watchdog" /enable'
      Pop $1
      nsExec::Exec '"$SYSDIR\schtasks.exe" /run /tn "Vimora Service"'
      Pop $1
      MessageBox MB_OK|MB_ICONINFORMATION "$(UnFrozen)" /SD IDOK
      SetErrorLevel 3
      Quit
    ${EndIf}
    StrCpy $KillFull "1"
    Call un.KillPrevious
    StrCpy $KillFull "0"
    ClearErrors
    FileOpen $0 "$WINDIR\Temp\vimora-kill-done-$9.txt" r
    ${If} ${Errors}
      nsExec::Exec /TIMEOUT=90000 '"$INSTDIR\$ExeName" setup'
      Pop $1
      MessageBox MB_OK|MB_ICONSTOP "$(StopFailed)" /SD IDOK
      SetErrorLevel 27
      Abort
    ${EndIf}
    FileRead $0 $2
    FileClose $0
    StrCpy $2 $2 2
    Delete "$WINDIR\Temp\vimora-kill-done-$9.txt"
    ${If} $2 != "ok"
      nsExec::Exec /TIMEOUT=90000 '"$INSTDIR\$ExeName" setup'
      Pop $1
      MessageBox MB_OK|MB_ICONSTOP "$(StopFailed)" /SD IDOK
      SetErrorLevel 27
      Abort
    ${EndIf}
    nsExec::Exec '"$SYSDIR\takeown.exe" /f "$INSTDIR" /r /d y'
    Pop $0
    nsExec::Exec '"$SYSDIR\icacls.exe" "$INSTDIR" /reset /T /C'
    Pop $0
    nsExec::Exec /TIMEOUT=90000 '"$INSTDIR\$ExeName" purge'
    Pop $0
    ${If} $0 != "0"
      nsExec::Exec /TIMEOUT=90000 '"$INSTDIR\$ExeName" setup'
      Pop $1
      SetErrorLevel 27
      Abort
    ${EndIf}
  ${EndIf}
  nsExec::Exec '"$SYSDIR\netsh.exe" advfirewall firewall delete rule name="Vimora Console"'
  Pop $0
  nsExec::Exec '"$SYSDIR\netsh.exe" advfirewall firewall delete rule name="Vimora Agent"'
  Pop $0
  nsExec::Exec '"$SYSDIR\netsh.exe" advfirewall firewall delete rule name="Vimora Teacher"'
  Pop $0
  nsExec::Exec '"$SYSDIR\netsh.exe" advfirewall firewall delete rule name="Vimora Student"'
  Pop $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /end /tn "Vimora Service"'
  Pop $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /delete /tn "Vimora Service" /f'
  Pop $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /delete /tn "Vimora Service Watchdog" /f'
  Pop $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /delete /tn "Vimora Update" /f'
  Pop $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /delete /tn "Vimora Updater" /f'
  Pop $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /delete /tn "Vimora Updater Boot" /f'
  Pop $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /delete /tn "Vimora Agent" /f'
  Pop $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /delete /tn "Vimora Student" /f'
  Pop $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /delete /tn "Vimora Remove" /f'
  Pop $0
  DeleteRegValue HKLM "${RUNKEY}" "VimoraAgent"
  DeleteRegValue HKLM "${RUNKEY}" "VimoraStudent"
  DeleteRegValue HKLM "${RUNKEY}" "VimoraConsole"
  DeleteRegValue HKLM "${RUNKEY}" "VimoraTeacher"
  ; Names used by the 0.3.1x client/server pair.
  DeleteRegValue HKLM "${RUNKEY}" "VimoraClient"
  DeleteRegValue HKLM "${RUNKEY}" "VimoraServer"
  DeleteRegKey HKLM "${UNKEY}"
  DeleteRegKey HKLM "Software\Vimora"
  Delete "$SMPROGRAMS\Vimora.lnk"
  Delete "$DESKTOP\Vimora.lnk"
  ; Remove every old location, not just one branch. A leftover vimora-server.exe /
  ; vimora-client.exe in C:\\Program Files\\Vimora lets the pre-0.3.28 version start again and
  ; reinstall itself. The SYSTEM helper above already stopped them and restored write access;
  ; make the administrator's own identity the owner for any folder that is still protected.
  nsExec::Exec '"$SYSDIR\takeown.exe" /f "${LEGACY}" /r /d y'
  Pop $0
  nsExec::Exec '"$SYSDIR\icacls.exe" "${LEGACY}" /reset /T /C'
  Pop $0
  nsExec::Exec '"$SYSDIR\icacls.exe" "${LEGACY}" /grant "*S-1-5-32-544:(OI)(CI)F" /T /C'
  Pop $0
  RMDir /r /REBOOTOK "${LEGACY}"
  RMDir /r /REBOOTOK "$INSTDIR"
  ReadEnvStr $0 ProgramData
  ${If} $0 != ""
    RMDir /r "$0\Vimora"
  ${EndIf}
SectionEnd
