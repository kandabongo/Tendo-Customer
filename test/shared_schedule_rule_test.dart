import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/utils/shared_schedule_rule.dart';

/// A scheduled trip must never become an immediate shared ride.
void main() {
  test('schedule + shared is blocked with a clear message', () {
    expect(sharedRideScheduleBlock(scheduled: true, shared: true), kSharedNowOnlyMessage);
    expect(kSharedNowOnlyMessage, contains('only be booked for now'));
  });

  test('shared now, and scheduled private taxi, are allowed', () {
    expect(sharedRideScheduleBlock(scheduled: false, shared: true), isNull);
    expect(sharedRideScheduleBlock(scheduled: true, shared: false), isNull);
    expect(sharedRideScheduleBlock(scheduled: false, shared: false), isNull);
  });
}
