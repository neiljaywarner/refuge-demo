import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'src/platform_guest.dart';
import 'src/tee_sheet.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Keep the sheet in the accessibility tree so a second browser and
  // Maestro can read the tee times without an extra click.
  SemanticsBinding.instance.ensureSemantics();
  runApp(GolfClubApp(guest: createPlatformGuestStore()));
}
