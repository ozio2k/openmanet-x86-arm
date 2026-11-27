# Project name review

Status: 2026-11-27. "OpenMANET Universal" is the **provisional** name. This review asks whether it is appropriate under upstream's branding and licensing. It is not legal advice, and no trademark-register search was done; do one before choosing a final name.

> **Decision (2026-11-27):** the maintainer renamed the project from the provisional "OpenMANET Universal" to **OpenMANET x86-ARM** (`openmanet-x86-arm` for the repository, image files and signing identity), naming both supported architectures. The name still begins with "OpenMANET", the pattern the assessment below calls the riskiest; the disclaimers (recommendation 4) and the distinct image identity (recommendation 3, now `OpenMANET x86-ARM 24.10 1.8.1`) remain the mitigations. The review below is kept as written.


## Findings

| Mark | Owner and policy | What we found | Effect on our name and docs |
|---|---|---|---|
| **OpenMANET** | The OpenMANET project (GitHub organisation `OpenMANET`, site `openmanet.github.io`) | **No trademark policy, trademark notice or branding guideline** in any OpenMANET repository (firmware, packages, openmanetd, docs, OpenVLM, go-alfred and others) or in web search results. No registration was checked. A name used publicly for a product can carry rights without registration. | Our name contains upstream's **entire name**, plus a word ("Universal") that reads like an official edition. That suggests endorsement or official status. |
| **OpenWrt** | Registered US trademark held by the Software Freedom Conservancy (SFC). Policy v1.0, 2016, `openwrt.org/trademark`. | According to search results (the page itself sits behind bot protection and couldn't be read directly; verify before publication), the policy forbids using the mark, or confusingly similar marks, in product or organisation names. It requires third parties to credit SFC as the owner and to disclaim sponsorship or endorsement. | Our name doesn't use "OpenWrt", so that's fine. Descriptive use ("based on OpenWrt") needs the SFC credit and a disclaimer; `NOTICE.md` now carries both. |
| **Wi-Fi HaLow** | Wi-Fi Alliance certification mark | Well-known mark | Fine to use descriptively ("Wi-Fi HaLow (802.11ah) radio"). Don't put "HaLow" in a project name. |
| **Morse Micro, Gateworks, GW16170, MM8108, Raspberry Pi** | Their owners | Used only to name hardware we support or tested (nominative use) | Fine as is. Keep using them only to identify hardware. |

**Licences grant no trademark rights.** OpenMANET's code is GPL-3.0, and GPL-3.0 §7(e) explicitly lets licensors decline to grant trademark rights. Forking the code is permitted, but the licence gives no permission to use upstream's name.

**Binary images carry upstream's name too.** Images built from these forks identify themselves as `OpenMANET 24.10 1.8.1` (`/etc/openwrt_release`, web UI). That is accurate for local builds. Published images from a third party would look like upstream releases, however, which is the confusion that trademark policies (OpenWrt's included) aim to prevent.

## Assessment

- **For the source-only alpha, the provisional name is acceptable with care.** The repositories are plainly forks: GitHub shows "forked from OpenMANET/…". The README, NOTICE and every doc already state "unofficial, independent, not affiliated with or endorsed by OpenMANET". Upstream could still reasonably object, so treat the name as temporary.
- **Not recommended for firmware images or a lasting identity.** Using upstream's full name as the first word of a product name is the riskiest pattern for confusion. It's also the pattern most projects' trademark policies forbid, even though OpenMANET has no written policy yet.

## Recommendations

1. **Choose a distinct name before the first image release**, ideally before the repositories go public. Use the "own name + factual reference" pattern: *"<Name>: community builds of OpenMANET for generic PCs and ARM computers"*. Criteria:
   - it does not start with or contain "OpenMANET", "OpenWrt" or "HaLow";
   - no conflict in a trademark-register search (USPTO, plus EUIPO if relevant), a GitHub search or a domain search;
   - easy to say.

   Example shapes, not checked for conflicts: "MeshPort", "PCMesh", "Manetic".
2. **Alternatively, ask OpenMANET for permission to keep the name.** That is a naming question, separate from the licence questions the maintainer has chosen not to raise. Whether to ask is the maintainer's decision.
3. **Before publishing images**, change the image identity strings (`DISTRIB_DESCRIPTION` and the web-UI title) to the new project name, for example "<Name> 1.8.1-omu.1 (based on OpenMANET 1.8.1)", so a published image can't be mistaken for an upstream release.
4. **Keep the disclaimers** in the README, NOTICE and release notes:
   - "not affiliated with or endorsed by OpenMANET";
   - "OpenWrt is a registered trademark of Software Freedom Conservancy";
   - "Wi-Fi HaLow is a trademark of Wi-Fi Alliance".
5. **Rename mechanics, when chosen.** The name appears in `README.md`, docs, `tools/release.sh` (release file prefix `openmanet-universal-`), `omu.lock` (the `OMU_` prefix can stay as an internal code), the CI release title and `keys/`. The signing identity `release@openmanet-universal` should change **before** the permanent key is created; it is a label in `allowed_signers`, not an email address. Doing the rename before the first push avoids redirects and broken links.
