# refuge_stream

Tenant-neutral group-call package for Refuge apps. Labels, titles, and colors
arrive through `RefugeStreamConfig` and `RefugeStreamThemeData`. A
`StreamTokenProvider` mints `RefugeStreamToken` values (member or guest invite)
the same way a Serverpod token endpoint would. `RefugeStreamFeatureGate` does
not construct a call client when group calls are disabled.

This package does not embed a live GetStream SDK or any credentials. Publish to
`pub.refugesite.com` is a later step and is not part of the 0.1.0 source drop.
