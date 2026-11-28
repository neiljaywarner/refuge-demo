# Firebase Test Lab for the neutral demo

One physical device: Pixel 11 Pro Fold, Firebase Test Lab model `yogi`, API 37, portrait, English. If that model and API are rejected, the runner retries once on Pixel 10 Pro Fold, model `rango`, API 36. It does not fan out to a matrix.

Firebase Test Lab shuts down on 30 September 2027. The replacement is Developer Device Platform (`gcloud beta device-run`). `tool/firebase_test_lab_support.dart` keeps the gcloud flags behind `DeviceFarmBackend` so the just recipes can stay put when that backend is filled in. The Developer Device Platform backend refuses to run today.

> Test all things; hold fast what is good. — 1 Thessalonians 5:21

> Tiny Prayer: Lord, let this one device run show what is true, and keep the people who open the demo safe.

## Mac, before `just ftl`

- Cloud SDK **417 or newer**, then `gcloud auth login`. The runner reads `gcloud version` and stops when the major version is older than 417.
- Android SDK (`ANDROID_HOME`) with build-tools. The runner prefers `aapt2 dump packagename`. Legacy `aapt dump badging` still counts when it prints `package: name='...'` and exits 1 on a framework icon.
- JDK 17. The app module compiles with Java 17. A newer JDK that still targets 17 is fine for the compile.
- Flutter 3.47.7, the same version CI uses.
- `dart pub global activate patrol_cli 4.8.0` and `$HOME/.pub-cache/bin` on `PATH`. That CLI matches `patrol` 4.10.0. The repo justfile already prepends that bin directory.
- A **new neutral GCP project**. Do not reuse another product's Firebase project. Enable `testing.googleapis.com` and `toolresults.googleapis.com`.
- Spark (no-cost) quota is about **five physical device runs a day**. One smoke uses one of those.
- `export FTL_PROJECT_ID=<that project's id>`.
- Optional: `export FTL_RESULTS_BUCKET=<bucket the project owns>`. A `gs://` prefix is stripped. Without it, gcloud uses the default Test Lab bucket.

## Commands

From the repo root:

```bash
just ftl-dry     # print patrol + gcloud, call neither
just ftl-build   # patrol build android, then refuse a package other than com.refugesite.demo
just ftl         # build, check the package, upload
```

`just ftl` runs:

```text
gcloud firebase test android run --type instrumentation --use-orchestrator \
  --environment-variables clearPackageData=true \
  --device model=yogi,version=37,locale=en,orientation=portrait \
  --timeout 15m --project "$FTL_PROJECT_ID"
```

The app APK and the test APK paths are included. Orchestrator is always on, including for this single smoke, so a later second test gets a fresh process.

`just patrol-android` is the local device or emulator path. `just ftl` is the cloud path. `.github/workflows/ftl.yml` is manual dispatch only. It skips, and stays green, when `FTL_PROJECT_ID` or both auth methods are still empty. Auth prefers Workload Identity (`GCP_WORKLOAD_IDENTITY_PROVIDER` and `GCP_SERVICE_ACCOUNT`) and falls back to the `FIREBASE_SERVICE_ACCOUNT` secret.
