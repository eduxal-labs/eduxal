# End-to-end sync tests

These tests talk to a real school engine (eduxal-labs/services) running on this machine. They refuse any address other than localhost.

Start the engine with `wrangler dev` on port 8790 (DEV=1 in system/.dev.vars, migrations applied), then run from apps/school:

    flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/sync_e2e_test.dart
    flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/online_e2e_test.dart

The engine-free tests in `test/` run with plain `flutter test`.
