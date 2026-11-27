# Contributing to OpenMANET Universal

Thanks for helping. This project adapts OpenMANET to generic computers, so most changes touch one of four places. Put each change in the right one:

| Change | Where it goes |
|---|---|
| Board configuration (kernel modules, packages in the image), feed patches | `firmware` fork, `boards/generic-*/`, `patches/generic-*/` |
| Board support scripts, package Makefiles, driver patches | `packages` fork |
| openmanetd behaviour | `openmanetd` fork, and preferably **upstream first** |
| Build tooling, CI, tests, documentation | This repository |

If a change would help every OpenMANET user, not just generic-PC users, offer it to [upstream OpenMANET](https://github.com/OpenMANET) instead. A smaller fork is easier to maintain.

## Ground rules

1. **No claim without evidence.** A test passes only when its output is saved under `evidence/` and referenced from [`docs/TEST_PLAN.md`](docs/TEST_PLAN.md). Pull requests that add or change a feature say how it was tested and on what: VM, which hardware, which image hash.
2. **Keep upstream behaviour unchanged** for upstream boards. CI checks that the Raspberry Pi 4/CM4 (`ekh-bcm2711`) configuration is identical to upstream's. Don't break that check; explain any intended difference.
3. **Keep licences and attribution.** Never remove a copyright header or licence file. New files carry an SPDX line:
   - `GPL-3.0-only` in this repository;
   - `GPL-2.0-only` for OpenWrt package scripts and driver patches in the forks, matching the surrounding code.
4. **No secrets or personal data.** Don't commit keys, tokens, passwords, home-directory paths, serial numbers or network addresses from your own setup. CI scans for common formats, but it cannot catch everything.
5. **Hardware safety.** Procedures that write to disks or change network settings must identify the target positively (by serial number, model and size, for example), refuse anything ambiguous, ask before writing, and verify afterwards. Follow `tools/hw/flash-stick.sh`.

## Workflow

1. Fork this repository (and the relevant fork repository), then branch from `main`, or from `omu/main` in a fork: `feature/<short-name>` or `fix/<short-name>`.
2. Make focused commits, one concern each.
3. Run the local checks:
   ```sh
   tools/fetch-sources.sh                                    # once; needs OMU_GITHUB_OWNER
   tools/omu-container.sh /work/tools/omu-build.sh generic-x86-64
   tools/omu-container.sh /work/tools/check-image.sh /work/fork/firmware/bin/targets/x86/64
   tools/vm/smoke-test.sh fork/firmware/bin/targets/x86/64/*-combined-efi.img.gz
   ```
4. A change to a fork needs a matching pull request here that updates `omu.lock`. CI builds only what the lock file names.
5. Open the pull request with what changed, why, how you tested it, and any open questions.

## Commit messages

- **openmanetd fork:** follow upstream's rules (`.claude/skills/commit/SKILL.md` in that repository):
  - Conventional Commits (`feat(board): …`, `fix(api): …`);
  - imperative, lowercase subject, at most 72 characters;
  - **no attribution trailers.** That keeps commits acceptable upstream.
- **firmware and packages forks:** OpenWrt style: `component: imperative summary` (for example `bsp-generic-pc: add …`), then a body that explains why.
- **This repository:** the same `component: summary` style.
- `Signed-off-by:` (`git commit -s`) is welcome and certifies the [Developer Certificate of Origin](https://developercertificate.org/). Only a human can sign off.

## AI-assisted contributions

AI coding assistants are allowed here, and this project itself was built with one (see [`AI_DISCLOSURE.md`](AI_DISCLOSURE.md)). If you use one:

- **You are the author and you are responsible.** Read, understand and test everything before you submit it. "The AI wrote it" is not a review.
- **Say so in the pull request description:** which tool, and roughly what it produced.
- **An AI must never add `Signed-off-by:`.** The DCO is a human certification. This matches the [Linux kernel's guidance on coding assistants](https://www.kernel.org/doc/html/latest/process/coding-assistants.html).
- In the firmware and packages forks, a `Co-Authored-By:` trailer naming the assistant is fine.
- In the openmanetd fork, upstream forbids attribution trailers; disclose in the pull request description instead.
- Check that generated code doesn't reproduce third-party code with an incompatible licence.

## Developing and sending changes upstream

- Day-to-day workflow, layout and the test loop: [`docs/development.md`](docs/development.md).
- If your change would help upstream OpenMANET too, read [`docs/UPSTREAM_CONTRIBUTION.md`](docs/UPSTREAM_CONTRIBUTION.md); we prefer to upstream rather than carry patches.
- Hardware results follow [`docs/hardware-validation.md`](docs/hardware-validation.md), and are always labelled as hardware results, never mixed with VM results.

## Updating to a new upstream release

See [`docs/BRANCHING.md`](docs/BRANCHING.md#updating-to-a-new-upstream-release). In short:
1. Rebase each fork's `omu/main` onto the new upstream tag.
2. Update `omu.lock`.
3. Rebuild and rerun the full test plan.
4. Release as `<new-upstream-version>-omu.1`.

## Code of conduct

Be respectful and assume good faith. Harassment and personal attacks are not tolerated. Maintainers may remove comments or contributors that break this rule.
