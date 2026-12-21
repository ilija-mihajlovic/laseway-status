#!/bin/sh
# sh scripts/test-mariadb-freshness.sh   (needs jq)
here=$(cd "$(dirname "$0")" && pwd)
now=$(date -u -d 2026-12-21T12:00:00Z +%s 2>/dev/null || date -u -j -f %Y-%m-%dT%H:%M:%SZ 2026-12-21T12:00:00Z +%s)
fails=0
t() { # t NAME JSON EXPECTED-LEVEL
  got=$(echo "$2" | NOW=$now sh "$here/mariadb-freshness.sh" | cut -d'|' -f1)
  if [ "$got" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (got $got, want $3)"; fails=$((fails + 1)); fi
}
r() { echo "{\"tagName\":\"$1\",\"publishedAt\":\"$2\",\"isDraft\":${3:-false},\"isPrerelease\":${4:-false}}"; }
t "release 25 h old is fine"      "[$(r mariadb-20261220-033001 2026-12-20T11:00:00Z)]" ok
t "release 26 h old is high"      "[$(r mariadb-20261220-033001 2026-12-20T10:00:00Z)]" high
t "release 47 h old is high"      "[$(r mariadb-20261220-033001 2026-12-19T13:00:00Z)]" high
t "release 48 h old is urgent"    "[$(r mariadb-20261220-033001 2026-12-19T12:00:00Z)]" urgent
t "newest of several counts"      "[$(r mariadb-20261220-033001 2026-12-10T12:00:00Z),$(r mariadb-20261221-033001 2026-12-21T03:00:00Z)]" ok
t "no mariadb release is high"    "[$(r laseway-2026-12 2026-12-21T11:00:00Z)]" high
t "empty list is high"            "[]" high
t "drafts and prereleases do not count" "[$(r mariadb-20261220-033001 2026-12-21T11:00:00Z true),$(r mariadb-20261221-033001 2026-12-21T11:00:00Z false true)]" high
t "rehearsal releases do not count" "[$(r mariadb-rehearsal-20261221-033001 2026-12-21T11:00:00Z)]" high
t "other mariadb-* tags do not count" "[$(r mariadb-test 2026-12-21T11:00:00Z)]" high
if [ "$fails" = 0 ]; then echo "all passed"; else exit 1; fi
