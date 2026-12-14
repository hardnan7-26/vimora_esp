# Vimora 0.3.87 — corrección de desinstalación y escritorio remoto

## Candidata local (no publicada)

- **Instalador:** `dist/vimora-0.3.87-windows-x64-setup.exe`
- **SHA-256:** `25b21db37f76638561ad0106187d2828dde4f2378e1c020ffc7a62cb346afe57`
- **Binario de alumno para actualización directa:** `dist/vimora-student-0.3.87-win-x64.bin`
- **SHA-256:** `11daf85326c423912154c9db542c10b1e4081e2359c68e69c3dd1ddb70d25da2`
- **Firma:** `dist/SHA256SUMS.sig` (verificada contra la clave pública del programa).

La candidata se compiló para Windows y la suite local pasó: 37 pruebas del alumno y 16 del
profesor. No se pudo ejecutar el instalador en Windows real en este entorno.

## Novedad de 0.3.87

La traza de 0.3.86 demostró que los archivos se reemplazaban bien, pero `setup` devolvía error y el instalador restauraba la versión anterior. Ahora el instalador captura la salida exacta de `setup` en `install-trace.log`, y los registros no críticos (vigilante, tareas de actualización, firewall, carpeta Files) ya no hacen fallar toda la instalación: se registran como avisos y se corrigen al ejecutarse el servicio.

## Qué se corrigió

1. **La versión vieja que volvía después de desinstalar.** La instalación 0.3.1x usaba
   `C:\Program Files\Vimora` con `vimora-client.exe` y `vimora-server.exe`. El instalador y el
   desinstalador anteriores podían borrar solo una mitad; la otra arrancaba de nuevo y reinstalaba
   Vimora. Ahora:
   - el instalador quita **ambos** alias antiguos aunque la actualización sea en el mismo directorio;
   - el desinstalador borra las dos carpetas (`Program Files\Vimora` y `Program Files (x86)\Vimora`),
     repara la ACL como SYSTEM antes de borrar y elimina las claves Run y tareas Vimora conocidas,
     incluidas las antiguas `VimoraClient` y `VimoraServer`;
   - la limpieza explícita del asistente ya no puede terminar dejando una copia heredada viva.

2. **Bloqueo de escritura por la protección del alumno.** El servicio protegía la carpeta con
   propietario SYSTEM y solo lectura para Administradores. El instalador nuevo pide al ayudante
   SYSTEM que detenga los procesos, restaure la ACL y luego sustituya los archivos; si no puede,
   se cancela con error visible en vez de dejar una instalación a medias.

3. **Escritorio remoto.** Se endureció la captura GDI (comprobación de todos los identificadores y
   del tamaño de la imagen) y el visor conserva la ventana si el equipo desaparece un instante de
   la lista durante la actualización; solo se cierra con una desconexión real. El fallo de control
   remoto también puede venir de un alumno 0.3.1x antiguo que sigue vivo: por eso hay que instalar
   0.3.87 en **el equipo del profesor y en el del alumno**, con la opción de limpieza si aparece.

## Prueba recomendada en el PC afectado

1. Ejecuta el instalador 0.3.87 como administrador y elige la opción de **reinstalación limpia**
   (o ejecuta el instalador con `/CLEAN`). Esto detiene el servicio antiguo, repara permisos y quita
   las dos carpetas.
2. Comprueba que no queden procesos `vimora*` ni tareas:
   ```bat
   schtasks /query | findstr /I Vimora
   dir "C:\Program Files\Vimora"
   dir "C:\Program Files (x86)\Vimora"
   ```
   No debe quedar `vimora-client.exe` ni `vimora-server.exe` antiguo.
3. Instala de nuevo 0.3.87 en el alumno y prueba **Boshqarish / Escritorio remoto**. Si el visor se
   vuelve a cerrar, anota en qué PC se cierra (profesor o alumno) y guarda
   `%ProgramData%\Vimora\updates\install-trace.log` y el registro del alumno.
4. Para probar la desinstalación real:
   ```bat
   "C:\Program Files (x86)\Vimora\uninstall.exe" /S /BYTEACHER
   ```
   Reinicia y confirma que no vuelven las carpetas ni los procesos.

No publicar esta candidata hasta completar al menos una instalación limpia, un reinicio y una
desinstalación real en Windows.
