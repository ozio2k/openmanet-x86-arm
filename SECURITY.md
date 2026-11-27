# Security policy

## Reporting a vulnerability

**Please do not open a public issue for a security problem.** Report it privately through GitHub's private vulnerability reporting: **Security → Report a vulnerability** on this repository. Include what you found, how to reproduce it, and which image or commit you tested.

You can expect an acknowledgement within 7 days and an assessment within 30 days. This is a small volunteer project, so there is no bug bounty.

Some problems belong to upstream OpenMANET, OpenWrt or Morse Micro rather than to this project. If so, we will tell you, and you can report them there.

## Supported versions

| Version | Supported |
|---|---|
| Latest `*-omu.*` release | ✅ Security fixes |
| Older releases | ❌ Upgrade to the latest |
| `main` branch builds | Best effort |

## Before you connect a node to a network

OpenMANET Universal keeps upstream OpenMANET's defaults. They were designed for dedicated radio boxes, not computers on a shared network. On a fresh image:

1. **root has no password.** SSH refuses an empty password, but the console and, until setup, the web UI do not. **Set a root password first** (`passwd` at the console).
2. **The Ethernet port runs a DHCP server** on `10.41.254.1/16`. Plugged into an existing LAN, it competes with your router and can give your other devices unusable addresses. Use a separate network or a direct cable, or turn it off: `uci set dhcp.lan.ignore=1; uci commit dhcp; /etc/init.d/dnsmasq restart`.
3. **The web UI and API listen on every interface:** `:8080`, `:8081` (TLS, self-signed) and `:8087` (plain HTTP).
4. **The setup API accepts requests without authentication** until setup is complete.
5. **The web terminal is enabled**, giving a root login over WebSocket after authentication.
6. **A HaLow access point starts before setup** at 27 dBm, with a random 8-character key.
7. **The mesh address worker can delete the `lan` network and reboot** the node once, as part of joining a mesh.

## Security improvements in this project

These are the changes this project has made relative to upstream OpenMANET 1.8.1 that affect security. Each links to its evidence. Upstream's network-facing defaults (listed above) are unchanged.

| Improvement | Before | After | Evidence |
|---|---|---|---|
| **Known vulnerabilities in the shipped openmanetd** (S15) | **27** known vulnerabilities reported by `govulncheck` v1.10.0 in binary mode: 20 in the Go 1.26.4 standard library (`net/http`, `crypto/tls`, `crypto/x509`, `html/template`, `net/url`, `net/textproto`, `encoding/asn1`, `encoding/xml`, `os`), 7 in `golang.org/x/net` 0.59.0 and `golang.org/x/crypto` 0.57.0 | **0 detected**: Go 1.26.11, `x/net` 0.63.0, `x/crypto` 0.59.0. Scanned in binary mode on the openmanetd extracted from both the x86-64 and the ARMv8 images, and in source mode. openmanetd now refuses to build with an older Go. | `evidence/govulncheck-openmanetd-binary.txt` (before), `evidence/vuln-scan-generic-*.txt` (after) |
| Pinned, hash-checked openmanetd source (S8) | Built from upstream's moving `main` branch with no hash check; a cached old tarball could be silently reused | A fixed commit, a tarball named by commit, and a pinned hash | `docs/MODIFICATIONS.md` |
| Reproducible images | Each build differed (random LuCI token); the kernel recorded the builder's user and host | Two clean builds are bit-identical; the builder's identity is not recorded | `evidence/reproducibility-x86-64.txt` |
| Release integrity | No signature on release checksums | Tooling to sign `SHA256SUMS` with an offline OpenSSH key, and to verify it; tested on every CI run. **No permanent key exists yet**, so releases are not yet signed. | `keys/README.md`, `evidence/t-sign-workflow.txt` |
| Continuous checks | None for the generic boards | CI: secret and path scan, signing self-test, unit tests, source and binary `govulncheck`, image policy checks, VM smoke tests on both boards, weekly two-runner reproducibility check | `.github/workflows/` |
| Pinned CI and build inputs | — | GitHub Actions pinned by commit SHA; build-container base image pinned by digest; every fork and feed pinned by commit | `docs/building.md` |

**What "0 detected" means:** `govulncheck` found no vulnerability, in the Go vulnerability database as of the scan date, that affects code reachable in that binary. It does not mean the binary has no vulnerabilities. It says nothing about non-Go components (kernel, OpenWrt packages, Morse firmware), and new advisories appear all the time. CI rescans on every build, so rerun the scan before relying on it.

## Known issues

The full analysis, with file and line references, is in [`docs/reports/SECURITY_REVIEW.md`](docs/reports/SECURITY_REVIEW.md).

| ID | Severity | Issue | Status here |
|---|---|---|---|
| S1 | High | API and UI bind to `0.0.0.0` | Upstream behaviour, unchanged; see the list above |
| S2 | High | `root` with an empty password | Unchanged; set a password |
| S3 | High on general-purpose hosts | Web terminal enabled by default | Unchanged |
| S4 | Medium | Setup endpoint unauthenticated before first setup | Unchanged |
| S5 | Medium | API is plain HTTP by default | Unchanged; the HaLow link itself is SAE-encrypted |
| S6 | Medium | Upstream docs contradict the code on the auth default | Documentation issue |
| S7 | Medium | Online update relies on checksums from the same release, with no signature; model download unpinned | Unchanged; online update does not apply to generic boards (S14) |
| S8 | Medium | openmanetd built from a moving branch with no hash | **Fixed:** pinned commit |
| S9 | Low | Everything runs as root | Unchanged |
| S13 | Medium | Mesh bootstrap deletes `lan` and reboots | Unchanged |
| S14 | Info | In-app updater looks at upstream releases only | Use `sysupgrade` with our images |
| S15 | **High** | openmanetd binary built with Go 1.26.4 and older `x/net` and `x/crypto`: 27 known vulnerabilities (`govulncheck`) | **Fixed:** Go 1.26.11, `x/net` 0.63.0, `x/crypto` 0.59.0; the shipped binary scans clean |
| S16 | Medium | DHCP server and HaLow AP active before setup | Unchanged; documented above |
| S17 | Low | Build tree creates the package-signing private key world-readable | Build-host hygiene; never committed |

## How this project handles secrets

- No credentials, tokens or keys are stored in this repository or the forks. CI checks every push for common secret formats (`tools/secret-patterns.txt`).
- Images are checked for private keys and build-host paths before release (`tools/check-image.sh`).
- The OpenWrt package-signing key (`key-build`) is created per build tree and is git-ignored. Release images trust only the public half. See [`docs/RELEASING.md`](docs/RELEASING.md#package-signing-key).
- The release-signing private key is kept offline by a maintainer and never committed or given to CI. `.gitignore` refuses private-key file names, and CI fails if anything but public keys is in `keys/` ([`keys/README.md`](keys/README.md)).
- The weekly reproducibility workflow hands one build's throwaway package key (`key-build`) to the second build, as a 1-day CI artifact. It signs nothing that is distributed.
- No telemetry is added. openmanetd's own online checks (firmware updates, model download) contact GitHub and other upstream services only when used.
