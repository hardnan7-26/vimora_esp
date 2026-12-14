# Vimora 0.3.86 — corrección de desinstalación y escritorio remoto

## Candidata local (no publicada)

- **Instalador:** `dist/vimora-0.3.86-windows-x64-setup.exe`
- **SHA-256:** `3502503a6a74910b4f0c3573e8d8974482094519a743524ee2198c502e0750d5`
- **Binario de alumno para actualización directa:** `dist/vimora-student-0.3.86-win-x64.bin`
- **SHA-256:** `8cfcf0e8737e469d2bc7953f0ac5e7123059dc3a7024a7822bd56ff35e89fd3b`
- **Firma:** `dist/SHA256SUMS.sig` (verificada contra la clave pública del programa).

La candidata se compiló para Windows y la suite local pasó: 37 pruebas del alumno y 16 del
profesor. No se pudo ejecutar el instalador en Windows real en este entorno.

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
   0.3.86 en **el equipo del profesor y en el del alumno**, con la opción de limpieza si aparece.

## Prueba recomendada en el PC afectado

1. Ejecuta el instalador 0.3.86 como administrador y elige la opción de **reinstalación limpia**
   (o ejecuta el instalador con `/CLEAN`). Esto detiene el servicio antiguo, repara permisos y quita
   las dos carpetas.
2. Comprueba que no queden procesos `vimora*` ni tareas:
   ```bat
   schtasks /query | findstr /I Vimora
   dir "C:\Program Files\Vimora"
   dir "C:\Program Files (x86)\Vimora"
   ```
   No debe quedar `vimora-client.exe` ni `vimora-server.exe` antiguo.
3. Instala de nuevo 0.3.86 en el alumno y prueba **Boshqarish / Escritorio remoto**. Si el visor se
   vuelve a cerrar, anota en qué PC se cierra (profesor o alumno) y guarda
   `%ProgramData%\Vimora\updates\install-trace.log` y el registro del alumno.
4. Para probar la desinstalación real:
   ```bat
   "C:\Program Files (x86)\Vimora\uninstall.exe" /S /BYTEACHER
   ```
   Reinicia y confirma que no vuelven las carpetas ni los procesos.

No publicar esta candidata hasta completar al menos una instalación limpia, un reinicio y una
desinstalación real en Windows.
