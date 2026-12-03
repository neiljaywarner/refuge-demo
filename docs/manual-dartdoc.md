# Manual Dartdoc preview and publishing

This publishes a static API reference, not a package. Registry releases are
tracked in [#15](https://github.com/neiljaywarner/refuge-demo/issues/15).

## Decision: publish only reviewed, versioned API output

Generate docs for one approved package from the exact release source. Keep
generated output out of Git and out of the Flutter app build. Publish under an
immutable `<package>/<version>/` directory on a separate, already authorized
static hosting prefix. This keeps old links working and makes a docs upload
independent of demo deployments. An SPA fallback is not a docs destination: it
can return HTTP 200 for a missing HTML page.

## Build and preview

Use a clean checkout of the source for the version being documented. The commands
below use `refuge_core` and `0.1.0` as an example; confirm the version in the
package manifest before building. Run `flutter pub get` from the workspace root
with the project's Flutter SDK, then from the same root:

```bash
scratch="$(mktemp -d)"
package=refuge_core
version=0.1.0
output="$scratch/preview/dartdoc/$package/$version"

PUB_CACHE="$scratch/tools" dart pub global activate dartdoc 9.0.11
(
  cd "packages/$package"
  PUB_CACHE="$scratch/tools" dart pub global run dartdoc:dartdoc \
    --no-include-source --validate-links --output "$output"
)
```

Use the standalone generator: `dart doc` with Dart 3.14 emits implementation
blocks by default and does not accept `--no-include-source`. Check the generator
output for zero warnings and errors. Review the rendered README, the exported
API (including `index.json`), and the files intended for upload. Suppressing
implementation blocks does not sanitize doc comments, README content, or links.
Exclude private packages, internal details, and secrets from any public artifact.

Serve only the generated preview tree in a second terminal (replace the path
with the `scratch` value printed by `printf '%s\n' "$scratch"`):

```bash
python3 -m http.server 8769 --bind 127.0.0.1 --directory "<scratch>/preview"
```

Run these checks against the preview. For a live upload, repeat them with `base`
set to the final version URL, including its trailing slash. The title and CSS
checks catch a false HTTP 200 from another site's fallback.

```bash
set -e -o pipefail
base="http://127.0.0.1:8769/dartdoc/refuge_core/0.1.0/"
curl -fsS "$base" | grep -F '<title>refuge_core - Dart API docs</title>'
curl -fsS "${base}refuge_core/" | grep -F '<title>refuge_core library'
curl -fsS "${base}refuge_core/RefugeDemoApiClient-class.html" \
  | grep -F '<title>RefugeDemoApiClient class'
curl -fsS -o /dev/null -w '%{content_type}\n' "${base}static-assets/styles.css" \
  | grep -F 'text/css'
curl -fsS -o /dev/null -w '%{content_type}\n' "${base}static-assets/docs.dart.js" \
  | grep -F 'javascript'
curl -fsS "${base}index.json" | python3 -m json.tool >/dev/null
```

Open the landing page, follow a member link, and try search. Check that the
version matches the release and that API pages do not show an **Implementation**
section. Stop the loopback server after review.

## Manual upload

No live destination is configured by this guide. If no existing, authorized
static prefix has been verified, stop at the local preview. Do not create a
destination or change DNS, demo assets, or routes to make a publish succeed.

Once an operator confirms the destination, stage only the contents of `output`
using that host's existing publish process. Promote to a previously unused
`<package>/<version>/` path; if that version already exists, do not overwrite
it. Verify the live URL and representative pages/assets using the checks above,
and record the release commit and verified URL. If verification fails, withdraw
only the new staged version; leave older versions and existing sites alone.
