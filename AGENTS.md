# watt-home-status agent rules

Agents read this file before changing the app. It records the checks that decide whether a change is good, so a change can be judged by running them rather than by reading the diff alone.

## What this repo is

- `android/`: the Watt Home Android app and home-screen widgets (Kotlin, Jetpack Compose, Glance). The sideload APK is `android/app/release/watt-home-status.apk`.
- `status.json`: the public feed the app reads. The Watt status bot rewrites it several times a day. Those commits change nothing else.

## Checks

From the repository root:

```bash
./tools/check.sh
```

It checks that `status.json` parses as a JSON object and that no signing material is tracked, then runs `./gradlew testDebugUnitTest assembleDebug` with Kotlin compiler warnings as errors. It needs JDK 17+ and the Android SDK (`ANDROID_HOME`, or `sdk.dir` in `android/local.properties`). `WATT_CHECK_SKIP_ANDROID=1` runs only the repo rules.

Compiler warnings are errors (`allWarningsAsErrors = true` in `android/app/build.gradle.kts`). Fix the cause. Do not add `@Suppress(...)`, `//noinspection` or `tools:ignore`.

Install the pre-push hook once per clone. It does not change git config:

```bash
ln -sfn "$(git rev-parse --show-toplevel)/tools/hooks/pre-push" "$(git rev-parse --git-path hooks)/pre-push"
```

It runs `tools/check.sh` before a push. A push that changes only `status.json` or Markdown runs the repo rules only. `git push --no-verify` skips it once.

## Changing the app

- Every bug fix gets a unit test that fails before the fix and passes after it, in `android/app/src/test/`. Name the test after the bug.
- Run `./tools/check.sh` before committing, and report its result.
- Prove the change against what the user sees. Unit tests cover parsing, layout maths and refresh policy, not how a widget looks on a phone. For a widget or screen change, say what still needs checking on a phone, and ask for a screenshot rather than guessing at sizes, spacing or colours.
- Keep `status.json` keys backward compatible: installed apps read the feed, and `HomeStatusParser` ignores unknown keys.

## Secrets and releases

- Never commit `android/keystore.properties`, `*.jks` or `*.keystore`, and never commit a GivEnergy API token. The token stays on each phone.
- Bump `versionCode` and `versionName` in `android/app/build.gradle.kts` when the app changes.
- GitHub Actions (`.github/workflows/android-release.yml`) runs the unit tests and builds the signed APK. Do not change its signing checks.

## Rule enforcement

| Rule | What enforces it |
| --- | --- |
| `status.json` is valid JSON | `tools/check.sh` |
| No signing material in git | `.gitignore`; `tools/check.sh` fails if one is tracked |
| Zero Kotlin compiler warnings | `allWarningsAsErrors = true`; `tools/check.sh` and CI |
| Checks pass before a push | `tools/hooks/pre-push`, when installed |
| Every bug fix has a regression test | Judgment |
| Widget and screen look checked on a real phone | Judgment; ask for a screenshot |
