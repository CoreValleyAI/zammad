#!/usr/bin/env bash
# Takes a backup and restores it into sealed-off throwaway containers, then compares it with the live data.
# Run from the laptop: ssh cv-zammad "bash -s" < vm/restore-test.sh
set -eu; cd /opt/zammad/zammad-docker-compose
V=zammad-docker-compose_zammad-backup; IMG=ghcr.io/zammad/zammad:7.3.1-0044; T=cv-restore-test
Q="select 'tickets '||count(*) from tickets union all select 'articles '||count(*) from ticket_articles union all select 'users '||count(*) from users union all select 'groups '||count(*) from groups union all select 'triggers '||count(*) from triggers union all select 'files '||count(*) from stores union all select 'tables '||count(*) from information_schema.tables where table_schema='public'"
clean(){ docker rm -f $T-run $T-pg $T-redis $T-mc >/dev/null 2>&1 || true; docker network rm $T >/dev/null 2>&1 || true; docker volume rm $T-in >/dev/null 2>&1 || true; }
clean; trap clean EXIT
docker compose run --rm --no-deps -T --env BACKUP_ONCE=true zammad-backup </dev/null 2>&1 | grep -E "backup|Error"
docker compose exec -T zammad-postgresql psql -U zammad -d zammad_production -Atc "$Q" </dev/null > /tmp/live.txt
docker network create --internal $T >/dev/null; docker volume create $T-in >/dev/null   # --internal: can't reach the live containers or the internet
docker run --rm -u root -v $V:/from:ro -v $T-in:/to --entrypoint sh $IMG -c 'mkdir -p /to/restore; cp $(ls -t /from/*_zammad_db.psql.gz | head -1) $(ls -t /from/*_zammad_files.tar.gz | head -1) /to/restore/; chown -R zammad:zammad /to; ls -la /to/restore | tail -2' 2>&1
docker run -d --name $T-pg --network $T -e POSTGRES_USER=zammad -e POSTGRES_PASSWORD=throwaway -e POSTGRES_DB=zammad_production postgres:17.12-alpine >/dev/null
docker run -d --name $T-redis --network $T redis:8.12.2-alpine >/dev/null; docker run -d --name $T-mc --network $T memcached:1.6.47-alpine >/dev/null
timeout 80 docker run --rm --name $T-run --network $T -v $T-in:/var/tmp/zammad -e POSTGRESQL_HOST=$T-pg -e POSTGRESQL_PORT=5432 -e POSTGRESQL_USER=zammad -e POSTGRESQL_PASS=throwaway -e POSTGRESQL_DB=zammad_production -e REDIS_URL=redis://$T-redis:6379 -e MEMCACHE_SERVERS=$T-mc:11211 $IMG zammad-backup > /tmp/restore.log 2>&1 && echo "restore exit 0" || echo "restore exit $?"
grep -E "Restor|Error|error" /tmp/restore.log | cut -c1-160 | tail -5
docker exec $T-pg psql -U zammad -d zammad_production -Atc "$Q" > /tmp/restored.txt
diff /tmp/live.txt /tmp/restored.txt && echo "MATCH: restored copy equals live"; paste -sd, /tmp/live.txt
