// Match the workspace Flutter SDK import on older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'src/run_club_app.dart';

const String _clubApiBaseUrl = String.fromEnvironment(
  'CLUB_API_BASE_URL',
  defaultValue: defaultRunClubApiBaseUrl,
);

/// Entrypoint for the live Lakeside Run Club demo web app.
void main() => runApp(const RunClubApp(baseUrl: _clubApiBaseUrl));
