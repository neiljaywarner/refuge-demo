import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'src/platform_guest.dart';
import 'src/schedule.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Keep RSVPs in the accessibility tree so a second browser and Maestro
  // can read the counts without an extra click.
  SemanticsBinding.instance.ensureSemantics();
  runApp(RunClubApp(guest: createPlatformGuestStore()));
}
