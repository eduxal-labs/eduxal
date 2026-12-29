# End-to-end sync tests

These tests talk to a real school engine (eduxal-labs/services) running on this machine. They refuse any address other than localhost.

Start the engine with `wrangler dev` on port 8790 (DEV=1 in system/.dev.vars, migrations applied), then run from apps/school:

    flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/sync_e2e_test.dart
    flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/online_e2e_test.dart
    flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/finance_settings_e2e_test.dart
    flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/salaries_e2e_test.dart
    flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/loans_e2e_test.dart
    flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/disputes_e2e_test.dart
    flutter test --dart-define=SYNC=ws://localhost:8790 --dart-define=API=http://localhost:8790 test_e2e/practice_e2e_test.dart

    flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/release_e2e_test.dart

The salaries test follows pay through a bursar, a head teacher and two teachers: pay set, an advance asked, approved and paid out, a run with a charge, approved, paid, and each payslip reaching only its owner (and the refusals said in plain words on the way).

The loans test makes a Test school (so M-Pesa payouts are Simulated and nothing reaches Safaricom) and follows a loan: asked, agreed, accepted, paid out by simulated M-Pesa (prepared by one person, approved by another, sent by the owner with a code), taken from the pay by a run, and what the person sees. The live school's clock is the real one, so only the current month can take an instalment; later months are covered with a clock by services `school/test/loans.mjs`.

The disputes test has two flows: an advance paid by hand that never came (the deduction stops, finance agrees, it is paid again, what was taken comes back as a "Returned:" line) and a loan by simulated M-Pesa (Safaricom's answer, proof, "still not received", an owner decides with a reason and proof).

The release test sends the office screens' actions (finance, records, welfare, Test schools) through the app's sync code.

The practice test stands in for Gemini on port 8797, so it cannot run beside the engine's own e2e or study tests.

The engine-free tests in `test/` run with plain `flutter test`.

## The live classroom, with real sound and pictures

`sfu/` is a small stand-in for Cloudflare Realtime that speaks real WebRTC (Go: `cd test_e2e/sfu && go run .`, port 8796). The engine's test settings already point at it (`SFU_URL`).

1. In services `school/`, `node test/room.mjs` makes a lesson that starts now and prints its address and sign-ins.
2. `flutter build linux --debug -t test_e2e/classroom_app.dart`, then start two copies, each with `ROOM_URL` (address + query), `ROOM_TOKEN` and `ACT` (what it does by itself, for example `mic screen begin let:Amina` and `hand wait-speak mic`). Each prints what it sees every second.

Without a sound card, use PulseAudio null sinks with a different `module-sine` tone for each copy, and record what the other one plays.

## A recorded lesson, with real sound

`test_e2e/watch_app.dart` is the player alone. Serve a folder with `index.json`, `sound.mp3` and `pictures/{pack}`
(services `school/docs/protocol.md`, "Recordings"; the server must answer `Range`) and run it with
`--dart-define=TAPE=http://localhost:8797/w`. On Linux the build needs `libgstreamer1.0-dev` and
`libgstreamer-plugins-base1.0-dev`, and playing needs GStreamer's base and good plugins.
