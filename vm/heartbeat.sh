#!/usr/bin/env bash
# Tells an outside monitor that Zammad is well, every 5 minutes (cv-heartbeat.timer). If the signals stop, the monitor alerts.
# Sends only the names of failed checks, never ticket or customer data.
set -uo pipefail
url=$(cat /etc/zammad-heartbeat.url 2>/dev/null) || true
backups=/var/lib/docker/volumes/zammad-docker-compose_zammad-backup/_data
cd /opt/zammad/zammad-docker-compose
bad=()
curl -fsS -o /dev/null --max-time 15 http://127.0.0.1:8081/ || bad+=(web)
token=$(docker compose exec -T zammad-postgresql psql -U zammad -d zammad_production -Atc "select state_current from settings where name='monitoring_token'" </dev/null | sed -n "s/^value: *//p" | tr -d "'\"")
health=$(curl -fsS --max-time 20 "http://127.0.0.1:8081/api/v1/monitoring/health_check?token=$token") || health=
[[ $health == *'"healthy":true'* ]] || { bad+=(zammad-health); echo "health: $health"; }   # includes the mail channels; details stay in the journal
[[ -n $(find "$backups" -maxdepth 1 -name '*_zammad_db.psql.gz' -size +10k -mmin -1560 -print -quit) ]] || bad+=(backup-older-than-26h)
(( $(df --output=pcent / | tr -dc 0-9) < 85 )) || bad+=(disk)
echo "result: ${bad[*]:-ok}"
[[ -n $url ]] || { echo "no monitor address in /etc/zammad-heartbeat.url yet"; exit 0; }
if (( ${#bad[@]} )); then curl -fsS -o /dev/null --max-time 15 --retry 2 --data "${bad[*]}" "$url/fail"; else curl -fsS -o /dev/null --max-time 15 --retry 2 "$url"; fi
