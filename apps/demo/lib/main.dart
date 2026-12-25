import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:marionette_flutter/marionette_flutter.dart';

import 'src/demo_shell.dart';
import 'src/standalone_entry_config.dart';

void main() {
  var hasBinding = false;
  try {
    WidgetsBinding.instance;
    hasBinding = true;
  } catch (_) {
    hasBinding = false;
  }
  final standalone = StandaloneEntryConfig.resolve();
  if (!hasBinding) {
    if (kDebugMode && !standalone.standaloneMode) {
      MarionetteBinding.ensureInitialized();
    } else {
      WidgetsFlutterBinding.ensureInitialized();
    }
  }
  if (kIsWeb) {
    SemanticsBinding.instance.ensureSemantics();
  }
  runApp(DemoApp(standaloneConfig: standalone));
}
