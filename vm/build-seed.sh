#!/usr/bin/env bash
# Fill in the keys and pack the first-boot settings into seed.iso (cloud-init NoCloud disc).
# usage: build-seed.sh <ssh-public-key-file> <output.iso>
set -euo pipefail
cd "$(dirname "$0")"
pub=$(<"$1"); out=$(realpath -m "$2")
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
curl -fsS --max-time 20 https://download.docker.com/linux/ubuntu/gpg | sed 's/^/        /' > "$d/docker.key"
sed -e "s|__SSH_KEY__|$pub|" -e "/__DOCKER_KEY__$/{r $d/docker.key" -e 'd}' user-data.template > "$d/user-data"
rm "$d/docker.key"
cp meta-data network-config "$d/"
bsdtar -C "$d" --format=iso9660 --options='volume-id=cidata,joliet,rockridge' -cf "$out" user-data meta-data network-config
