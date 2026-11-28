import 'package:demo/src/demo_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';

void main() {
  patrolTest('Scenario: The app launches on the maker collective', ($) async {
    await $.pumpWidgetAndSettle(const DemoApp());

    expect($('Northstar Maker Collective'), findsOneWidget);
  });
}
