# Quita por completo una instalacion vieja de Vimora (0.3.7 ... 0.3.75) para poder
# instalar 0.3.76 limpiamente. Ejecutar como Administrador:
#   powershell -ExecutionPolicy Bypass -File .\limpiar-vimora.ps1
# OJO: borra la configuracion y el emparejamiento con el profesor.
# Si el PC tiene congelacion (Deep Freeze, UWF), DESCONGELALO antes o todo volvera al reiniciar.
$ErrorActionPreference = 'SilentlyContinue'

Write-Host "== 1/5 Parando tareas y servicios de Vimora =="
$tareas = 'Vimora Student','Vimora Service','Vimora Service Watchdog','Vimora Updater','Vimora Updater Boot','Vimora Remove','Vimora Agent','Vimora Console','Vimora Swap'
foreach ($t in $tareas) { schtasks /end /tn $t | Out-Null; schtasks /delete /tn $t /f | Out-Null }
try {
  Get-ScheduledTask | Where-Object { $_.TaskName -match 'Vimora' -or $_.TaskPath -match 'Vimora' } |
    ForEach-Object { Stop-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath; Unregister-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath -Confirm:$false }
} catch {}
Get-Service | Where-Object { $_.Name -like '*imora*' } | ForEach-Object { Stop-Service $_.Name -Force }

Write-Host "== 2/5 Cerrando procesos (incluidos los protegidos) =="
foreach ($p in 'vimora-student','vimora-client','vimora-server','vimora-teacher','vimora-console','vimora-guard') {
  taskkill /F /T /IM "$p.exe" | Out-Null
}
$bat = Join-Path $env:TEMP 'vimora-kill.cmd'
@'
taskkill /F /T /IM vimora-student.exe >nul 2>&1
taskkill /F /T /IM vimora-client.exe >nul 2>&1
taskkill /F /T /IM vimora-server.exe >nul 2>&1
taskkill /F /T /IM vimora-teacher.exe >nul 2>&1
'@ | Set-Content -Encoding ASCII $bat
schtasks /create /f /tn "Vimora Kill" /tr "cmd.exe /c $bat" /sc once /st 00:00 /ru SYSTEM | Out-Null
schtasks /run /tn "Vimora Kill" | Out-Null
Start-Sleep -Seconds 4
schtasks /delete /f /tn "Vimora Kill" | Out-Null
Remove-Item $bat -Force
Start-Sleep -Seconds 1

Write-Host "== 3/5 Borrando carpetas =="
foreach ($d in 'C:\Program Files\Vimora','C:\Program Files (x86)\Vimora',(Join-Path $env:ProgramData 'Vimora')) {
  if (Test-Path $d) {
    takeown /f $d /r /d y | Out-Null
    icacls $d /reset /t /c | Out-Null
    Remove-Item $d -Recurse -Force
    if (Test-Path $d) { Write-Host "  No se pudo borrar $d (prueba en Modo seguro)" }
  }
}

Write-Host "== 4/5 Borrando registro =="
Remove-Item 'HKLM:\SOFTWARE\Vimora' -Recurse -Force
Remove-Item 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Vimora' -Recurse -Force
Remove-Item 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Vimora' -Recurse -Force
foreach ($k in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run') {
  foreach ($v in 'VimoraStudent','VimoraAgent','VimoraConsole','VimoraTeacher') {
    Remove-ItemProperty -Path $k -Name $v -Force
  }
}

Write-Host "== 5/5 Borrando reglas de firewall =="
foreach ($r in 'Vimora Student','Vimora Teacher','Vimora Console','Vimora Agent') {
  netsh advfirewall firewall delete rule name="$r" | Out-Null
}

Write-Host ""
Write-Host "Listo. Reinicia el PC y ejecuta vimora-0.3.76-windows-x64-setup.exe como Administrador."
Write-Host "Si quedan archivos en C:\Program Files (x86)\Vimora, repite esto en Modo seguro."
