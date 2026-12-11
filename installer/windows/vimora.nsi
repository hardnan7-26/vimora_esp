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
; Build:  makensis -DVERSION=0.3.79 -DBINDIR=target/x86_64-pc-windows-gnu/release installer/windows/vimora.nsi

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
; The plain pages (used when the setup window could not open or the antivirus blocked it) ask
; for the language, remembering the last answer in the registry.
!define MUI_LANGDLL_REGISTRY_ROOT "HKLM"
!define MUI_LANGDLL_REGISTRY_KEY "Software\Vimora"
!define MUI_LANGDLL_REGISTRY_VALUENAME "Language"

!define RUNKEY "Software\Microsoft\Windows\CurrentVersion\Run"
!define UNKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Vimora"
!define LEGACY "$PROGRAMFILES64\Vimora"

; The step the installer is at, written for Vimora's service (it shows it to the teacher and
; can tell a stuck installer from a slow one): %ProgramData%\Vimora\updates\install-step.txt.
!macro Step name
  ReadEnvStr $R8 ProgramData
  CreateDirectory "$R8\Vimora\updates"
  FileOpen $R9 "$R8\Vimora\updates\install-step.txt" w
  FileWrite $R9 "${name}"
  FileClose $R9
!macroend

; Diagnostic trace: every install attempt appends its steps to
; C:\Windows\Temp\vimora-install-trace.log (the setup window writes vimora-wizard.log next to it),
; so an install that fails on a school PC can be diagnosed from the files alone. The file is
; opened in append mode in .onInit and every line carries the process id: the setup window and the
; silent installer it starts are two processes, and opening with "w" in both truncated each other.
!macro Trace msg
  ${If} $R6 != ""
    FileWrite $R6 "pid=$R7 ${msg}$\r$\n"
  ${EndIf}
!macroend

Var Role        ; "student" | "teacher"
Var Silent
Var Lang        ; "uz" | "ru" | "en" | "es" | ""
Var Launch
Var ExeName     ; the student program's file name (old name when updated in place)
Var InPlace
Var SwapOk      ; "1" when a SYSTEM task put the staged student program in place
Var KillFull    ; "1" when KillPrevious must also remove the old tasks and services for good
Var CleanInstall ; "1" when the old version is removed before installing (reinstalación limpia)
Var CleanRestore ; "1" when the config backup made before the clean install must be put back
Var StageOk      ; "1" when the installer itself wrote vimora-student.new.exe
Var ByTeacher
Var RadioStudent
Var RadioTeacher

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
LangString SwapFailed ${LANG_SPANISH} "No se pudo reemplazar el programa: puede que Vimora siga abierto. Cierra Vimora y vuelve a ejecutar el instalador (o elige la reinstalación limpia). Si vuelve a ocurrir, envía el archivo C:\Windows\Temp\vimora-install-trace.log."
LangString CleanAsk ${LANG_UZBEK} "Avvalgi Vimora o'chirib, qaytadan o'rnatilsinmi? (juftlik saqlanadi)"
LangString CleanAsk ${LANG_RUSSIAN} "Удалить предыдущую Vimora и установить заново? (сопряжение сохранится)"
LangString CleanAsk ${LANG_ENGLISH} "Remove the previous Vimora and install it again? (pairing is kept)"
LangString CleanAsk ${LANG_SPANISH} "¿Eliminar la Vimora anterior y reinstalar de cero? (se conserva la vinculación)"
LangString SetupFailed ${LANG_UZBEK} "Dastur o'rnatildi, lekin Windows uni sozlashga ruxsat bermadi (antivirus). Windows xavfsizligi > Virusdan himoya > Istisnolar bo'limiga C:\Program Files (x86)\Vimora papkasini qo'shib, o'rnatuvchini qayta ishga tushiring."
LangString SetupFailed ${LANG_RUSSIAN} "Программа установлена, но Windows не дала её настроить (антивирус). Добавьте папку C:\Program Files (x86)\Vimora в исключения (Безопасность Windows > Защита от вирусов > Исключения) и запустите установщик снова."
LangString SetupFailed ${LANG_ENGLISH} "The program was installed, but Windows did not let it finish setting up (antivirus). Add C:\Program Files (x86)\Vimora to the exclusions (Windows Security > Virus & threat protection > Exclusions) and run the installer again."
LangString SetupFailed ${LANG_SPANISH} "El programa se instaló, pero Windows no dejó terminar de configurarlo (antivirus). Añade C:\Program Files (x86)\Vimora a las exclusiones (Seguridad de Windows > Protección antivirus > Exclusiones) y ejecuta el instalador de nuevo."
LangString UnAdminAsk ${LANG_UZBEK} "Bu o'quvchi kompyuteri: Vimora'ni faqat o'qituvchi o'chirishi kerak. Administrator sifatida baribir o'chirilsinmi? (juftlik va sozlamalar o'chadi)"
LangString UnAdminAsk ${LANG_RUSSIAN} "Это ученический компьютер: удалять Vimora должен только учитель. Всё равно удалить как администратор? (сопряжение и настройки будут удалены)"
LangString UnAdminAsk ${LANG_ENGLISH} "This is a student computer: only the teacher should remove Vimora. Remove it anyway as administrator? (pairing and settings are deleted)"
LangString UnAdminAsk ${LANG_SPANISH} "Este es un equipo de alumno: solo el profesor debería quitar Vimora. ¿Quitarlo de todos modos como administrador? (se borran la vinculación y la configuración)"

; --- start-up: command line, then Vimora's own setup window ------------------------------------
Function .onInit
  StrCpy $Role "student"
  StrCpy $Silent "0"
  StrCpy $Lang ""
  StrCpy $Launch "0"
  StrCpy $R6 ""
  System::Call 'kernel32::GetCurrentProcessId() i .R7'
  ${GetParameters} $R0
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
  ; Keep the previous trace when it is small, start a new one when it got huge.
  ${If} ${FileExists} "$WINDIR\Temp\vimora-install-trace.log"
    FileOpen $0 "$WINDIR\Temp\vimora-install-trace.log" r
    FileSeek $0 0 END $1
    FileClose $0
    ${If} $1 > 1048576
      Delete "$WINDIR\Temp\vimora-install-trace.log"
    ${EndIf}
  ${EndIf}
  FileOpen $R6 "$WINDIR\Temp\vimora-install-trace.log" a
  !insertmacro Trace "onInit: role=$Role lang=$Lang silent=$Silent clean=$CleanInstall launch=$Launch"
  ; The student program also serves as the setup window and the freeze check.
  InitPluginsDir
  SetOutPath "$PLUGINSDIR"
  ; Windows Defender sees the setup window (an unsigned copy of the program in a temporary folder)
  ; as unknown and can block or quarantine it; it can also block the new files. Exclude the
  ; folders this installer writes to. When Defender is off, managed by a school policy, or the
  ; command is not allowed, it just fails and the install goes on.
  ReadEnvStr $2 PROGRAMDATA
  StrCpy $R1 "$WINDIR\Temp\vimora-defender.cmd"
  Delete "$R1"
  FileOpen $0 "$R1" w
  FileWrite $0 "@echo off$\r$\n"
  FileWrite $0 "powershell -NoProfile -ExecutionPolicy Bypass -Command $\"Add-MpPreference -ExclusionPath '$INSTDIR','${LEGACY}','$PLUGINSDIR','$TEMP','$2\Vimora' -ErrorAction SilentlyContinue; Add-MpPreference -ExclusionProcess 'vimora-student.exe','vimora-teacher.exe' -ErrorAction SilentlyContinue; Add-MpPreference -ControlledFolderAccessAllowedApplications '$INSTDIR\vimora-student.exe','$INSTDIR\vimora-teacher.exe' -ErrorAction SilentlyContinue$\"$\r$\n"
  FileClose $0
  nsExec::ExecToStack '"$SYSDIR\cmd.exe" /c "$R1"'
  Pop $0
  Pop $1
  Delete "$R1"
  !insertmacro Trace "onInit: defender exclusions exit=$0"
  ClearErrors
  File /nonfatal "${BINDIR}\vimora-student.exe"
  ${If} ${Errors}
    !insertmacro Trace "onInit: setup window could not be extracted (antivirus?)"
  ${EndIf}
  ${If} $Silent == "1"
    !insertmacro Trace "onInit: silent install, no setup-wizard"
    SetSilent silent
  ${Else}
    Delete "$PLUGINSDIR\vimora-wizard.marker"
    !insertmacro Trace "onInit: opening setup-wizard"
    ExecWait '"$PLUGINSDIR\vimora-student.exe" setup-wizard "$EXEPATH" "$PLUGINSDIR\vimora-wizard.marker"' $0
    !insertmacro Trace "onInit: setup-wizard exit=$0"
    ${If} $0 == 0
      FileClose $R6
      Quit
    ${EndIf}
    ${If} $0 == 1
    ${AndIf} ${FileExists} "$PLUGINSDIR\vimora-wizard.marker"
      ; The user closed the window: the install stops (the marker says the window did run).
      FileClose $R6
      Quit
    ${EndIf}
    ; The setup window never started (antivirus) or could not draw a window: plain pages below.
    !insertmacro Trace "onInit: setup-wizard did not run; using the plain pages"
    ${If} $Lang == ""
      !insertmacro MUI_LANGDLL_DISPLAY
      ${If} $LANGUAGE == ${LANG_SPANISH}
        StrCpy $Lang "es"
      ${ElseIf} $LANGUAGE == ${LANG_RUSSIAN}
        StrCpy $Lang "ru"
      ${ElseIf} $LANGUAGE == ${LANG_UZBEK}
        StrCpy $Lang "uz"
      ${Else}
        StrCpy $Lang "en"
      ${EndIf}
      !insertmacro Trace "onInit: plain pages lang=$Lang"
    ${EndIf}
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

  ; Reinstalación limpia: primero se quita la versión anterior. Se propone por defecto (Sí):
  ; instalar encima de una versión vieja que no se deja cerrar es lo que dejaba el instalador
  ; colgado en los equipos del aula. La vinculación se conserva (se copia y se repone después).
  ${If} $Silent != "1"
    ${If} ${FileExists} "$INSTDIR\vimora-student.exe"
    ${OrIf} ${FileExists} "$INSTDIR\vimora-client.exe"
    ${OrIf} ${FileExists} "$INSTDIR\vimora-teacher.exe"
      StrCpy $CleanInstall "1"
      MessageBox MB_YESNO|MB_ICONQUESTION "$(CleanAsk)" /SD IDYES IDYES clean_yes
      StrCpy $CleanInstall "0"
      Goto clean_done
      clean_yes:
        StrCpy $CleanInstall "1"
      clean_done:
    ${EndIf}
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
Section "Vimora"
  ${If} $Role == "teacher"
    Call InstallTeacher
  ${Else}
    Call InstallStudent
  ${EndIf}
  ; The language both programs start in (chosen in the setup window).
  ${If} $Lang != ""
    WriteRegStr HKLM "Software\Vimora" "Language" $Lang
  ${EndIf}
SectionEnd

; Running programs can't be overwritten but can be renamed: move them aside, the new files go in.
Function InstallStudent
  !insertmacro Step "start"
  StrCpy $ExeName "vimora-student.exe"
  StrCpy $InPlace "0"
  ; A student computer still in the old folder: updated there if it is frozen (or if that can't
  ; be told — the safe way), moved here otherwise.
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
  !insertmacro Trace "install-student: dest=$INSTDIR exe=$ExeName inplace=$InPlace clean=$CleanInstall legacy=${LEGACY}"
  ${If} $CleanInstall == "1"
    Call CleanPreviousInstall
    !insertmacro Trace "install-student: clean install finished, old program removed"
  ${EndIf}
  SetOutPath "$INSTDIR"
  ; Keep the watchdog from restarting the old service while files are swapped.
  nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service Watchdog" /disable'
  Pop $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /end /tn "Vimora Service"'
  Pop $0
  Sleep 1500
  ; The program's folder is locked down by the service (only SYSTEM may change it): an
  ; installer run by hand takes it back first.
  nsExec::Exec '"$SYSDIR\takeown.exe" /f "$INSTDIR" /r /d y'
  Pop $0
  nsExec::Exec '"$SYSDIR\icacls.exe" "$INSTDIR" /reset /T /C'
  Pop $0
  !insertmacro Step "files"
  Call DeleteOldFiles
  System::Call 'kernel32::GetTickCount() i .r9'
  ; Stage the new program first: a silent update that wrote straight onto a name a running copy
  ; still held failed without a word, and the old version stayed installed.
  Delete "$INSTDIR\vimora-student.new.exe"
  ; A write test and the free space of the destination disk: on one school PC the staged copy
  ; could not be written and the log did not say why.
  FileOpen $R5 "$INSTDIR\vimora-write-test.tmp" w
  ${If} $R5 == ""
    !insertmacro Trace "install-student: write test FAILED in $INSTDIR"
  ${Else}
    FileWrite $R5 "ok"
    FileClose $R5
    Delete "$INSTDIR\vimora-write-test.tmp"
    !insertmacro Trace "install-student: write test ok in $INSTDIR"
  ${EndIf}
  nsExec::ExecToStack 'powershell -NoProfile -ExecutionPolicy Bypass -Command "[math]::Floor((Get-PSDrive C).Free/1MB)"'
  Pop $0
  Pop $1
  !insertmacro Trace "install-student: C: free MB=$1"
  StrCpy $StageOk "0"
  ClearErrors
  File /nonfatal "/oname=vimora-student.new.exe" "${BINDIR}\vimora-student.exe"
  ${If} ${Errors}
    !insertmacro Trace "install-student: write attempt 1 FAILED; retrying after 1.2 s"
    Sleep 1200
    nsExec::Exec '"$SYSDIR\attrib.exe" -R "$INSTDIR\vimora-student.new.exe"'
    Pop $0
    Delete "$INSTDIR\vimora-student.new.exe"
    ClearErrors
    File /nonfatal "/oname=vimora-student.new.exe" "${BINDIR}\vimora-student.exe"
  ${EndIf}
  ${If} ${Errors}
    ; A scanner still holds the folder: take it back once more and retry after a pause.
    !insertmacro Trace "install-student: write attempt 2 FAILED; taking the folder back"
    Sleep 1500
    nsExec::Exec '"$SYSDIR\takeown.exe" /f "$INSTDIR" /r /d y'
    Pop $0
    nsExec::Exec '"$SYSDIR\icacls.exe" "$INSTDIR" /reset /T /C'
    Pop $0
    Delete "$INSTDIR\vimora-student.new.exe"
    ClearErrors
    File /nonfatal "/oname=vimora-student.new.exe" "${BINDIR}\vimora-student.exe"
  ${EndIf}
  ${If} ${Errors}
    ; Still not written by us: try the copy Windows already has in the temporary folder (some
    ; scanners let that pass) and let the SYSTEM task below put it in place.
    !insertmacro Trace "install-student: write attempt 3 FAILED; trying the temporary copy"
    ${If} ${FileExists} "$PLUGINSDIR\vimora-student.exe"
      ClearErrors
      CopyFiles /SILENT "$PLUGINSDIR\vimora-student.exe" "$INSTDIR\vimora-student.new.exe"
      ${IfNot} ${Errors}
        StrCpy $StageOk "1"
        !insertmacro Trace "install-student: staged the temporary copy"
      ${EndIf}
    ${EndIf}
    ${If} $StageOk != "1"
      !insertmacro Trace "install-student: no staged copy; the SYSTEM task will copy it"
    ${EndIf}
  ${Else}
    StrCpy $StageOk "1"
    !insertmacro Trace "install-student: staged program written ok"
  ${EndIf}
  ${If} $StageOk == "1"
  ${OrIf} ${FileExists} "$INSTDIR\$ExeName"
    ; The running copy protects itself: its guard gives only SYSTEM the right to end it,
    ; so this installer (Administrators) cannot stop it, and Windows then refuses to rename
    ; the file. Let a one-shot SYSTEM task end the copies and do the swap.
    Call SwapFromSystem
    !insertmacro Trace "install-student: swap finished ok=$SwapOk"
  ${EndIf}
  ${If} $SwapOk != "1"
    ; Fallback (no permission to create the task): rename the running copy, as before.
    ${If} ${FileExists} "$INSTDIR\$ExeName"
      ClearErrors
      Rename "$INSTDIR\$ExeName" "$INSTDIR\vimora-student.old-$9.exe"
      ${If} ${Errors}
        ; Still locked by a running agent or a scanner: end the copies and retry once.
        nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM $ExeName'
        Pop $0
        Sleep 1000
        Rename "$INSTDIR\$ExeName" "$INSTDIR\vimora-student.old-$9.exe"
      ${EndIf}
    ${EndIf}
    ClearErrors
    Rename "$INSTDIR\vimora-student.new.exe" "$INSTDIR\$ExeName"
    ${If} ${Errors}
      ; Put the old file back rather than leave the computer without a program.
      ${If} ${FileExists} "$INSTDIR\vimora-student.old-$9.exe"
        Rename "$INSTDIR\vimora-student.old-$9.exe" "$INSTDIR\$ExeName"
      ${EndIf}
      Delete "$INSTDIR\vimora-student.new.exe"
      MessageBox MB_OK|MB_ICONSTOP "$(SwapFailed)"
    ${EndIf}
  ${EndIf}
  File "/oname=vimora.ico" "vimora.ico"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  ; The new program is in place: the service is back at once (its registrations are made
  ; right after, without anyone waiting for them), and the watchdog works again.
  !insertmacro Step "restart"
  nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service Watchdog" /enable'
  Pop $0
  ; KillPrevious switched every Vimora task off: the service task must be on again before it runs.
  nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service" /enable'
  Pop $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /run /tn "Vimora Service"'
  Pop $0
  ${If} $CleanRestore == "1"
    Call RestorePreviousConfig
  ${EndIf}
  ; The program registers itself: service, sign-in start, firewall, update checks, the files
  ; folder and its (hidden) entry in the program list.
  !insertmacro Step "setup"
  nsExec::Exec /TIMEOUT=90000 '"$INSTDIR\$ExeName" setup'
  Pop $0
  ${If} $0 != "0"
    !insertmacro Trace "install-student: setup exit=$0 (antivirus blocked the program?)"
    ${If} $Silent != "1"
      MessageBox MB_OK|MB_ICONEXCLAMATION "$(SetupFailed)" /SD IDOK
    ${EndIf}
  ${Else}
    !insertmacro Trace "install-student: setup ok"
  ${EndIf}
  ${If} $InPlace != "1"
    Call RemoveLegacyStudent
  ${EndIf}
  !insertmacro Step "done"
  nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service Watchdog" /enable'
  Pop $0
  ; The old version's tray copy still runs from the renamed file: start the new program now.
  ; `single.rs` ends the previous copy, so the tray and its "About" show the new version at once
  ; (an update that only replaced files left the old version on screen until the next logon).
  Exec '"$WINDIR\explorer.exe" "$INSTDIR\$ExeName"'
  FileClose $R6
  StrCpy $R6 ""
FunctionEnd

; Ends every running Vimora copy from the install folders (not the setup window, which also runs
; as vimora-student.exe from the temporary folder) after switching the old watchdog off. The
; agent's guard only lets SYSTEM end it, so this runs from a one-shot SYSTEM task.
; $KillFull == "1" also unregisters the old scheduled tasks and deletes its services: the
; program is about to be removed for good.
Function KillPrevious
  Delete "$WINDIR\Temp\vimora-kill.cmd"
  Delete "$WINDIR\Temp\vimora-kill-done.txt"
  FileOpen $0 "$WINDIR\Temp\vimora-kill.cmd" w
  FileWrite $0 "@echo off$\r$\n"
  FileWrite $0 "set $\"LOG=%WINDIR%\Temp\vimora-kill.log$\"$\r$\n"
  FileWrite $0 "echo --- %DATE% %TIME% >> $\"%LOG%$\"$\r$\n"
  ; Nothing may put the old program back while its files are replaced or removed.
  FileWrite $0 "powershell -NoProfile -ExecutionPolicy Bypass -Command $\"Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $$_.TaskName -match 'Vimora' -and $$_.TaskName -notmatch 'Vimora (Kill|Swap)' } | Disable-ScheduledTask -ErrorAction SilentlyContinue$\" >> $\"%LOG%$\" 2>&1$\r$\n"
  ${If} $KillFull == "1"
    FileWrite $0 "powershell -NoProfile -ExecutionPolicy Bypass -Command $\"Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $$_.TaskName -match 'Vimora' -and $$_.TaskName -notmatch 'Vimora (Kill|Swap)' } | ForEach-Object { Unregister-ScheduledTask -TaskName $$_.TaskName -TaskPath $$_.TaskPath -Confirm:$$false -ErrorAction SilentlyContinue }$\" >> $\"%LOG%$\" 2>&1$\r$\n"
  ${EndIf}
  FileWrite $0 "powershell -NoProfile -ExecutionPolicy Bypass -Command $\"Get-Service -ErrorAction SilentlyContinue | Where-Object { $$_.Name -match 'Vimora' -or $$_.DisplayName -match 'Vimora' } | ForEach-Object { Stop-Service -Name $$_.Name -Force -ErrorAction SilentlyContinue }$\" >> $\"%LOG%$\" 2>&1$\r$\n"
  ${If} $KillFull == "1"
    FileWrite $0 "powershell -NoProfile -ExecutionPolicy Bypass -Command $\"Get-Service -ErrorAction SilentlyContinue | Where-Object { $$_.Name -match 'Vimora' -or $$_.DisplayName -match 'Vimora' } | ForEach-Object { $$null = sc.exe delete $$_.Name }$\" >> $\"%LOG%$\" 2>&1$\r$\n"
  ${EndIf}
  FileWrite $0 "for /l %%i in (1,1,25) do ($\r$\n"
  FileWrite $0 "  powershell -NoProfile -ExecutionPolicy Bypass -Command $\"Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $$_.ExecutablePath -match '\\Vimora\\' } | ForEach-Object { Stop-Process -Id $$_.ProcessId -Force -ErrorAction SilentlyContinue }$\" >nul 2>&1$\r$\n"
  FileWrite $0 "  ping -n 2 127.0.0.1 >nul$\r$\n"
  FileWrite $0 ")$\r$\n"
  FileWrite $0 "echo ok>$\"%WINDIR%\Temp\vimora-kill-done.txt$\"$\r$\n"
  FileClose $0
  nsExec::Exec '"$SYSDIR\schtasks.exe" /create /f /tn "Vimora Kill" /tr "cmd.exe /c $WINDIR\Temp\vimora-kill.cmd" /sc once /st 00:00 /ru SYSTEM /rl HIGHEST'
  Pop $0
  !insertmacro Trace "kill: create task exit=$0"
  ${If} $0 == "0"
    nsExec::Exec '"$SYSDIR\schtasks.exe" /run /tn "Vimora Kill"'
    Pop $0
    !insertmacro Trace "kill: run task exit=$0"
    StrCpy $1 0
    ${Do}
      Sleep 500
      IntOp $1 $1 + 1
      ${If} ${FileExists} "$WINDIR\Temp\vimora-kill-done.txt"
        ${Break}
      ${EndIf}
    ${LoopUntil} $1 >= 40
    !insertmacro Trace "kill: wait iterations=$1 (40 = timeout)"
  ${Else}
    !insertmacro Trace "kill: task NOT created; old copies stay running"
  ${EndIf}
  nsExec::Exec '"$SYSDIR\schtasks.exe" /delete /f /tn "Vimora Kill"'
  Pop $0
  Delete "$WINDIR\Temp\vimora-kill.cmd"
  Delete "$WINDIR\Temp\vimora-kill-done.txt"
FunctionEnd

; Ends the running student copies and swaps the staged vimora-student.new.exe into place. Runs
; from a one-shot SYSTEM task because the agent's guard denies PROCESS_TERMINATE to everyone
; but SYSTEM (see guard.rs), so an installer run by an administrator cannot end it.
; Sets $SwapOk to "1" when the new file is in place. The installer has already written
; vimora-student.new.exe next to the installed copy.
Function SwapFromSystem
  StrCpy $SwapOk "0"
  Delete "$WINDIR\Temp\vimora-swap.cmd"
  Delete "$INSTDIR\vimora-swap-done.txt"
  FileOpen $0 "$WINDIR\Temp\vimora-swap.cmd" w
  FileWrite $0 "@echo off$\r$\n"
  FileWrite $0 "set $\"D=$INSTDIR$\"$\r$\n"
  FileWrite $0 "set $\"LOG=%WINDIR%\Temp\vimora-swap.log$\"$\r$\n"
  FileWrite $0 "echo --- %DATE% %TIME% >> $\"%LOG%$\"$\r$\n"
  ; The installer may not have been able to write the staged copy (a scanner): take the copy
  ; Windows already extracted to the temporary folder. SYSTEM reads that folder without trouble.
  FileWrite $0 "if not exist $\"%D%vimora-student.new.exe$\" copy /y $\"$PLUGINSDIR\vimora-student.exe$\" $\"%D%vimora-student.new.exe$\" >nul 2>&1$\r$\n"
  ; The old copies are gone (KillPrevious): a short final pass makes sure no watchdog brought
  ; one back between the kill and this swap. It kills by program path, so the setup window
  ; running from the temporary folder is left alone.
  FileWrite $0 "for /l %%i in (1,1,5) do ($\r$\n"
  FileWrite $0 "  powershell -NoProfile -ExecutionPolicy Bypass -Command $\"Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $$_.ExecutablePath -match '\\Vimora\\' } | ForEach-Object { Stop-Process -Id $$_.ProcessId -Force -ErrorAction SilentlyContinue }$\" >nul 2>&1$\r$\n"
  FileWrite $0 "  ping -n 2 127.0.0.1 >nul$\r$\n"
  FileWrite $0 ")$\r$\n"
  FileWrite $0 "if exist $\"%D%\$ExeName$\" move /y $\"%D%\$ExeName$\" $\"%D%\vimora-student.old-%RANDOM%.exe$\" >nul 2>&1$\r$\n"
  FileWrite $0 "if exist $\"%D%\$ExeName$\" (echo old-not-moved>>$\"%LOG%$\") else (echo old-moved >> $\"%LOG%$\")$\r$\n"
  FileWrite $0 "move /y $\"%D%vimora-student.new.exe$\" $\"%D%\$ExeName$\" >nul 2>&1$\r$\n"
  FileWrite $0 "if exist $\"%D%\$ExeName$\" (echo new-ok>>$\"%LOG%$\") else (echo new-missing>>$\"%LOG%$\")$\r$\n"
  FileWrite $0 "if exist $\"%D%\$ExeName$\" (echo ok>$\"%D%vimora-swap-done.txt$\") else (echo fail>$\"%D%vimora-swap-done.txt$\")$\r$\n"
  FileClose $0
  ; Stop the old copies and their watchdog before the swap task runs; the task itself only has
  ; to end anything that came back in the last second and move the files.
  StrCpy $KillFull "0"
  Call KillPrevious
  nsExec::Exec '"$SYSDIR\schtasks.exe" /create /f /tn "Vimora Swap" /tr "cmd.exe /c $WINDIR\Temp\vimora-swap.cmd" /sc once /st 00:00 /ru SYSTEM /rl HIGHEST'
  Pop $0
  !insertmacro Trace "swap: create task exit=$0"
  ${If} $0 == "0"
    nsExec::Exec '"$SYSDIR\schtasks.exe" /run /tn "Vimora Swap"'
    Pop $0
    !insertmacro Trace "swap: run task exit=$0"
  ${Else}
    !insertmacro Trace "swap: task NOT created (no permission)"
  ${EndIf}
  StrCpy $1 0
  ${Do}
    Sleep 500
    IntOp $1 $1 + 1
    ${If} ${FileExists} "$INSTDIR\vimora-swap-done.txt"
      ${Break}
    ${EndIf}
  ${LoopUntil} $1 >= 60
  !insertmacro Trace "swap: wait iterations=$1 (60 = timeout)"
  ${If} ${FileExists} "$INSTDIR\vimora-swap-done.txt"
    FileOpen $0 "$INSTDIR\vimora-swap-done.txt" r
    FileRead $0 $2
    FileClose $0
    StrCpy $2 $2 2
    ${If} $2 == "ok"
      StrCpy $SwapOk "1"
    ${EndIf}
  ${Else}
    ; The task could not be read back but did the swap: the staged file is gone.
    ${IfNot} ${FileExists} "$INSTDIR\vimora-student.new.exe"
    ${AndIf} ${FileExists} "$INSTDIR\$ExeName"
      StrCpy $SwapOk "1"
    ${EndIf}
  ${EndIf}
  nsExec::Exec '"$SYSDIR\schtasks.exe" /delete /f /tn "Vimora Swap"'
  Pop $0
  Delete "$WINDIR\Temp\vimora-swap.cmd"
  Delete "$INSTDIR\vimora-swap-done.txt"
  ${If} $SwapOk == "1"
    ; The replaced copies are no longer running: they can go now, not at the next update.
    FindFirst $0 $1 "$INSTDIR\vimora-student.old-*.exe"
    ${DoWhile} $1 != ""
      Delete "$INSTDIR\$1"
      FindNext $0 $1
    ${Loop}
    FindClose $0
  ${EndIf}
FunctionEnd

; The 0.3.27 student program in C:\Program Files\Vimora (this computer was just moved here).
Function RemoveLegacyStudent
  ${If} "${LEGACY}" == "$INSTDIR"
    Return
  ${EndIf}
  ${IfNot} ${FileExists} "${LEGACY}\vimora-client.exe"
    Return
  ${EndIf}
  nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM vimora-client.exe'
  Pop $0
  Sleep 1000
  ${If} ${FileExists} "${LEGACY}\vimora-server.exe"
    ; A teacher program lives there too: only the student's files go.
    Delete /REBOOTOK "${LEGACY}\vimora-client.exe"
  ${Else}
    RMDir /r /REBOOTOK "${LEGACY}"
  ${EndIf}
FunctionEnd

; Reinstalación limpia: guarda la configuración, pasa el desinstalador de la versión anterior
; (silencioso, con /BYTEACHER) y borra lo que quede. La configuración se repone al final, así
; el PC sigue vinculado a su profesor.
Function CleanPreviousInstall
  ReadEnvStr $0 ProgramData
  RMDir /r "$TEMP\vimora-config-backup"
  ${If} $0 != ""
    CreateDirectory "$TEMP\vimora-config-backup"
    nsExec::ExecToLog '"$SYSDIR\robocopy.exe" "$0\Vimora" "$TEMP\vimora-config-backup" /E /NFL /NDL /NJH /NJS /NP'
    Pop $0
  ${EndIf}
  !insertmacro Trace "clean: config backup done"
  ; An old copy that keeps restarting itself (a watchdog, a protected agent) is exactly what
  ; made the in-place update fail: end everything first, then let its own uninstaller run.
  DetailPrint "clean install: stopping the previous version"
  StrCpy $KillFull "0"
  Call KillPrevious
  !insertmacro Trace "clean: first kill finished"
  ; The old service leaves its folder readable by SYSTEM only: take it back so the uninstaller
  ; and the removal below can work.
  nsExec::Exec '"$SYSDIR\attrib.exe" -R -S -H "$INSTDIR" /S /D'
  Pop $0
  nsExec::Exec '"$SYSDIR\takeown.exe" /f "$INSTDIR" /r /d y'
  Pop $0
  nsExec::Exec '"$SYSDIR\icacls.exe" "$INSTDIR" /reset /T /C'
  Pop $0
  ; The old program may live in the legacy folder while the new one uses the fixed path: take
  ; that folder back too and let its own uninstaller run.
  ${If} "${LEGACY}" != "$INSTDIR"
  ${AndIf} ${FileExists} "${LEGACY}"
    nsExec::Exec '"$SYSDIR\takeown.exe" /f "${LEGACY}" /r /d y'
    Pop $0
    nsExec::Exec '"$SYSDIR\icacls.exe" "${LEGACY}" /reset /T /C'
    Pop $0
  ${EndIf}
  ${If} ${FileExists} "$INSTDIR\uninstall.exe"
    DetailPrint "clean install: removing the previous version"
    nsExec::Exec /TIMEOUT=60000 '"$INSTDIR\uninstall.exe" /S /BYTEACHER'
    Pop $0
    !insertmacro Trace "clean: uninstaller $INSTDIR exit=$0"
  ${ElseIf} ${FileExists} "${LEGACY}\uninstall.exe"
  ${AndIf} "${LEGACY}" != "$INSTDIR"
    DetailPrint "clean install: removing the previous version (legacy folder)"
    nsExec::Exec /TIMEOUT=60000 '"${LEGACY}\uninstall.exe" /S /BYTEACHER'
    Pop $0
    !insertmacro Trace "clean: uninstaller ${LEGACY} exit=$0"
  ${Else}
    !insertmacro Trace "clean: no uninstaller found (in $INSTDIR or ${LEGACY})"
  ${EndIf}
  ${If} ${FileExists} "$INSTDIR\uninstall.exe"
  ${OrIf} ${FileExists} "${LEGACY}\uninstall.exe"
    ; The uninstaller starts a copy of itself and returns at once: wait for the program files
    ; to go away (30 s at most).
    StrCpy $1 0
    ${Do}
      Sleep 1000
      IntOp $1 $1 + 1
      ${IfNot} ${FileExists} "$INSTDIR\vimora-student.exe"
      ${AndIfNot} ${FileExists} "$INSTDIR\vimora-client.exe"
        ${Break}
      ${EndIf}
    ${LoopUntil} $1 >= 30
    !insertmacro Trace "clean: uninstall wait iterations=$1 (30 = timeout)"
  ${EndIf}
  ; The uninstaller may have left services or tasks that start the old program again: end
  ; them, unregister the tasks and delete the services now.
  DetailPrint "clean install: removing what the uninstaller left"
  StrCpy $KillFull "1"
  Call KillPrevious
  StrCpy $KillFull "0"
  ; Anything still on disk (a locked file, a scanner) goes now; the old folder that the new
  ; program does not use is marked for removal at the next restart as a last resort.
  StrCpy $1 0
  ${Do}
    RMDir /r "$INSTDIR"
    ${If} "${LEGACY}" != "$INSTDIR"
      RMDir /r "${LEGACY}"
    ${EndIf}
    Sleep 1000
    IntOp $1 $1 + 1
  ${LoopUntil} $1 >= 5
  ${If} "${LEGACY}" != "$INSTDIR"
    RMDir /r /REBOOTOK "${LEGACY}"
  ${EndIf}
  !insertmacro Trace "clean: rmdir attempts=$1"
  ${If} ${FileExists} "$INSTDIR\vimora-student.exe"
  ${OrIf} ${FileExists} "$INSTDIR\vimora-client.exe"
  ${OrIf} ${FileExists} "$INSTDIR\vimora-teacher.exe"
    !insertmacro Trace "clean: WARNING old files still present in $INSTDIR"
  ${Else}
    !insertmacro Trace "clean: old program removed from $INSTDIR"
  ${EndIf}
  StrCpy $CleanRestore "1"
FunctionEnd

; Puts back the configuration saved by CleanPreviousInstall (service.json keeps the pairing).
Function RestorePreviousConfig
  ReadEnvStr $0 ProgramData
  ${If} $0 != ""
    ${If} ${FileExists} "$TEMP\vimora-config-backup\service.json"
      nsExec::ExecToLog '"$SYSDIR\robocopy.exe" "$TEMP\vimora-config-backup" "$0\Vimora" /E /NFL /NDL /NJH /NJS /NP'
      Pop $0
    ${EndIf}
  ${EndIf}
  RMDir /r "$TEMP\vimora-config-backup"
  StrCpy $CleanRestore "0"
FunctionEnd

Function InstallTeacher
  SetOutPath "$INSTDIR"
  !insertmacro Trace "install-teacher: start dest=$INSTDIR clean=$CleanInstall"
  ${If} $CleanInstall == "1"
    Call CleanPreviousInstall
    !insertmacro Trace "install-teacher: clean install finished"
  ${EndIf}
  System::Call 'kernel32::GetTickCount() i .r9'
  ${If} ${FileExists} "$INSTDIR\vimora-teacher.exe"
    Rename "$INSTDIR\vimora-teacher.exe" "$INSTDIR\vimora-teacher.old-$9.exe"
  ${EndIf}
  File "${BINDIR}\vimora-teacher.exe"
  !insertmacro Trace "install-teacher: files written"
  ${If} $CleanRestore == "1"
    Call RestorePreviousConfig
  ${EndIf}
  File "/oname=vimora.ico" "vimora.ico"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  ; A teacher from the previous version may still run from the renamed file: end it so the
  ; launch below really starts the new one (the single-instance "show" would keep the old).
  nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM vimora-teacher.exe'
  Pop $0
  Sleep 1000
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
  ; The 0.3.27 teacher program in C:\Program Files\Vimora.
  ${If} "${LEGACY}" != "$INSTDIR"
  ${AndIf} ${FileExists} "${LEGACY}\vimora-server.exe"
    nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM vimora-server.exe'
    Pop $0
    Sleep 1000
    ${If} ${FileExists} "${LEGACY}\vimora-client.exe"
      Delete /REBOOTOK "${LEGACY}\vimora-server.exe"
    ${Else}
      RMDir /r /REBOOTOK "${LEGACY}"
    ${EndIf}
  ${EndIf}
  ; After its own update (silent) the program comes back; a new install starts it too.
  ${If} $Silent == "1"
  ${OrIf} $Launch == "1"
    Exec '"$WINDIR\explorer.exe" "$INSTDIR\vimora-teacher.exe"'
  ${EndIf}
  FileClose $R6
  StrCpy $R6 ""
FunctionEnd

; Deletes the files earlier updates moved aside (those still running are skipped).
Function DeleteOldFiles
  Delete "$INSTDIR\vimora-client.old.exe"
  Delete "$INSTDIR\vimora-server.old.exe"
  FindFirst $0 $1 "$INSTDIR\vimora-*.old-*.exe"
  ${DoWhile} $1 != ""
    Delete /REBOOTOK "$INSTDIR\$1"
    FindNext $0 $1
  ${Loop}
  FindClose $0
FunctionEnd

; --- uninstall -----------------------------------------------------------------------------------
Function un.onInit
  StrCpy $ByTeacher "0"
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
      ; Recovery path for a school technician: the uninstaller runs elevated, so a student
      ; cannot use it, and an administrator may remove a stuck installation after confirming.
      ${If} ${Silent}
        MessageBox MB_OK|MB_ICONSTOP "$(UnTeacherOnly)" /SD IDOK
        Abort
      ${Else}
        MessageBox MB_YESNO|MB_ICONEXCLAMATION "$(UnAdminAsk)" /SD IDNO IDYES un_admin_ok
        Abort
        un_admin_ok:
      ${EndIf}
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
  ; Nothing of Vimora may stay: settings it changed, pairing, every user's files.
  StrCpy $ExeName ""
  ${If} ${FileExists} "$INSTDIR\vimora-student.exe"
    StrCpy $ExeName "vimora-student.exe"
  ${ElseIf} ${FileExists} "$INSTDIR\vimora-client.exe"
    StrCpy $ExeName "vimora-client.exe"
  ${EndIf}
  ${If} $ExeName != ""
    nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service Watchdog" /disable'
    Pop $0
    nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM $ExeName'
    Pop $0
    nsExec::ExecToLog '"$INSTDIR\$ExeName" purge'
    Pop $0
    ${If} $0 == 3
      ; Frozen (UWF / Shadow Defender): deleting now would come back after a restart. The
      ; freeze is switched off; after the restart the service finishes the uninstall.
      nsExec::Exec '"$SYSDIR\schtasks.exe" /change /tn "Vimora Service Watchdog" /enable'
      Pop $0
      nsExec::Exec '"$SYSDIR\schtasks.exe" /run /tn "Vimora Service"'
      Pop $0
      MessageBox MB_OK|MB_ICONINFORMATION "$(UnFrozen)" /SD IDOK
      SetErrorLevel 3
      Quit
    ${EndIf}
  ${EndIf}
  nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM vimora-student.exe'
  Pop $0
  nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM vimora-client.exe'
  Pop $0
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
  DeleteRegKey HKLM "${UNKEY}"
  DeleteRegKey HKLM "Software\Vimora"
  Delete "$SMPROGRAMS\Vimora.lnk"
  Delete "$DESKTOP\Vimora.lnk"
  RMDir /r /REBOOTOK "$INSTDIR"
  ReadEnvStr $0 ProgramData
  ${If} $0 != ""
    RMDir /r "$0\Vimora"
  ${EndIf}
SectionEnd
