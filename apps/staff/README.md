# Eduxal Staff

The staff dashboard (https://app.eduxal.com) as a Flutter app for Android, iOS, Windows, macOS and Linux.
It talks to the System API at https://api.eduxal.com, with the same sections, permissions and addresses as the web dashboard
(`landing-page` repo, `dashboard/`).

- `lib/api.dart` every endpoint, with the answer shapes; `lib/labels.dart` what each status number means.
- `lib/session.dart` who is signed in and what they may do (`session.can` / `canAny`), shared lists.
- `lib/shell.dart` desktop sidebar (collapsible) and phone bottom bar with More; `lib/palette.dart` Ctrl/Cmd+K search.
- `lib/pages/` one file (or a few) per section.
- Shared, app-independent code (API client, theme, formatting, widgets) is in `packages/eduxal_core`, for reuse by the school app.

Run: `flutter run` (add `--dart-define=API=http://localhost:8787` for a local `wrangler dev` API).
Builds: `.github/workflows/staff-app.yml` builds Android, Windows and Linux on every push and publishes the
"Eduxal Staff preview" pre-release (tag `staff-preview`).
