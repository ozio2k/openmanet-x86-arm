# Branching and upstream updates

OpenMANET Universal is maintained as a **small patch stack on top of upstream releases**. The goal is that moving to a new upstream version means rebasing a handful of commits, not merging a long-diverged branch.

## Repositories and branches

| Repository | Branch | Purpose | Rules |
|---|---|---|---|
| `openmanet-universal` (this repository) | `main` | Tooling, CI, docs, `omu.lock` | Protected; changes by pull request with CI green |
| | `feature/*`, `fix/*` | Work in progress | Deleted after merge |
| `firmware`, `packages`, `openmanetd` (forks) | upstream's own branches (`24.10`, `main`) | **Untouched mirrors** of upstream | Never commit here; update only by fast-forward from upstream |
| | `omu/main` | Our commits on top of the current upstream base | Rebased onto each new upstream release; force-pushed only at an upstream update |
| | `omu/<upstream-version>` (for example `omu/1.8.1`) | Frozen copy of `omu/main` for each released base | Never rewritten; keeps every released commit reachable |

**Tags:** each release `v<upstream>-omu.<n>` is tagged in this repository and in each fork, on the exact commit named in `omu.lock`. Release builds always come from tags, so `omu/main` being rebased later never breaks a published release.

**Why a patch stack instead of merges?** Upstream OpenMANET imports OpenWrt as squashed snapshots and moves quickly. A rebased stack keeps `git log upstream..omu/main` equal to "exactly what we changed", which is what reviewers, licence audits and upstream contributions need. Merge commits would bury the changes.

## Commit hygiene in the forks

- One concern per commit, with a body that explains why. [`MODIFICATIONS.md`](MODIFICATIONS.md) lists every commit; keep it in step.
- Keep new files under our own names (`boards/generic-*`, `bsp-generic-pc`, `patches/generic-*`, `omu-*`), so a rebase rarely conflicts with upstream files.
- When something must change in an upstream file, prefer a board-specific feed patch (`patches/generic-*/`) or a package patch over editing the file in place.
- A commit that upstream should take goes upstream first; drop it from the stack once upstream merges it.

## Updating to a new upstream release

Example: upstream releases firmware `1.9.0`.

```sh
cd fork/firmware
git fetch upstream --tags
git branch omu/1.8.1 omu/main              # freeze the old stack (if not done at release)
git rebase --onto 1.9.0 1.8.1 omu/main     # replay our commits onto the new tag
```

Repeat for `packages` (onto upstream's 1.9.0 commit of `24.10`) and `openmanetd` (onto the commit that upstream packages pins, or `main`). Then:

1. Resolve conflicts. Each one is a change upstream made in an area we touch; review it rather than just taking our side.
2. Update the openmanetd commit in `packages/openmanetd/Makefile`, and all three commits in `omu.lock`. Set `OMU_VERSION=1.9.0-omu.1`.
3. Rebuild both boards, run `tools/check-image.sh`, the smoke test and `tools/repro-test.sh`, and rerun the hardware tests in [`TEST_PLAN.md`](TEST_PLAN.md).
4. Confirm the upstream-regression CI job still reports the Raspberry Pi config as identical.
5. Update `CHANGELOG.md` and `MODIFICATIONS.md`, then release.

## Bug-fix releases on the same upstream base

Commit on `omu/main` (no rebase), bump `OMU_VERSION` to `…-omu.<n+1>`, update `omu.lock`, and release.
