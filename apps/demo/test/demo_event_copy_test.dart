import 'package:flutter_test/flutter_test.dart';
import 'package:demo/src/demo_event_copy.dart' as demo;

void main() {
  group('shortTimeZoneLabel', () {
    test('returns 2-5 uppercase characters as is', () {
      expect(demo.shortTimeZoneLabel('CST'), 'CST');
      expect(demo.shortTimeZoneLabel('BST'), 'BST');
      expect(demo.shortTimeZoneLabel('  EST  '), 'EST');
    });

    test('returns initials for multiple uppercase words', () {
      expect(demo.shortTimeZoneLabel('Central Standard Time'), 'CST');
      expect(demo.shortTimeZoneLabel('Pacific Standard Time'), 'PST');
    });

    test('returns (Local) for invalid formats', () {
      expect(demo.shortTimeZoneLabel('Central standard time'), '(Local)');
      expect(demo.shortTimeZoneLabel('CST1'), '(Local)');
      expect(demo.shortTimeZoneLabel('A'), '(Local)');
      expect(demo.shortTimeZoneLabel('SingleWord'), '(Local)');
    });
  });

  test('UTC viewers see (Local), not UTC jargon', () {
    expect(demo.shortTimeZoneLabel('UTC'), '(Local)');
    expect(demo.shortTimeZoneLabel('Coordinated Universal Time'), '(Local)');
  });

  group('demoHeadcount', () {
    test('returns correct value for known slotId when not selected', () {
      expect(demo.demoHeadcount('wave-preshow', selected: false), 142);
      expect(demo.demoHeadcount('wave-recap', selected: false), 96);
    });

    test('returns value plus 1 for known slotId when selected', () {
      expect(demo.demoHeadcount('wave-countdown', selected: true), 129);
    });

    test('returns 0 for unknown slotId when not selected', () {
      expect(demo.demoHeadcount('unknown', selected: false), 0);
    });

    test('returns 1 for unknown slotId when selected', () {
      expect(demo.demoHeadcount('unknown', selected: true), 1);
    });
  });
}
