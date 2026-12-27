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

## Offline and live changes (stage 2)

- **Saved answers.** What pages read (schools, people, staff, departments, roles and access, curriculum tree, countries,
  tickets, billing lists, review and AI run lists, testimonials, hiring) is kept in one SQLite file per user and server
  (`lib/offline/`). Pages open from it at once, offline too, then update quietly. Paged lists stay paged; only pages opened
  are saved. Web keeps answers in memory only.
- **Changes, not reloads.** System sends a tiny signal (type, id, action; never row contents) over one hibernating WebSocket
  (`services/system/src/signals.ts`). The Console marks only the saved answers it names as stale and the open page loads those
  again through the normal API. Reconnecting sends the last sequence number; a gap too old marks everything stale. No polling
  while connected; with no socket it polls `/system/signals/poll` slowly (60 s, doubling to 10 min); on an older server answers
  simply expire after a minute. A signal that fails never fails the write.
- **Access.** A change of roles, relations, departments or staff status wipes the saved answers and asks `/system/me` again.
  Sign-out, a session that ended, or another account signing in delete the file (and every other user's file). No tokens are stored.
- **Writes stay online.** Offline, writes (money, roles, deletes included) are refused at once with "You are offline" and never
  queued. A small "Offline · saved 3 min ago" sign shows; tap it to check the connection.
- **Lessons** (lessons, notes, questions, images, videos, files) are not saved unless Profile > *Save lessons offline* is on
  (off by default, 300 MB limit, shows space used, *Clear saved lessons*; turning it off deletes them).

### Requests per route (measured by `test/offline/offline_test.dart`)

Walk: overview, schools, one school, back to schools, staff, one person, curriculum, overview again, with no changes in between.

| Route | Before | After (first visit) | After (revisit) |
| --- | --- | --- | --- |
| Overview (account, access, totals) | 3 | 3 | 0 |
| Schools list | 1 | 1 | 0 |
| One school | 1 | 1 | 0 |
| Back to schools | 1 | 0 | 0 |
| Staff list | 1 | 1 | 0 |
| One person | 1 | 1 | 0 |
| Curriculum list | 1 | 1 | 0 |
| Overview again | 3 | 0 | 0 |
| **Whole walk** | **12** | **8** | **0 list requests** |

Add the live socket: one ticket request and one WebSocket connection per sign-in (keep-alive pings are answered without waking
the Durable Object), then a change costs one refetch of just what changed.
