# AETHER iOS Account Handoff

## Repository

- Local project: `C:\AETHER-iOS`
- GitHub repository: https://github.com/mahin6161-dotcom/AETHER-iOS
- Branch: `main`
- Latest pushed commit: `473f128` — `Fix Swift compilation errors`

## Current build status

The project is connected to GitHub Actions and is being built on a GitHub-hosted macOS runner. The workflow successfully:

- checks out the repository;
- installs XcodeGen;
- generates `AETHER.xcodeproj` from `project.yml`;
- selects an installed Xcode version;
- validates the generated project.

The latest run reached the actual Swift compilation stage but failed there. It did not produce an archive or IPA.

Latest run: https://github.com/mahin6161-dotcom/AETHER-iOS/actions/runs/49732704990

Latest run result:

| Item | Status |
|---|---|
| XcodeGen project generation | PASS |
| Xcode project validation | PASS |
| Swift compilation | FAIL |
| Unit tests | NOT RUN (blocked by compilation) |
| Release archive | NOT RUN |
| IPA export | NOT RUN |
| IPA artifact | NOT CREATED |
| Code signing | NOT CONFIGURED |

## Fixes already pushed

- Corrected invalid YAML comments in the Actions workflow.
- Replaced the unavailable Xcode setup action with built-in macOS Xcode selection.
- Removed the Swift Package Manager step because this project has no `Package.swift` dependency graph.
- Fixed XcodeGen target syntax and source paths.
- Configured the workflow to build the generated `AETHER` target.
- Fixed Swift property declarations in `DSPChain.swift`.
- Rewrote the Kotlin-style `EqText.swift` parser into valid Swift/Foundation code.
- Fixed several SwiftUI font calls and the missing tab-bar argument.

## What remains

The next account should open the latest Actions run after commit `473f128` and continue fixing compiler errors until the build reaches archive creation. The workflow currently creates an unsigned IPA only after a successful archive. That file is not installable on an iPhone without signing.

After compilation succeeds:

1. Confirm the archive step succeeds.
2. Confirm the unsigned IPA step creates `build/AETHER.ipa`.
3. Confirm the IPA artifact appears in the run.
4. Add Apple signing secrets if an installable IPA is required.
5. Rerun and verify the signed IPA with `codesign` and IPA contents.

## Signing requirements

An installable iPhone IPA requires Apple signing. Do not paste credentials into chat or commit them. Configure encrypted repository secrets such as:

- `IOS_CERTIFICATE_BASE64`
- `IOS_CERTIFICATE_PASSWORD`
- `IOS_PROVISIONING_PROFILE_BASE64`
- `IOS_TEAM_ID`
- `IOS_BUNDLE_ID`

The Apple Developer account must have the matching App ID and provisioning profile. A free Personal Team profile has device and expiration restrictions; a paid Apple Developer account supports the normal registered-device, TestFlight, or App Store signing paths.

## Important limitation

The original `GHOSTxASR/AETHER` repository is an Android project. This repository is a separate, incomplete native Swift/iOS port. It is not possible to obtain a real iOS IPA by simply compiling the Android source. The iOS source must compile first, and platform-specific features still require implementation and testing.

## Useful links

- Repository: https://github.com/mahin6161-dotcom/AETHER-iOS
- Actions: https://github.com/mahin6161-dotcom/AETHER-iOS/actions
- Workflow file: https://github.com/mahin6161-dotcom/AETHER-iOS/blob/main/.github/workflows/ios-build.yml
- Latest failed run: https://github.com/mahin6161-dotcom/AETHER-iOS/actions/runs/49732704990

## Handoff instruction

Start by checking out `main`, inspect the latest failed Actions run, fix the next compiler error in the existing Swift implementation, commit, and push. Do not report an IPA as complete until a GitHub Actions run visibly shows a successful archive, IPA creation, verification, and artifact upload. Do not call an unsigned IPA installable.
