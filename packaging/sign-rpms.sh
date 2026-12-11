#!/bin/sh
# Sign, with both post-quantum keys, every rpm that is not already signed
# by them. Needs rpm 6 (for version 6 signatures), so publish.yml runs it
# in a Fedora container:
#
#   sign-rpms.sh <noqtis> <key1> <key2> <certificates> <rpm>...
#
# The passphrase is NOQTIS_PGP_PASS. Prints the files it signed.
set -eu
nq=$1 key1=$2 key2=$3 certs=$4
shift 4

command -v rpmsign >/dev/null 2>&1 || dnf -y -q install rpm-sign >/dev/null
db=$(mktemp -d)
rpmkeys --dbpath "$db" --initdb 2>/dev/null || true
# a Fedora whose policy rejects one family still takes the other's key
rpmkeys --dbpath "$db" --import "$certs" 2>/dev/null || true
ids=$("$nq" pgp show "$key1.pub" | sed -n 's/^fingerprint  //p' | cut -c1-16 | tr 'A-F' 'a-f')

for f in "$@"; do
  [ -e "$f" ] || continue
  # signed by the first key and nothing changed since: leave it alone, so
  # the file keeps its hash
  if rpm --dbpath "$db" -Kv "$f" 2>/dev/null | tr 'A-F' 'a-f' | grep -qi "$ids.*: ok"; then
    continue
  fi
  "$nq" rpm sign -k "$key1" -k "$key2" "$f" >&2
  rpmkeys --dbpath "$db" --checksig "$f" >&2
  echo "$f"
done
rm -rf "$db"
