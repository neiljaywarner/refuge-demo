import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:marionette_flutter/marionette_flutter.dart';

import 'src/demo_shell.dart';

void main() {
  var hasBinding = false;
  try {
    WidgetsBinding.instance;
    hasBinding = true;
  } catch (_) {
    hasBinding = false;
  }
  if (!hasBinding) {
    if (kDebugMode) {
      MarionetteBinding.ensureInitialized();
    } else {
      WidgetsFlutterBinding.ensureInitialized();
    }
  }
  if (kIsWeb) {
    SemanticsBinding.instance.ensureSemantics();
  }
  runApp(const DemoApp());
}
