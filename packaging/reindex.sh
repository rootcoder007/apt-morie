#!/usr/bin/env bash
# Rebuild and sign the apt and dnf metadata from every package in the
# pool, whoever put it there (morie's release workflow adds morie; this
# repository's publish.yml adds the R packages).
#
# Every signature is post-quantum, made by noqtis with two keys of
# different families (ML-DSA-87+Ed448 and SLH-DSA-SHAKE-256s), so the
# repository holds while either family does. Their certificates are
# repo.asc.
#
# Usage: KEY1=... KEY2=... NOQTIS_PGP_PASS=... ./packaging/reindex.sh
# Run from the repository root, with noqtis on PATH.

set -euo pipefail

: "${KEY1:?KEY1 (the first secret key file) not set}"
: "${KEY2:?KEY2 (the second secret key file) not set}"
: "${NOQTIS_PGP_PASS:?NOQTIS_PGP_PASS not set}"

# apt: Architecture: all packages are listed under both arches
for arch in amd64 arm64; do
  d="apt/dists/stable/main/binary-${arch}"
  mkdir -p "${d}"
  ( cd apt && dpkg-scanpackages --multiversion --arch "${arch}" pool/main /dev/null ) \
    > "${d}/Packages"
  gzip -9nkf "${d}/Packages"
done
rm -f apt/dists/stable/Release apt/dists/stable/Release.gpg apt/dists/stable/InRelease
( cd apt/dists/stable && apt-ftparchive \
    -o APT::FTPArchive::Release::Origin=rootcoder007 \
    -o APT::FTPArchive::Release::Label=morie \
    -o APT::FTPArchive::Release::Suite=stable \
    -o APT::FTPArchive::Release::Codename=stable \
    -o APT::FTPArchive::Release::Architectures="amd64 arm64" \
    -o APT::FTPArchive::Release::Components=main \
    -o APT::FTPArchive::Release::Description="MORIE ecosystem apt repository" \
    release . > ../Release.new && mv ../Release.new Release )
# InRelease and Release.gpg, checked with both keys before it returns
noqtis apt sign -k "$KEY1" -k "$KEY2" apt/dists/stable

# dnf. rpm cannot require two signatures of the index and librepo cannot
# read them, so each package is signed too (sign-rpms.sh) and the .repo
# file asks for gpgcheck, not repo_gpgcheck. repomd.xml.asc is what the
# noqtis dnf plug-in checks on RHEL 8 and 9. gpgkey is rpm.asc, the
# ML-DSA certificate alone: Fedora's crypto policy rejects SLH-DSA, and
# dnf then refuses the whole key file.
rm -rf rpm/repodata
createrepo_c --general-compress-type=gz rpm >/dev/null
noqtis rpm sign -k "$KEY1" -k "$KEY2" rpm
cat > rpm/morie.repo <<'REPO'
[morie]
name=morie (rootcoder007)
baseurl=https://apt.rmorie.com/rpm
enabled=1
gpgcheck=1
repo_gpgcheck=0
gpgkey=https://apt.rmorie.com/rpm.asc
REPO

echo "apt: $(grep -c '^Package:' apt/dists/stable/main/binary-amd64/Packages) amd64 entries," \
     "$(grep -c '^Package:' apt/dists/stable/main/binary-arm64/Packages) arm64 entries;" \
     "dnf: $(ls rpm/packages/*.rpm | wc -l) packages"
