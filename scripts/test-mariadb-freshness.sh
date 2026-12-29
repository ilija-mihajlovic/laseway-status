#!/bin/sh
# sh scripts/test-mariadb-freshness.sh   (needs jq)
# The clock is 2026-12-21T12:00:00Z. Every release is published one hour ago, so only the capture time in the tag decides.
here=$(cd "$(dirname "$0")" && pwd)
now=$(date -u -d 2026-12-21T12:00:00Z +%s 2>/dev/null || date -u -j -f %Y-%m-%dT%H:%M:%SZ 2026-12-21T12:00:00Z +%s)
fails=0
t() { # t NAME JSON EXPECTED-LEVEL
  got=$(echo "$2" | NOW=$now sh "$here/mariadb-freshness.sh" | cut -d'|' -f1)
  if [ "$got" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (got $got, want $3)"; fails=$((fails + 1)); fi
}
r() { echo "{\"tagName\":\"$1\",\"publishedAt\":\"${4:-2026-12-21T11:00:00Z}\",\"isDraft\":${2:-false},\"isPrerelease\":${3:-false}}"; }
t "captured 31 h ago is fine (GitHub ran the upload 5 h late, 29.12)" "[$(r mariadb-20261220-050000)]" ok
t "captured 32 h ago is high"     "[$(r mariadb-20261220-040000)]" high
t "captured 47 h ago is high"     "[$(r mariadb-20261219-130000)]" high
t "captured 48 h ago is urgent"   "[$(r mariadb-20261219-120000)]" urgent
t "an old dump published late is still old (review r13 B2: 72.5 h)" "[$(r mariadb-20261218-033000 false false 2026-12-21T11:59:00Z)]" urgent
t "a fresh capture published long ago counts by capture" "[$(r mariadb-20261221-033000 false false 2026-12-01T00:00:00Z)]" ok
t "newest capture of several counts" "[$(r mariadb-20261221-033000),$(r mariadb-20261210-033000)]" ok
t "a capture in the future does not count" "[$(r mariadb-20261221-130000)]" high
t "a future capture does not hide an old one" "[$(r mariadb-20261222-033000),$(r mariadb-20261218-033000)]" urgent
t "an impossible capture time does not count" "[$(r mariadb-20261399-000000)]" high
t "no mariadb release is high"    "[$(r laseway-2026-12)]" high
t "empty list is high"            "[]" high
t "drafts and prereleases do not count" "[$(r mariadb-20261221-033000 true),$(r mariadb-20261221-033001 false true)]" high
t "rehearsal releases do not count" "[$(r mariadb-rehearsal-20261221-033001)]" high
t "other mariadb-* tags do not count" "[$(r mariadb-test)]" high
if [ "$fails" = 0 ]; then echo "all passed"; else echo "$fails failed"; exit 1; fi
