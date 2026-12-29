#!/bin/sh
# usage: gh release list --json tagName,publishedAt,isDraft,isPrerelease | mariadb-freshness.sh      (env NOW=epoch for tests)
# Prints "ok|<text>", "high|<text>" (the newest good MariaDB backup captured its data 32 hours ago or more (24 h plus GitHub running the nightly upload up to 8 h late: 29.12 it rang at 29 h while the run had not started), or none at
# all) or "urgent|<text>" (48 hours or more). A good backup is a published release mariadb-YYYYMMDD-HHMMSS in prod-backups:
# the workflow creates it only after the restore check and the production check passed. Rehearsal releases
# (mariadb-rehearsal-*) and other tags never count.
# The age is the recovery point: the tag's id is the host's UTC clock when the dump started, so an old dump published
# late is still old. publishedAt is not used. An id in the future or not a real date and time is ignored.
set -eu
now=${NOW:-$(date -u +%s)}
newest=$(jq -r --argjson now "$now" '
  [ .[] | select((.isDraft | not) and (.isPrerelease | not)) | .tagName
    | select(test("^mariadb-[0-9]{8}-[0-9]{6}$")) | ltrimstr("mariadb-")
    | . as $id | (try (strptime("%Y%m%d-%H%M%S") | mktime) catch null) as $t
    | select($t != null and ($t | strftime("%Y%m%d-%H%M%S")) == $id and $t <= $now) | {id: $id, t: $t} ]
  | max_by(.t) // empty | "\(.t) \(.id) \(.t | strftime("%Y-%m-%d %H:%M UTC"))"')
if [ -z "$newest" ]; then echo "high|Nema nijednog dobrog MariaDB backupa (mariadb-<id> release u prod-backups)."; exit 0; fi
then_s=${newest%% *}; rest=${newest#* }; id=${rest%% *}; at=${rest#* }
h=$(( (now - then_s) / 3600 ))
if [ "$h" -ge 48 ]; then echo "urgent|Zadnji dobar MariaDB backup ima podatke od prije $h sati ($at, mariadb-$id)."
elif [ "$h" -ge 32 ]; then echo "high|Zadnji dobar MariaDB backup ima podatke od prije $h sati ($at, mariadb-$id)."
else echo "ok|Zadnji dobar MariaDB backup ima podatke od prije $h sati ($at, mariadb-$id)."; fi
