# Technology Register

Every external service Karyab touches, what data it sees, what it costs,
and how to switch it off. Update this file whenever a service is added,
changed or removed. Last reviewed: Phase 33, 2026-12-27.

Rule: the app must keep working (degraded, honestly) with any single
service below switched off. No API key ever ships inside the APK unless
the owner explicitly accepts that risk in writing here.

## 1. Bundesagentur für Arbeit job search (in-app search)

- Purpose: job and Ausbildung search results.
- Endpoint: `https://rest.arbeitsagentur.de/jobboerse/jobsuche-service/pc/v6/jobs`
  with header `X-API-Key: jobboerse-jobsuche`.
- Data sent: search keywords, place name or coordinates the user typed,
  radius, filters. No account, no profile data, no documents.
- Price/quota: free. This is the BA website's own public frontend key,
  NOT a granted partner permission. Risk: BA can block or object;
  in-app search would break.
- Fallback: cached results offline, retry, and a one-tap link to the
  official Jobsuche (`https://www.arbeitsagentur.de/jobsuche`) on the
  error screen (Phase 27). Job detail links already point to the
  official site.
- Disable/replace: remove `JobSearchService` calls and show the official
  Jobsuche link instead. Permission request draft:
  `workspace/karyab/v2/BA-API-PERMISSION-EMAIL-DRAFT.md` (not sent).

## 2. ElevenLabs (development-time voice generation only)

- Purpose: pre-recorded voice guidance clips in Pashto, Dari, Arabic,
  Urdu (1,067 clips bundled in the app, AAC mono 24 kbps since Phase 27).
- Data sent: fixed UI texts only, during development. The app itself
  never calls ElevenLabs at runtime; playback is fully offline.
- Price/licence: clips were generated in Nov-Dec 2026 under the owner's
  paid Creator subscription. Owner to verify the subscription records
  and keep them with the project files; commercial use of generated
  audio is tied to having had a paid plan at generation time.
- Fallback: a fixed text without a clip stays silent until recorded
  (Phase 27 fencing). It never falls back to a cloud voice.
- Disable/replace: delete `assets/audio/` and the prerecorded map;
  voice guidance disappears, everything else works.

## 3. Microsoft Azure Speech TTS (dynamic texts only)

- Purpose: reading aloud texts that cannot be pre-recorded, because
  every job is different (owner decision 2026-12-24). Fenced in
  `TtsService.speakDynamic`: job cards, letter explanations containing
  user data, the generated German letter, typed language names,
  personalised phrase additions, CV contents summary, employer names.
  Fixed UI texts NEVER use Azure.
- Voices: Pashto `ps-AF-GulNawazNeural`, Dari via `fa-IR-FaridNeural`
  (Iranian accent, no fa-AF voice exists), Arabic `ar-SA-HamedNeural`,
  Urdu `ur-PK-AsadNeural`, Turkish `tr-TR-EmelNeural`,
  German `de-DE-KatjaNeural`. Region `westeurope`.
- Data sent: only the dynamic text the user tapped to hear. This can
  contain personal data (names, dates, offices in letter explanations).
  The privacy policy discloses this. Nothing is sent without the tap.
- Price/quota: free tier F0 was claimed at 500k TTS characters/month;
  verify at account setup. No key exists yet, so the feature is
  currently silent.
- Key handling: read from `lib/config/secrets.dart` (gitignored,
  placeholder in CI). WARNING: a key compiled into the APK can be
  extracted and abused. Before public release the owner must choose:
  a small proxy server holding the key, or accept the risk with a
  capped free-tier resource. Decision pending.
- Fallback: no key or no network means silent dynamic voice; text
  stays on screen. Fixed clips are unaffected.
- Disable/replace: empty the key, or delete the Azure branch in
  `tts_service.dart`; `speak()` clip playback keeps working.

## 4. Firebase (deferred, not activated)

- Purpose (planned): optional Google/email sign-in and opt-in cloud
  backup, default off. Guest/local use is the product.
- State: code and dependencies exist; project `karyab-eb2e9` is
  registered to the placeholder package `com.example.karyab`.
  Activation waits for naming day (final name + package rename).
- Data sent today: none for auth/backup (not activated). Firebase
  Analytics was REMOVED in Phase 33 (observer, event logging and the
  dependency): it collected screen views, education level and typed
  job-search city with no consent, against the "data stays on your
  phone" promise. Re-adding analytics needs an explicit opt-in,
  privacy-policy disclosure and a Play Data Safety update first.
- Price/quota: Spark free tier expected to cover launch scale.
- Disable/replace: remove Firebase dependencies and the account screen;
  the app is local-first and loses nothing core.

## 5. GitHub Actions (builds)

- Purpose: debug APK builds (local builds are blocked on the dev VM).
  Workflow `.github/workflows/build-apk.yml`, Flutter 3.47.9, Java 17,
  placeholder `secrets.dart` generated in CI.
- Data sent: source code only. The v2 repository is public; no secrets
  are in it (gitignored `secrets.dart`, no keystore).
- Price/quota: free for public repositories.
- Fallback: any machine with Flutter can build locally.
- Dependabot watches pub + github-actions weekly (Phase 27); review
  PRs manually, never auto-merge.

## 6. BAMF / VHS course links (German courses screen)

- Purpose: links out to official integration-course information.
- Data sent: none from the app; the browser/webview visit itself is
  between the user and those sites.
- Price/quota: free, public information.
- Fallback: remove the links; guides remain in-app.

## 7. Email and share intents (official letters, documents)

- Purpose: sending a generated letter PDF through the user's own mail
  app (`flutter_email_sender`, mailto fallback) and sharing PDFs
  (`share_plus`).
- Data sent: only what the user reviews and confirms; the app has no
  mail server and sends nothing by itself.
- Price/quota: free, OS-level.
- Fallback: save the PDF to Downloads and attach it manually.

## 8. Device speech recognition (dictation)

- Purpose: voice dictation into form fields (`speech_to_text`).
- Data sent: depends on the phone's recognizer; Android may process
  speech on-device or through Google services. The app does not store
  recordings. Disclose in the privacy policy.
- Price/quota: free, OS-level.
- Fallback: typing always works.

## Storage promises (verified Phase 27)

- Profile, documents, saved jobs, tracker and guide progress live in a
  local Drift/SQLite database in app-private storage.
- Android cloud backup and device transfer exclude everything
  (`allowBackup=false`, `data_extraction_rules.xml`,
  `full_backup_content.xml`).
- Generated PDFs go to the app temp directory for sharing; saving to
  the public Downloads folder happens only when the user taps Save.
- Delete-all-data (Privacy screen) clears the database, preferences
  (except language/voice/sound settings), temp files, app
  documents/support files (except the cleared database file) and the
  Downloads PDF copies the app itself saved (recorded at save time;
  Phase 33). The user's own files are never touched.
