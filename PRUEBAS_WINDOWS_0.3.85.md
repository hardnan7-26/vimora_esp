# Vimora 0.3.85 — revisión y plan de pruebas en Windows

## Estado de la candidata

- **Versión:** 0.3.85.
- **Uso:** instalación y prueba local; todavía no es una release publicada.
- **Instalador:** `dist/vimora-0.3.85-windows-x64-setup.exe`.
- **SHA-256 del instalador:** `55f73aa3694dc06bed62642f2958ddd880e6b8103f4d8c959e4d283bae1e59ba`.
- **Binario firmado para actualización directa:** `dist/vimora-student-0.3.85-win-x64.bin`.
- **SHA-256 del binario:** `f45d282e439d0815b6d3e1550ea3470711ad8aa06a7c51ed33f87d62b349c374`.
- **Sumas y firma:** `dist/SHA256SUMS` y `dist/SHA256SUMS.sig`.

Comprobación en Windows (PowerShell):

```powershell
Get-FileHash .\vimora-0.3.85-windows-x64-setup.exe -Algorithm SHA256
```

El hash debe coincidir exactamente con el indicado arriba.

## Qué se revisó antes de esta prueba

- Instalación normal de profesor y alumno.
- Actualización conservando configuración y vinculación.
- Migración desde la carpeta antigua `C:\Program Files\Vimora`.
- Detención de procesos antiguos mediante una tarea SYSTEM.
- Sustitución del ejecutable y restauración si `setup` falla.
- Registro de tareas, inicio de sesión, firewall y actualizador del alumno.
- Desinstalación del profesor y desinstalación del alumno con autorización del profesor.
- Idioma español y argumentos del asistente.
- Códigos de error y archivos de diagnóstico.
- Que los cambios no alteraran el protocolo, el visor ni el escritorio remoto.

Validación realizada en el entorno de desarrollo: formato, `clippy`, pruebas del workspace,
compilación cruzada Windows de profesor y alumno, compilación NSIS, sumas y firma. Wine no pudo
ejecutar el instalador NSIS de 32 bits porque al entorno le falta Wine32. **Las tareas SYSTEM,
Defender, el modo congelado y el aula real todavía deben validarse en Windows físico.**

## Preparación

1. Usar preferiblemente dos equipos Windows en la misma red: uno como profesor y otro como alumno.
2. Tener una cuenta de administrador y una copia de seguridad o punto de restauración.
3. Anotar qué versión tiene cada equipo y si está congelado (UWF/Shadow Defender).
4. Cerrar copias portátiles de Vimora abiertas desde Descargas o el Escritorio.
5. No ejecutar dos instaladores a la vez.
6. No desactivar Defender como primer paso: si bloquea algo, guardar el aviso y los registros.
7. En una actualización normal, **dejar desmarcada** la opción `Borrar todos los datos y reinstalar`.
   Esa opción elimina la vinculación y la configuración de los usuarios.

## P0 — Pruebas imprescindibles

### 1. Instalar o actualizar el profesor

- [ ] Abrir el instalador y elegir **Español**.
- [ ] Elegir **Profesor**, sin marcar borrado limpio.
- [ ] Confirmar que termina con `Listo`, sin código de error.
- [ ] Comprobar que existe `C:\Program Files (x86)\Vimora\vimora-teacher.exe`.
- [ ] Abrir el programa y comprobar que la interfaz está en español.
- [ ] Abrir, cerrar con la X, volver a abrir desde la bandeja y comprobar que responde.
- [ ] Si era una actualización, comprobar que se conservan las aulas, equipos y ajustes.

PowerShell de comprobación:

```powershell
Get-Process vimora-teacher -ErrorAction SilentlyContinue
Get-NetFirewallRule -ErrorAction SilentlyContinue |
  Where-Object DisplayName -Match 'Vimora'
```

**Resultado:** ____________________  **Incidencia:** ____________________

### 2. Instalar o actualizar el alumno

- [ ] Elegir **Español → Alumno**, sin marcar borrado limpio.
- [ ] Confirmar que termina con `Listo`.
- [ ] Comprobar que existe `C:\Program Files (x86)\Vimora\vimora-student.exe`.
  En un equipo antiguo congelado puede actualizarse temporalmente como
  `C:\Program Files\Vimora\vimora-client.exe`.
- [ ] Comprobar que no siguen ejecutándose dos agentes de carpetas distintas.
- [ ] Comprobar las tareas y el firewall con los comandos siguientes.
- [ ] Si era una actualización, comprobar que el equipo sigue vinculado al profesor.

```powershell
Get-ScheduledTask -TaskName 'Vimora*' -ErrorAction SilentlyContinue |
  Select-Object TaskName, State
Get-CimInstance Win32_Process |
  Where-Object ExecutablePath -Match '\\Vimora\\' |
  Select-Object ProcessId, Name, ExecutablePath
Get-NetFirewallRule -ErrorAction SilentlyContinue |
  Where-Object DisplayName -Match 'Vimora'
```

Las tareas principales esperadas son `Vimora Service`, `Vimora Service Watchdog`,
`Vimora Student` y las tareas del actualizador. No deben quedar tareas `Vimora Kill ...` o
`Vimora Swap ...` abandonadas al terminar.

**Resultado:** ____________________  **Incidencia:** ____________________

### 3. Descubrimiento y funciones del aula

Con profesor y alumno encendidos en la misma red:

- [ ] El alumno aparece en el profesor y permanece conectado al menos cinco minutos.
- [ ] El nombre y el estado se actualizan correctamente.
- [ ] La vista de pantalla funciona.
- [ ] El control remoto de ratón y teclado funciona.
- [ ] Bloquear y desbloquear la pantalla funciona.
- [ ] Enviar y recibir un mensaje funciona.
- [ ] Enviar un archivo funciona y llega a la carpeta `Files` de la instalación del alumno.
- [ ] Reiniciar el alumno y comprobar que el servicio y el agente vuelven solos.
- [ ] Tras el reinicio, el profesor vuelve a ver al alumno sin reinstalar.

**Resultado:** ____________________  **Incidencia:** ____________________

### 4. Desinstalar el equipo de prueba

Profesor:

```bat
"C:\Program Files (x86)\Vimora\uninstall.exe" /S
```

Alumno, desde una consola de administrador en el PC de prueba:

```bat
"C:\Program Files (x86)\Vimora\uninstall.exe" /S /BYTEACHER
```

- [ ] El profesor se puede desinstalar sin `/BYTEACHER`.
- [ ] El alumno exige `/BYTEACHER` o la orden del profesor.
- [ ] Después de desinstalar no quedan procesos ni tareas Vimora.
- [ ] Se eliminan las reglas de firewall, accesos directos y valores de inicio.
- [ ] Si el equipo estaba congelado, se reinicia cuando lo indique y se comprueba de nuevo.

Si el alumno antiguo estaba en `C:\Program Files\Vimora`, usar el `uninstall.exe` de esa carpeta.

**Resultado:** ____________________  **Incidencia:** ____________________

## P1 — Pruebas adicionales si hay tiempo

### Actualizar desde 0.3.1x

- [ ] Anotar antes la carpeta, procesos y tareas del cliente antiguo.
- [ ] Instalar 0.3.85 sin borrado limpio.
- [ ] En equipo normal, comprobar que migra a `C:\Program Files (x86)\Vimora` y desaparece el agente antiguo.
- [ ] En equipo congelado, comprobar que actualiza en el sitio y no pierde la configuración al reiniciar.
- [ ] Comprobar de nuevo descubrimiento, pantalla y control remoto.

### Actualización fallida y reintento

- [ ] Intentar abrir dos instaladores: el segundo debe avisar y salir con código 25.
- [ ] Si el reemplazo o el alta del servicio falla, el asistente debe mostrar error, nunca `Listo`.
- [ ] Comprobar que la versión anterior sigue pudiendo arrancar y que sus tareas no quedan deshabilitadas.
- [ ] Pulsar `Reintentar` después de resolver la causa.

### Borrado limpio — solo en un equipo desechable

- [ ] Marcar `Borrar todos los datos y reinstalar` y leer la confirmación.
- [ ] Verificar que sí elimina la vinculación y los datos por usuario.
- [ ] No usar esta prueba en un equipo cuya configuración se necesite conservar.

## Si algo falla: recoger diagnóstico

No reinstalar varias veces antes de copiar los registros. En PowerShell de administrador:

```powershell
$out = Join-Path $env:USERPROFILE 'Desktop\vimora-diagnostico-0385'
New-Item -ItemType Directory -Force $out | Out-Null
$paths = @(
  "$env:ProgramData\Vimora\updates\install-trace.log",
  "$env:ProgramData\Vimora\updates\install-step.txt",
  "$env:ProgramData\Vimora\updates\install-result.txt",
  "$env:ProgramData\Vimora\service.log",
  "$env:WINDIR\Temp\vimora-kill.log",
  "$env:WINDIR\Temp\vimora-swap.log"
)
foreach ($p in $paths) { if (Test-Path $p) { Copy-Item $p $out -Force } }
Get-ScheduledTask -TaskName 'Vimora*' -ErrorAction SilentlyContinue |
  Select-Object TaskName, State | Format-Table -AutoSize |
  Out-File (Join-Path $out 'tareas.txt')
Get-CimInstance Win32_Process |
  Where-Object ExecutablePath -Match '\\Vimora\\' |
  Select-Object ProcessId, Name, ExecutablePath | Format-List |
  Out-File (Join-Path $out 'procesos.txt')
Compress-Archive -Path "$out\*" -DestinationPath "$out.zip" -Force
```

Adjuntar también una foto del mensaje de Defender si aparece. No hace falta copiar `service.json`
ni otros archivos de vinculación.

### Códigos principales

| Código | Significado |
|---|---|
| 20 | El instalador no pudo iniciarse desde el asistente. |
| 21 | No se pudo leer el estado del instalador. |
| 22 | Falló la escritura/sustitución o el instalador devolvió un código reservado. |
| 23 | El ejecutable se escribió, pero `setup` no pudo registrar todo correctamente. |
| 24 | No se pudo detener la versión anterior o falló la limpieza explícita. |
| 25 | Ya hay otro instalador de Vimora en ejecución. |
| 27 | La desinstalación no pudo detener o limpiar el alumno y se canceló. |

## Criterio para publicar

Publicar solo cuando hayan pasado P0 en profesor y alumno, incluida una actualización real, un
reinicio y una desinstalación de prueba. Si queda un fallo, conservar los registros y no sustituir
la última release funcional por esta candidata.
