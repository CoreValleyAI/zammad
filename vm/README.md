# Zammad VM

Ubuntu 24.04 (cloud image) in VMware Workstation on the lab Windows VM (`win-vm`), folder `C:\zammad`.
4 GB RAM, 2 vCPU, 40 GB growing disk, 192.168.252.10 on Workstation's NAT network (VMnet8).
Zammad listens on port 8081 of the VM. Windows forwards 192.168.20.202:8081 to it for lab VPN clients (172.16.3.0/24) only; `open-to-vpn.ps1` sets that up and says how to undo it.

| Do | Command |
|---|---|
| Open it on the Windows desktop | http://192.168.252.10:8081 |
| Open it from anywhere on the lab VPN | http://192.168.20.202:8081 |
| Open it as localhost (needed to connect Microsoft 365) | `ssh -N -L 8082:127.0.0.1:8081 cv-zammad`, then http://localhost:8082 |
| Shell | `ssh cv-zammad` (Zammad is in `/opt/zammad`) |
| Start the VM | on Windows: `schtasks /run /tn "Core Valley Zammad VM"` |
| Stop the VM | on Windows: `"C:\Program Files\VMware\VMware Workstation\vmrun.exe" -T ws stop C:\zammad\zammad.vmx soft` |
| Boot log | `C:\zammad\console.log` |

The VM doesn't start on its own after a Windows restart. Containers start with the VM.

The start task runs in Administrator's desktop session, so Administrator must be signed in to Windows (a disconnected RDP session counts). A VM started from another session shows as powered off in Workstation.

Login is `ubuntu` with the SSH key. For the Workstation screen, set a password first: `ssh -t cv-zammad sudo passwd ubuntu`. SSH stays key-only.

## Backups

Every night at 03:00, kept 10 days, in the `zammad-docker-compose_zammad-backup` Docker volume. `ssh cv-zammad 'bash -s' < vm/restore-test.sh` makes a fresh backup, restores it into throwaway containers and compares it with the live data (last passed 24 Dec 2026).

## Outage alert

`cv-heartbeat.timer` runs `heartbeat.sh` every 5 minutes: web page, Zammad's own health check (mail channels included), backup under 26 hours old, disk under 85%. It signals the address in `/etc/zammad-heartbeat.url` (a healthchecks.io ping URL); the service alerts when signals stop or a check fails. Log: `journalctl -u cv-heartbeat`.

## Email

Channels > Microsoft 365 Graph Email. Connect it at http://localhost:8082: the callback URL comes from Zammad's saved address, and Microsoft accepts plain http only for localhost.

## Rebuild

1. Download `noble-server-cloudimg-amd64.vmdk` from https://cloud-images.ubuntu.com/noble/current/ to `C:\zammad` and check it against `SHA256SUMS`.
2. `./build-seed.sh ~/.ssh/corevalley_zammad_vm.pub seed.iso`, then copy `seed.iso` and `zammad.vmx` to `C:\zammad`.
3. Run `create.ps1` on Windows (`network/windows-vm/scripts/vm-run.sh`), then start the VM. First boot installs Docker.
4. Copy this repo to `/opt/zammad` and follow the main README, then install `cv-heartbeat.service` and `.timer` into `/etc/systemd/system` and enable the timer. Create the admin at http://localhost:8082 through SSH first, then set `NGINX_EXPOSE_PORT=8081` in `.env` and run `docker compose up -d --no-deps zammad-nginx`.
