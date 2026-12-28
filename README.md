# Core Valley Zammad

The Core Valley helpdesk: the official Zammad Docker setup plus our theme, email
design and baseline configuration. Runs on a Linux server with Docker.

| Path | What it is |
|---|---|
| `zammad-docker-compose/` | Official [zammad-docker-compose](https://github.com/zammad/zammad-docker-compose), as a submodule pinned to v17.7.1. Not edited. |
| `compose/docker-compose.override.yml` | Mounts the theme and icons into Zammad's nginx, and caps the container logs. |
| `compose/.env.example` | Settings for `zammad-docker-compose/.env` (Zammad 7.3.1, local port, time zone, and the override above). |
| `theme/` | Core Valley black theme, the script that makes dark the default, tab and phone icons, and the nginx snippet that loads them. After an edit: bump `?v=` in the snippet, then `docker compose exec zammad-nginx nginx -s reload`. |
| `setup/cv-zammad-setup.rb` | Baseline settings: organisation, groups, routing for requests@ and the website forms. Safe to re-run. |
| `setup/cv-zammad-email.rb` | Email design: logo, signature, auto-reply, font. Run after the baseline. Safe to re-run. |
| `setup/cv-zammad-test.rb` | Sends three test emails through the mail parser and checks where they land. |

## Run it

```sh
git clone --recurse-submodules https://github.com/CoreValleyAI/zammad.git
cd zammad
cp compose/.env.example zammad-docker-compose/.env
# set POSTGRES_PASS in zammad-docker-compose/.env: openssl rand -hex 24
cd zammad-docker-compose && docker compose up -d
```

Then open http://localhost:8081 and create the admin account.

## Apply the baseline

```sh
cd zammad-docker-compose
docker compose cp ../setup/cv-zammad-setup.rb zammad-railsserver:/tmp/
docker compose exec zammad-railsserver rails r /tmp/cv-zammad-setup.rb
```

`cv-zammad-email.rb` and `cv-zammad-test.rb` run the same way.

## Update Zammad

Change `VERSION` in `.env`, and move the submodule to the matching
zammad-docker-compose release (`git -C zammad-docker-compose checkout <tag>`).
