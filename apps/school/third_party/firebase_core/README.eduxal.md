# firebase_core 5.3.0, vendored without Windows

Copied unchanged from pub.dev except: the `windows` platform entry and folder are removed (and the
example and tests). On Windows the pub package downloads the Firebase C++ SDK at build time, and
Eduxal does not use Firebase on Windows (push is Android and iOS only). apps/school/pubspec.yaml
points dependency_overrides at this folder. To update: copy the new pub version over this folder
and remove the same parts again.
