# Upstream contribution strategy

OpenMANET Universal exists to run OpenMANET on more hardware. It does not compete with OpenMANET. Anything that would help upstream should end up upstream, so this project carries as few patches as possible. This page lists which changes qualify, in what order to offer them, and how.

**Nothing is submitted without the maintainer's explicit approval.** Each pull request below is a proposal. The maintainer has also decided not to raise the licensing questions (go-alfred, GW16170 board file) with upstream, Gateworks or Morse for now; this plan respects that.

## Upstream's rules

These were checked in each repository on 2026-11-26.

| Repository | Rules that apply |
|---|---|
| `OpenMANET/openmanetd` | Upstream's own `CLAUDE.md` (its instructions for Claude Code, so upstream itself develops with AI assistance) says: *"Commits follow the `commit` skill: Conventional Commits, no trailers."* So: subjects like `feat(board): …`, and **no trailers** such as `Co-Authored-By`. Go tests must pass. |
| `OpenMANET/packages`, `OpenMANET/firmware` | No written policy. Follow the existing history (short `area: summary` subjects) and OpenWrt package conventions (`PKG_RELEASE` bumps, SPDX headers). |
| OpenWrt (feeds we depend on) | The policy page couldn't be retrieved. Follow OpenWrt's submission guidelines when offering anything there. |
| Linux kernel (Morse driver patches) | AI tools must not add `Signed-off-by`; a human certifies the DCO. |

In every case, a person reviews and submits the change and answers for it. AI involvement is disclosed in the pull-request description, not in commit trailers where the project forbids them. See [`AI_DISCLOSURE.md`](../AI_DISCLOSURE.md).

## Candidates, in suggested order

| # | Change | Our commit | Upstream repository | Value to upstream | Notes |
|---|---|---|---|---|---|
| U1 | **Go 1.26.11 and `x/net`/`x/crypto` updates**, clearing 27 govulncheck findings | openmanetd `64962e68`, packages `9501770` | openmanetd, packages | Security fix for every OpenMANET user | Highest value and smallest diff. Already in upstream's commit style. |
| U1b | **Pure-Go alfred client replacing go-alfred** | openmanetd `ac5463da` | openmanetd | Removes unlicensed and GPL-2.0-only code from every OpenMANET binary; drops a cgo dependency | Raises the licensing topic with upstream, which the maintainer has chosen not to do so far. Offer it only once the maintainer decides to. Needs human review of the code and its provenance note first. |
| U2 | **HTTPS submodule URLs** | openmanetd `bccca3b9` | openmanetd | Source downloads work without GitHub SSH keys; upstream CI works around this today | One-line change per submodule. |
| U3 | **openmanetd source tarball named by commit, with a pinned hash** | packages `0411755`, `93db174` | packages | Stops OpenWrt reusing a stale cached tarball; makes builds reproducible (S8) | Upstream builds from `main` with the hash skipped, so this is a process change for them. Offer it with the reasoning. |
| U4 | **Reproducible-build fixes**: deterministic LuCI cache token, fixed kernel build user/host | firmware `67c1c23` | firmware (and possibly OpenMANET/luci or OpenWrt) | Bit-identical images; no builder hostname in the kernel | The LuCI patch belongs in LuCI itself. Check whether OpenWrt already has a fix first. |
| U5 | **Ship the Morse Micro licence with the firmware** | packages `fcbab70` | packages | Complies with §4 of the Morse licence for upstream's own images | Low effort. Offer it as a compliance improvement, without raising the other licence questions. |
| U6 | **openmanetd licence field** `MIT` → `GPL-3.0-only` | packages `0411755` (part) | packages | Correct package metadata | Trivial. |
| U7 | **USB probe timeout hint** in the Morse driver | packages `a3b2332` | packages (driver patches) | A clear message instead of a bare `-110` | Small and log-only. |
| U8 | **Generic board IDs** `omu,generic-x86-64`, `omu,generic-armv8` | openmanetd `85fc9bc1` | openmanetd | Lets upstream run on PCs and ARM servers | Offer only once upstream shows interest in generic boards; the `omu,` prefix may need renaming to match upstream's scheme. |
| U9 | **Generic boards** and `bsp-generic-pc` (board configs, Morse SDIO-reset guard, gpsd device, diagnostic tool) | firmware `d8c5628`, `57b419c9`; packages `ea28ce2`, `075ca4fd` | firmware, packages | Official PC support | The largest change. Offer it only after HW-MESH passes and upstream agrees on the direction. |
| U10 | **Edgeport firmware excluded** (licence terms can't be met) | firmware `57b419c9` | firmware (`boards/common`) | Licence compliance for all boards | We changed only our own boards. Upstream would change `boards/common/kmods_diffconfig`. |

Not offered upstream:
- **The "known licence BCFs only" patch (firmware `b8b230f`).** It removes board files upstream boards may need, which is upstream's call.
- **Release tooling, CI, signing and docs.** These are specific to this project. Individual ideas (pinned action SHAs, `pipefail`) can be suggested in an issue.

## How to send each change

1. **Branch from upstream, not from our branch.** `git switch -c up/<topic> <upstream-ref>`, then cherry-pick our commit and adapt it. Our branches contain other work.
2. **Match upstream's style.** For openmanetd: Conventional Commit subject, no trailers. For packages and firmware: their usual subject style. Remove `Co-Authored-By` lines where upstream forbids them, and state AI assistance in the pull-request description instead.
3. **Show evidence.** Link the test result: govulncheck before and after, `go test`, image builds, the reproducibility comparison.
4. **One topic per pull request.** U1 and U2 can each go on their own.
5. **Open an issue first** for anything large (U8, U9) or process-changing (U3, U4).
6. **Track** each submission in `CHANGELOG.md` under "Upstreamed" once merged. Then drop our copy at the next rebase (see [`BRANCHING.md`](BRANCHING.md)).

## Keeping the gap small

At every upstream release, rebase `omu/main` onto the new tag, as described in [`BRANCHING.md`](BRANCHING.md). Drop the commits upstream has taken. List the remaining delta in [`MODIFICATIONS.md`](MODIFICATIONS.md). A shrinking delta is a measure of success.
