#!/bin/sh
# usage: gh release list --json tagName,publishedAt,isDraft,isPrerelease | mariadb-freshness.sh      (env NOW=epoch for tests)
# Prints "ok|<text>", "high|<text>" (no good MariaDB backup for 26 hours or more or none at all) or
# "urgent|<text>" (48 hours or more). A good backup is a published release mariadb-YYYYMMDD-HHMMSS in prod-backups: the
# workflow creates it only after the restore check and the production check passed. Rehearsal releases
# (mariadb-rehearsal-*) and other tags never count.
set -eu
now=${NOW:-$(date -u +%s)}
newest=$(jq -r '[.[] | select((.tagName | test("^mariadb-[0-9]{8}-[0-9]{6}$")) and (.isDraft | not) and (.isPrerelease | not))] | map(.publishedAt) | max // empty')
if [ -z "$newest" ]; then echo "high|Nema nijednog dobrog MariaDB backupa (mariadb-* release u prod-backups)."; exit 0; fi
then_s=$(date -u -d "$newest" +%s 2>/dev/null || date -u -j -f %Y-%m-%dT%H:%M:%SZ "$newest" +%s)
h=$(( (now - then_s) / 3600 ))
if [ "$h" -ge 48 ]; then echo "urgent|Nema dobrog MariaDB backupa $h sati (zadnji: $newest)."
elif [ "$h" -ge 26 ]; then echo "high|Nema dobrog MariaDB backupa $h sati (zadnji: $newest)."
else echo "ok|Zadnji dobar MariaDB backup je star $h sati ($newest)."; fi
