# AI development disclosure

OpenMANET Universal was developed with substantial help from an AI coding assistant. This document says what it did, what people did, and how the results were checked, so users and reviewers can weigh the work accordingly.

## Tools

- **Assistant:** Anthropic Claude (Claude Code, a command-line coding agent). Model: Claude Opus 5.5.
- **Period:** November 2026, for the initial audit, the board port and release preparation.

## What the AI did

Working under the project maintainer's direction, the assistant:
- **Audited upstream:** read the OpenMANET repositories, the Morse Micro driver and firmware, the licences and the security-relevant code, and wrote the reports in [`docs/reports/`](docs/reports/).
- **Wrote the generic boards and support code:** the two board configurations, `bsp-generic-pc` (board ID script, chip-reset guard, `omu-halow-diag`), the driver log-message patch, the openmanetd board-ID change, and the licence and reproducibility patches.
- **Wrote the tooling:** the build container and scripts, the VM test harness, image checks, release packaging and the GitHub Actions workflows.
- **Ran the build and virtual tests,** and recorded the results in [`evidence/`](evidence/).
- **Diagnosed hardware faults** from logs: the `-110` probe failure and the USB disconnects. Over SSH it ran read-only diagnostic commands, plus one temporary transmit-power test that the maintainer approved.
- **Wrote this documentation.**

## What people did

The human maintainer:
- set the goals, scope and constraints;
- approved each step that touched hardware or could not be undone, such as flashing media or changing transmit power;
- connected, powered and physically handled all hardware, and ran the tests on real devices;
- reported observations that cannot be read from logs;
- decides what is published, and when.

## How the work was checked

- **Evidence rule:** no feature is described as working unless the output that shows it is saved in `evidence/` and linked from [`docs/TEST_PLAN.md`](docs/TEST_PLAN.md). The README separates verified, failing and untested items.
- **Automated checks:** openmanetd's own unit tests; a regression check that the upstream Raspberry Pi configuration is unchanged; image policy checks (licence texts, no files with unknown licences, no private keys or build-host paths); a QEMU smoke test; and a two-build reproducibility comparison.
- **Every change is small and reviewable:** 2–4 commits per fork, listed in [`docs/MODIFICATIONS.md`](docs/MODIFICATIONS.md).
- **Mistakes made and corrected during development are recorded** rather than hidden. For example, a Phase 1 claim that stock kernels lack Morse support was wrong (Linux 7.3 has an in-tree `mm81x` driver) and was corrected.

## Limitations

- An AI assistant can be confidently wrong. The audits are static readings of source code, not a professional security assessment or legal advice. **The licence analysis in particular is not legal advice.**
- No physical-hardware results are published yet, and a working HaLow link on generic hardware has not been shown (see the README).

## Commit attribution

- **firmware and packages forks:** commits written with the assistant carry a `Co-Authored-By: Claude …` trailer.
- **openmanetd fork:** upstream openmanetd's contribution rules forbid attribution trailers, so those commits have none. This document is the disclosure for them.
- **No AI-written commit carries `Signed-off-by:`.** Certifying the Developer Certificate of Origin is left to the human maintainer.

## Upstream policies on AI assistance (as found on 2026-11-26)

| Project | Policy found |
|---|---|
| OpenMANET openmanetd | Developed with Claude Code itself (`CLAUDE.md`, `AGENTS.md`, `.claude/` in the repository). Its commit rules require Conventional Commits and forbid `Co-Authored-By` and "Generated with" trailers. Earlier history contains such trailers, so the rule is newer than some commits. |
| OpenMANET packages and firmware | No AI policy found. `packages/CONTRIBUTING.md` requires pinned `PKG_HASH` versions and builds on all supported targets. |
| OpenMANET organisation | No organisation-wide `.github` repository, contributing guide or AI policy found. |
| OpenWrt | Its patch-submission guide could not be retrieved automatically, so its AI policy, if any, is **unknown**. Check <https://openwrt.org/submitting-patches> before sending anything to OpenWrt. |
| Linux kernel | [Guidance on AI coding assistants](https://www.kernel.org/doc/html/latest/process/coding-assistants.html): follow the normal process; "AI agents MUST NOT add Signed-off-by tags"; the human submitter reviews the code, checks licensing and takes responsibility. |

These policies change, so check them again before contributing anything upstream.
