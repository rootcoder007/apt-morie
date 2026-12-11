# apt-morie

**Signed apt *and* dnf repository for the [MORIE ecosystem](https://github.com/rootcoder007/morie)**, served from GitHub Pages at <https://apt.rmorie.com/>.

Despite the name, this one repository serves **both** package ecosystems, for **four packages**:

| Package | Backed by | Post-install pulls from | Arch |
|---|---|---|---|
| `morie` | Python CLI/toolkit | [PyPI](https://pypi.org/project/morie/) (`pip install morie==V` into `/opt/morie/venv`) | `amd64`/`arm64`, `x86_64`/`aarch64` |
| `rmorie` | R package | [r-universe](https://rootcoder007.r-universe.dev) (`install.packages`, native compile) | `all` / `noarch` |
| `rmoriedata` | R package | r-universe | `all` / `noarch` |
| `rmoriebricklayer` | R package | r-universe | `all` / `noarch` |

| Path | Ecosystem | Contents |
|---|---|---|
| [`apt/`](https://apt.rmorie.com/apt/) | Debian / Ubuntu | `.deb` pool + signed `Release`/`InRelease` |
| [`rpm/`](https://apt.rmorie.com/rpm/) | Fedora / RHEL | signed `.rpm` packages + `repodata/` + [`morie.repo`](https://apt.rmorie.com/rpm/morie.repo) |
| [`repo.asc`](https://apt.rmorie.com/repo.asc) | both | the two public signing keys |
| [`rpm.asc`](https://apt.rmorie.com/rpm.asc) | Fedora / RHEL | the ML-DSA key alone, named by `morie.repo` |

> **New signing keys, December 2026.** The repository is now signed with two
> post-quantum keys, and the old RSA key (`key.gpg`) is gone. If you added the
> repository earlier, run the steps for your system again.

## Install: Debian 12+ / Ubuntu 22.04+ (apt)

apt cannot read post-quantum signatures by itself, so
[noqtis](https://noqtis.dev) is installed first and checks them for it.

```bash
sudo apt update && sudo apt install ca-certificates curl gpgv openssh-client
curl -fsSL https://github.com/rootcoder007/noqtis/releases/latest/download/install.sh \
  | sudo sh -s -- --prefix /usr/local
sudo noqtis apt hook install
sudo install -d -m 0755 /etc/apt/keyrings
sudo curl -fsSL https://apt.rmorie.com/repo.asc -o /etc/apt/keyrings/rootcoder007.asc
echo "deb [signed-by=/etc/apt/keyrings/rootcoder007.asc] https://apt.rmorie.com/apt stable main" \
  | sudo tee /etc/apt/sources.list.d/morie.list
sudo apt update
sudo apt install morie                                # Python toolkit
sudo apt install rmorie rmoriedata rmoriebricklayer   # R packages
```

## Install: Fedora 43+

```bash
sudo rpm --import https://apt.rmorie.com/repo.asc
sudo curl -fsSL https://apt.rmorie.com/rpm/morie.repo -o /etc/yum.repos.d/morie.repo
sudo dnf install morie
sudo dnf install rmorie rmoriedata rmoriebricklayer   # R packages
```

Fedora 43 and 44 print an error for the second key (their crypto policy does
not accept SLH-DSA) and keep the first; that is expected. Fedora 42 and older
cannot read these signatures.

## Install: Rocky Linux / AlmaLinux / RHEL 10

```bash
sudo dnf install epel-release
sudo dnf config-manager --set-enabled crb
sudo rpm --import https://apt.rmorie.com/repo.asc
sudo curl -fsSL https://apt.rmorie.com/rpm/morie.repo -o /etc/yum.repos.d/morie.repo
sudo dnf install morie rmorie rmoriedata rmoriebricklayer
```

## Install: Rocky Linux / AlmaLinux / RHEL 9

The rpm of RHEL 9 cannot read these signatures; the noqtis plug-in of dnf
checks them. They read the repository from its GitHub Pages address, because
`apt.rmorie.com` turns the plug-in away.

```bash
sudo dnf install epel-release dnf-plugins-core
sudo dnf config-manager --set-enabled crb
sudo dnf copr enable rootcoder007/noqtis
sudo dnf install python3-dnf-plugin-noqtis
sudo curl -fsSL https://apt.rmorie.com/repo.asc -o /etc/pki/rpm-gpg/rootcoder007.asc
printf '\n[morie]\nkeyring=/etc/pki/rpm-gpg/rootcoder007.asc\nsignatures=2\n' \
  | sudo tee -a /etc/dnf/plugins/noqtis.conf
sudo curl -fsSL https://apt.rmorie.com/rpm/morie.repo -o /etc/yum.repos.d/morie.repo
sudo sed -i 's#^baseurl=.*#baseurl=https://rootcoder007.github.io/apt-morie/rpm#' /etc/yum.repos.d/morie.repo
sudo dnf install rmorie rmoriedata rmoriebricklayer
```

## Install: Rocky Linux / AlmaLinux / RHEL 8 (x86_64)

```bash
sudo dnf install epel-release dnf-plugins-core
sudo dnf config-manager --set-enabled powertools
t=noqtis-0.3.0-linux-x86_64.tar.gz
curl -fsSLO https://github.com/rootcoder007/noqtis/releases/download/v0.3.0/$t
echo "866e5d367c7cacc2b2fd7f4b7fbb47c31730fb1511c0fc79cf0ea363e5c88cee  $t" | sha256sum -c - \
  && sudo tar -xzf $t -C /usr/local --strip-components=1
sudo curl -fsSL https://raw.githubusercontent.com/rootcoder007/noqtis/v0.3.0/packaging/dnf/noqtis.py \
  -o /usr/lib/python3.6/site-packages/dnf-plugins/noqtis.py
printf '[main]\nenabled=1\nprogram=/usr/local/bin/noqtis\n' | sudo tee /etc/dnf/plugins/noqtis.conf
sudo curl -fsSL https://apt.rmorie.com/repo.asc -o /etc/pki/rpm-gpg/rootcoder007.asc
printf '\n[morie]\nkeyring=/etc/pki/rpm-gpg/rootcoder007.asc\nsignatures=2\n' \
  | sudo tee -a /etc/dnf/plugins/noqtis.conf
sudo curl -fsSL https://apt.rmorie.com/rpm/morie.repo -o /etc/yum.repos.d/morie.repo
sudo sed -i 's#^baseurl=.*#baseurl=https://rootcoder007.github.io/apt-morie/rpm#' /etc/yum.repos.d/morie.repo
sudo dnf install rmorie rmoriedata rmoriebricklayer
```

`morie` needs Python 3.11.5 or newer: Debian 13+, Ubuntu 24.04+, Fedora 43 and 44,
or RHEL 10. It does not build yet with the Python 3.15 of Fedora 45.

## R packages: what they need

The R packages carry no R code themselves: installing one installs the
package of that name from r-universe (and its dependencies from CRAN) into
R's site library and compiles it on your machine, so the first install takes
a few minutes. Removing the package removes it from the library again.

| Package | Needs R | Debian / Ubuntu | Fedora / RHEL |
|---|---|---|---|
| `rmoriebricklayer` | 4.1 or later | Debian 12+, Ubuntu 22.04+ | Fedora, EPEL 8/9/10 |
| `rmoriedata`, `rmorie` | 4.3 or later | Debian 13+, Ubuntu 24.04+ | Fedora, EPEL 8/9/10 |

## Verification

Every signature is post-quantum, made twice, with keys of different families,
so the repository holds while either family does:

| Key | Fingerprint |
|---|---|
| ML-DSA-87 + Ed448 | `A166 4FC7 CF62 A272 AC66 F0A1 38BF 1226 DA45 AE9E 39B9 896D A52B 82B4 88DF 6782` |
| SLH-DSA-SHAKE-256s | `2393 17E1 98FC 9F09 9339 B22F B7A7 2A0C EB2A 35B9 B13C 4808 9A20 5B3E 0B91 97F1` |

- apt: `InRelease` and `Release.gpg` carry both signatures, and `noqtis gpgv` requires both.
- rpm: every package carries both. Which of them is checked depends on the system's rpm.
- RHEL 8 and 9: the noqtis dnf plug-in requires both on the repository index and
  checks each package against it.

## How this repository is published

Two workflows write to it:

- **morie** — morie's own `release-debrpm.yml` builds the `morie`
  packages on each morie release and pushes them here.
- **rmorie, rmoriedata, rmoriebricklayer** — this repository's
  [`publish.yml`](.github/workflows/publish.yml), every 6 hours and on
  every push, builds the wrapper of each version r-universe serves that
  the pool lacks ([`packaging/`](packaging/)).

Whichever of them ran last, `publish.yml` then rebuilds the apt and dnf
metadata from every package in the pool ([`packaging/reindex.sh`](packaging/reindex.sh))
and signs it, so a morie release never drops the R packages. The pool
keeps only the newest version of each package and architecture
([`packaging/latest.py`](packaging/latest.py)); older files are removed
first. It skips a run with nothing to do, signs any package the two keys have
not signed, and refuses to sign with any keys but the ones in `repo.asc`.
Signing uses the `NOQTIS_KEY_MLDSA`, `NOQTIS_KEY_SLH_1`, `NOQTIS_KEY_SLH_2`
and `NOQTIS_PASS` repository secrets; without them it publishes nothing.

Generated (do not hand-edit): `apt/`, `rpm/`. Hand-maintained: `repo.asc`, `rpm.asc`,
`index.html`, `README.md`, `CITATION.cff`, `packaging/`,
`.github/workflows/`.

## The MORIE ecosystem

| Component | What | Install from |
|---|---|---|
| [morie](https://github.com/rootcoder007/morie) | Python + R toolkit | [PyPI](https://pypi.org/project/morie/) · [Homebrew](https://github.com/rootcoder007/homebrew-morie) · apt/dnf (here) · container |
| [rmorie](https://github.com/rootcoder007/rmorie) | R-only lite package | [r-universe](https://rootcoder007.r-universe.dev) · apt/dnf (here) |
| [rmoriedata](https://github.com/rootcoder007/rmoriedata) | Integrated datasets for rmorie | r-universe · apt/dnf (here) |
| [rmorie-bricklayer](https://github.com/rootcoder007/rmorie-bricklayer) | Reproducible data capsules with provenance | r-universe · apt/dnf (here) |

## License and citation

morie is licensed **AGPL-3.0-or-later**. To cite the software, see
[`CITATION.cff`](CITATION.cff) (BibTeX in the
[morie README](https://github.com/rootcoder007/morie#citation)).
