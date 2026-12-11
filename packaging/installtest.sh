#!/bin/sh
# Install packages from the repository the way README.md says, then check
# each one works. Runs as root in a fresh Debian, Ubuntu, Fedora or
# RHEL-family system.
#
# Usage: installtest.sh <base-url> <package>...
#   base-url  https://apt.rmorie.com (or a local copy)
#   package   morie, rmorie, rmoriedata or rmoriebricklayer

set -eu

BASE="${1:?usage: installtest.sh <base-url> <package>...}"
shift

NOQTIS=https://github.com/rootcoder007/noqtis/releases/latest/download/install.sh

if command -v apt-get >/dev/null 2>&1; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -q
  apt-get install -y -q --no-install-recommends ca-certificates curl gpgv openssh-client
  # the repository is signed with post-quantum keys, which apt reads through noqtis
  curl -fsSL "$NOQTIS" | sh -s -- --prefix /usr/local
  noqtis apt hook install
  install -d -m 0755 /etc/apt/keyrings
  curl -fsSL "$BASE/repo.asc" -o /etc/apt/keyrings/rootcoder007.asc
  echo "deb [signed-by=/etc/apt/keyrings/rootcoder007.asc] $BASE/apt stable main" \
    > /etc/apt/sources.list.d/morie.list
  # a CDN edge can serve a new InRelease beside an old Packages.gz for a minute after a
  # publish; apt then refuses the index ("Mirror sync in progress?"): try again, then fail
  n=0
  until apt-get update -q -o Acquire::Retries=3; do
    n=$((n + 1))
    [ "$n" -ge 5 ] && exit 1
    sleep 20
  done
  apt-get install -y -q "$@"
  remove() { apt-get remove -y -q "$1"; }
else
  if ! command -v dnf5 >/dev/null 2>&1; then
    dnf install -y -q dnf-plugins-core epel-release
    if grep -q 'platform:el8' /etc/os-release; then
      dnf config-manager --set-enabled powertools
    else
      dnf config-manager --set-enabled crb
    fi
  fi
  if grep -Eq 'platform:el(8|9)' /etc/os-release; then
    # the rpm of RHEL 8 and 9 cannot read these signatures; the noqtis
    # plug-in of dnf checks the signed index and each package against it
    if grep -q 'platform:el9' /etc/os-release; then
      dnf copr enable -y rootcoder007/noqtis
      dnf install -y -q python3-dnf-plugin-noqtis
    else
      # the installer's signature check needs a newer ssh-keygen than RHEL 8
      # has, so the release archive is checked against its SHA-256
      t=noqtis-0.3.0-linux-x86_64.tar.gz
      curl -fsSL -o "/tmp/$t" "https://github.com/rootcoder007/noqtis/releases/download/v0.3.0/$t"
      echo "866e5d367c7cacc2b2fd7f4b7fbb47c31730fb1511c0fc79cf0ea363e5c88cee  /tmp/$t" | sha256sum -c -
      tar -xzf "/tmp/$t" -C /usr/local --strip-components=1
      curl -fsSL https://raw.githubusercontent.com/rootcoder007/noqtis/v0.3.0/packaging/dnf/noqtis.py \
        -o /usr/lib/python3.6/site-packages/dnf-plugins/noqtis.py
      printf '[main]\nenabled=1\nprogram=/usr/local/bin/noqtis\n' > /etc/dnf/plugins/noqtis.conf
    fi
    curl -fsSL "$BASE/repo.asc" -o /etc/pki/rpm-gpg/rootcoder007.asc
    printf '\n[morie]\nkeyring=/etc/pki/rpm-gpg/rootcoder007.asc\nsignatures=2\n' \
      >> /etc/dnf/plugins/noqtis.conf
  else
    # Fedora 43 and 44 refuse the second key (SLH-DSA) and keep the first;
    # Fedora 45 and RHEL 10 take, and want, both
    rpm --import "$BASE/repo.asc" || true
  fi
  curl -fsSL "$BASE/rpm/morie.repo" | sed "s#https://apt.rmorie.com#$BASE#" \
    > /etc/yum.repos.d/morie.repo
  # apt.rmorie.com refuses the client name the noqtis plug-in of 0.3.0 sends,
  # so RHEL 8 and 9 read the same files from GitHub Pages
  if grep -Eq 'platform:el(8|9)' /etc/os-release && [ "$BASE" = https://apt.rmorie.com ]; then
    sed -i 's#^baseurl=.*#baseurl=https://rootcoder007.github.io/apt-morie/rpm#' /etc/yum.repos.d/morie.repo
  fi
  dnf install -y "$@"
  remove() { dnf remove -y -q "$1"; }
fi

for p in "$@"; do
  case "$p" in
    morie) morie --version ;;
    *) Rscript -e "suppressPackageStartupMessages(library($p)); cat('$p', format(packageVersion('$p')), 'loads\n')" ;;
  esac
done

# removal takes the R package out of the site library too
last=""
for p in "$@"; do case "$p" in r*) last="$p" ;; esac; done
if [ -n "$last" ]; then
  remove "$last"
  # dnf also drops R once nothing needs it; then the package went with it
  hash -r 2>/dev/null || true
  if ! command -v Rscript >/dev/null 2>&1; then
    echo "$last removed with its package (R removed too)"
  elif Rscript -e "quit(status = requireNamespace('$last', quietly = TRUE))"; then
    echo "$last removed with its package"
  else
    echo "installtest: $last is still installed after removing its package" >&2
    exit 1
  fi
fi
echo "INSTALLTEST OK: $*"
