# Versioning Policy (`docs/VERSIONING.md`)

NimRT uses **canonical SemVer (`MAJOR.MINOR.PATCH`, e.g. `4.3.3`)** for all machine-readable manifests, package metadata, container labels, Git tags, and release badges, while keeping **API contract versions** independent of the product release version.

---

## 1. Version Matrix

| Component | Current Version | Source of Truth | Semantics |
| :--- | :---: | :--- | :--- |
| **NimRT Ecosystem & Release** | `4.3.3` | `nim_ecosystem.nimble` (`version = "4.3.3"`) | Product & runtime release version (`v4.3.3` Git tag). Synchronized across `CITATION.cff`, `Dockerfile`, `README.md` Release badge, `CHANGELOG.md`, and `.github/workflows/release.yml`. |
| **`nim_safe` Compiler** | `4.3.3` | `compiler/safety_config.nim` (`NimSafeVersion`) | Tracks the NimRT Ecosystem release version (`nim_safe --version` reports `NimRT nim_safe 4.3.3` alongside the underlying Nim compiler version). |
| **Component SDK API** | `0.1.0` | `src/nimui/sdk/contract.nim` (`SDK_API_VERSION`) | Contract compatibility version for third-party UI & System blocks (`isCompatibleWith`). Changes only on SDK contract additions/breaking changes, independent of runtime releases. |
| **HTML5/CSS3 Manifest** | `0.1.0` | `src/nimui/html/manifest.nim` (`ManifestEngineVersion`) | Schema/engine version for `docs/html_css_manifest.json`. |

---

## 2. Historical Formats (`0.1.0`, `0.2.0`, `04.03.03`)

- **`0.1.0` / `0.2.0` / `0.3.0`:** Early pre-rebaseline ecosystem milestones recorded in `CHANGELOG.md` and `docs/STATE.md` before the `XX.YY.ZZ` significance hierarchy (`4.3.3`) was adopted.
- **`04.03.03`:** Zero-padded display form from `.agents/rules/versioning.md` representing `MAJOR=4, MINOR=3, PATCH=3`. Because SemVer 2.0.0 (`nimble`, `CITATION.cff`, OCI labels, Shields.io badges, `Keep a Changelog`) forbids leading zeroes in numeric identifiers, all machine-readable files MUST use canonical `4.3.3` (tag `v4.3.3`).

---

## 3. Automated Enforcement (`tools/check_versions.ps1`)

`tools/check_versions.ps1` (also invoked via `nimble check_versions` and `.github/workflows/ci.yml`) verifies that:
1. `nim_ecosystem.nimble`, `CITATION.cff`, `Dockerfile`, `README.md` Release badge, `CHANGELOG.md` top release heading, `compiler/safety_config.nim` (`NimSafeVersion`), and `.github/workflows/release.yml` default tag all agree on the canonical ecosystem version (`4.3.3`).
2. `src/nimui/sdk/contract.nim` (`SDK_API_VERSION`) matches the documented SDK version (`0.1.0`) in `docs/COMPONENT_SDK.md` and `docs/VERSIONING.md`.
3. `src/nimui/html/manifest.nim` (`ManifestEngineVersion`) matches `docs/html_css_manifest.json` (`"version"`).
