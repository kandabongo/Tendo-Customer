import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/models/shared_ride.dart';
import 'package:fuodz/utils/shared_fare_display.dart';

/// SHARED RIDES (customer) — regression for the pilot pricing bug (2026-12-12):
/// Private and Shared showed the same price because the Book button kept the
/// PRIVATE `taxi/order/summary` total in Shared mode. In Shared mode the only
/// price may be the server `taxi/shared/quote` passenger fare.
SharedRideQuote _quote({
  bool enabled = true,
  double gross = 45,
  double passengerFare = 36,
  String? message,
}) =>
    SharedRideQuote.fromJson({
      "enabled": enabled,
      "poolable": false,
      "pooling_discount_pct": 20,
      if (message != null) "message": message,
      "fare": {
        "base_fare": 5,
        "distance_fare": 20,
        "time_fare": 20,
        "fare_gross": gross,
        "pooling_discount": gross - passengerFare,
        "passenger_fare": passengerFare,
        "direct_distance": 10,
        "direct_minutes": 20,
      },
    });

void main() {
  group('bookTotal', () {
    test('Shared mode shows the server shared fare, not the private total', () {
      final total = SharedFareDisplay.bookTotal(
        sharedMode: true,
        privateTotal: 45,
        quote: _quote(passengerFare: 36),
      );
      expect(total, 36);
      expect(total, isNot(45));
    });

    test('Shared mode with no quote shows nothing (never the private price)', () {
      expect(
        SharedFareDisplay.bookTotal(sharedMode: true, privateTotal: 45, quote: null),
        isNull,
      );
    });

    test('Shared mode with a disabled / failed quote shows nothing', () {
      expect(
        SharedFareDisplay.bookTotal(
            sharedMode: true, privateTotal: 45, quote: _quote(enabled: false)),
        isNull,
      );
      // Backend "Could not price this route right now." -> no fare block.
      final failed = SharedRideQuote.fromJson(
          {"enabled": true, "poolable": false, "message": "Could not price this route right now."});
      expect(
        SharedFareDisplay.bookTotal(sharedMode: true, privateTotal: 45, quote: failed),
        isNull,
      );
    });

    test('Private mode is unchanged: the private total, quote ignored', () {
      expect(
        SharedFareDisplay.bookTotal(
            sharedMode: false, privateTotal: 45, quote: _quote(passengerFare: 36)),
        45,
      );
    });
  });

  group('bookSubTotal', () {
    test('Shared mode crosses out the pre-discount fare only when discounted', () {
      expect(
        SharedFareDisplay.bookSubTotal(
            sharedMode: true, privateSubTotal: 99, quote: _quote(gross: 45, passengerFare: 36)),
        45,
      );
      expect(
        SharedFareDisplay.bookSubTotal(
            sharedMode: true, privateSubTotal: 99, quote: _quote(gross: 36, passengerFare: 36)),
        isNull,
      );
    });

    test('Private mode keeps the private subtotal', () {
      expect(
        SharedFareDisplay.bookSubTotal(sharedMode: false, privateSubTotal: 50, quote: null),
        50,
      );
    });
  });

  group('canBook', () {
    test('Shared booking requires a usable quote', () {
      expect(SharedFareDisplay.canBook(sharedMode: true, hasVehicle: true, quote: null), isFalse);
      expect(
          SharedFareDisplay.canBook(
              sharedMode: true, hasVehicle: true, quote: _quote(enabled: false)),
          isFalse);
      expect(SharedFareDisplay.canBook(sharedMode: true, hasVehicle: true, quote: _quote()),
          isTrue);
    });

    test('Private booking only needs a vehicle', () {
      expect(SharedFareDisplay.canBook(sharedMode: false, hasVehicle: true, quote: null), isTrue);
      expect(SharedFareDisplay.canBook(sharedMode: false, hasVehicle: false, quote: null), isFalse);
    });
  });

  group('unavailableReason', () {
    test('null when usable; backend message surfaced otherwise', () {
      expect(SharedFareDisplay.unavailableReason(_quote()), isNull);
      final failed = SharedRideQuote.fromJson(
          {"enabled": true, "message": "Could not price this route right now."});
      expect(SharedFareDisplay.unavailableReason(failed), "Could not price this route right now.");
      expect(SharedFareDisplay.unavailableReason(null), isNotNull);
    });
  });
}
