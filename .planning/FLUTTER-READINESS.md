# Prep404 Flutter Readiness Report

**Date:** 2026-11-01  
**Verdict:** The learner app has the core backend integration needed by the Admin analytics and support work, but it is **not fully acceptance-ready**. Google identity callbacks are misconfigured, and spoken-accessibility, full localization, physical-device, and low-bandwidth checks remain open.

## Verified

| Area | Evidence | Result |
| --- | --- | --- |
| Flutter regressions | Full Flutter suite passed **95/95** after the locale tranche; whole-project Dart analysis reports no issues. | Pass |
| App language | Persistent English/Bangla selection is wired through sign-in, onboarding, profile entry point, consent copy, and the five dashboard navigation labels. Learner support intake/history is translated; full dashboard and profile-body translation remains incomplete. | Partial |
| Startup and layout | The QA-flavor APK rebuilt successfully; BlueStacks showed the sign-in screen and the live language menu changed English → Bangla → English. Widget coverage includes a 320px viewport at 200% text scale and onboarding navigation. Both packages were stopped afterward without clearing app data. | Pass in emulator/widget scope |
| Learner identity binding | Live password-auth QA verified onboarding ownership, mismatched-ID rejection, answer-key hiding, and a persisted ranked attempt. | Pass for password-auth flow |
| Consent-based analytics | Live QA verified consent, app-open, server-scored practice, and corresponding analytics event flow. Events are opt-in, have no pre-consent backfill, and use 12-month retention. | Pass for exercised learner flow |
| Learner support retry | Live API returned 201 on first submit, 200 for identical retry, and 409 for changed payload under the same key. One case and one immutable audit event were verified; temporary QA Auth/profile/support rows were removed. | Pass |
| Admin/backend runtime | Admin `/`, `/analytics`, `/support`, `/staff`, and API `/health` returned HTTP 200. Direct database migration status showed **32 applied, 0 pending**. | Pass for current runtime/schema checks |
| Privacy and audit controls | Live catalog checks found RLS enabled and anon/authenticated SELECT/INSERT denied on learner support, AI reports, analytics consent/events, practice attempts, and staff audit tables. The audit table's no-mutation and no-truncate triggers are present. | Pass for inspected tables |

## Live data snapshot

The 2026-11-01 refresh ran in a PostgreSQL `READ ONLY` transaction and selected aggregate counts only: **2** active super-admins, **11,816** active approved questions, **488** active published exams and **1** draft, **0** exam submissions, **1** scored practice attempt, **1** open support request, **0** AI response reports, **1** enabled analytics consent, **3** retained analytics events, and **0** expired analytics events. The retained events were consent grant, app open, and practice attempted. No learner identifiers or message/response text were selected; the existing BlueStacks QA records were left intact.

## Open acceptance items

1. **Google account linking and callback return.** The live public Auth settings endpoint reports Google enabled, but neither `com.rxxxeron.prep404://login-callback` nor `com.rxxxeron.prep404.qa://login-callback` is in the redirect allowlist. The previous QA OAuth attempt returned to `localhost:3000` instead of the app. Supabase's Flutter reference requires manual identity linking to be enabled for `linkIdentity()`, and its redirect guidance requires the supplied callback to be allow-listed. The public settings endpoint does not expose the manual-linking flag. After project configuration, rerun Google linking/sign-in and verify the callback, learner profile, consent, practice event, and support flow. [Supabase Flutter identity linking](https://supabase.com/docs/reference/dart/auth-linkidentity) · [Supabase redirect URLs](https://supabase.com/docs/guides/auth/redirect-urls)

2. **Spoken accessibility.** Source and widget checks cover semantic labels, keyboard/touch targets, large text, and navigation. On 2026-11-01, Google Speech Recognition & Synthesis was installed from Play Store and selected temporarily as the TTS engine; Android `dumpsys accessibility` confirmed TalkBack bound alongside BlueStacks' existing service while Prep404 Home-to-Plan and Plan-topic-filter navigation were exercised. The original accessibility-service list and unset TTS default were restored, the temporary TTS package was removed, and both Prep404 packages were stopped. This confirms service setup and app navigation, but the session did not capture audio to independently confirm speech output.

3. **Localization.** English/Bangla selection now persists on device and drives sign-in, onboarding, selected profile/privacy labels, and dashboard navigation. Learner support intake and request history now follow Bangla; full dashboard content and profile-body screens remain English-only. Acceptance requires broader translated-flow review and device rendering checks.

4. **Device and network coverage.** No physical-phone acceptance run or controlled low-bandwidth run is recorded. The QA build provides BlueStacks emulator evidence only.

## Readiness decision

The implementation and schema are ready for continued controlled QA against the Admin metrics and support workflows. Do **not** mark the Flutter app fully ready for release or close its acceptance gate until the Supabase identity configuration is corrected and the outstanding device/accessibility/network checks are completed. Existing BlueStacks learner data was not deleted; the support retry test used a separate disposable identity and its exact temporary rows were cleaned up.

## Current execution constraints

- Chrome is signed into `mazev-erse's Org`, which lists `Bepar`, `IELTS_MASTER_TRACKER`, and `mazev-erse's Logbook`; none matches the configured Prep404 project ref `hrgiscymbpqatlzrefrt`. No Auth setting was changed. The user has been asked to switch to the correct account/org, grant project access, or configure Auth directly.
- The Supabase connector is available but not installed in this workspace. A connection suggestion has been sent; its connection state must be confirmed before using it.
- BlueStacks' bundled ADB is now reachable. Both Prep404 production and QA packages are force-stopped, their data was left intact, and the launcher is foreground. TalkBack is disabled, no TTS engine is selected, and the temporary TTS package has been removed.

These constraints do not invalidate the code, tests, live migration status, or API route checks above. They limit only the remaining external configuration and hands-on device acceptance evidence.
