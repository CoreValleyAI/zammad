# Creates the Zammad VM in C:\zammad from the verified Ubuntu cloud image. zammad.vmx and seed.iso must already be there.
$ErrorActionPreference = 'Stop'
$ws = 'C:\Program Files\VMware\VMware Workstation'; $d = 'C:\zammad'
Set-Location $d
if (Test-Path zammad.vmdk) { throw 'zammad.vmdk already exists; not overwriting it' }
function run($exe) { & $exe @args 2>&1 | Where-Object { $_ -notmatch '% done' } ; if ($LASTEXITCODE) { throw "$exe exit $LASTEXITCODE" } }
run "$ws\vmware-vdiskmanager.exe" -r noble-server-cloudimg-amd64.vmdk -t 0 zammad.vmdk
run "$ws\vmware-vdiskmanager.exe" -x 40GB zammad.vmdk
# Runs in the signed-in Administrator's desktop session: Workstation's window shows a VM started in another session as powered off.
# No trigger: started on demand.
$a = New-ScheduledTaskAction -Execute "$ws\vmrun.exe" -Argument "-T ws start $d\zammad.vmx gui" -WorkingDirectory $d
$p = New-ScheduledTaskPrincipal -UserId Administrator -LogonType Interactive -RunLevel Highest
$s = New-ScheduledTaskSettingsSet -ExecutionTimeLimit 0
Register-ScheduledTask -TaskName 'Core Valley Zammad VM' -Action $a -Principal $p -Settings $s -Force | Out-Null
Get-ChildItem $d | ForEach-Object { "{0,-40} {1,8:N1} MB" -f $_.Name, ($_.Length/1MB) }
