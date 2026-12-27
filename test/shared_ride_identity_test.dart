import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/models/shared_trip_status.dart';
import 'package:fuodz/services/local_storage.service.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/utils/shared_ride_identity.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const fixed = SharedRideIdentity.fixed(
      routeName: "Chelston to town", boardAt: "Chelston", getOffAt: "Town Centre");

  group('resolveSharedRideIdentity', () {
    test('nothing known -> null, shown as neutral "Shared ride" (not flexible)', () {
      final id = resolveSharedRideIdentity();
      expect(id, isNull);
      final k = sharedRideKindFor(id);
      expect(k.title, "Shared ride");
      expect(k.isFixedRoute, isFalse);
      expect(k.title, isNot("Flexible shared ride"));
    });

    test('stored fixed route survives a reopen with no caller info', () {
      final id = resolveSharedRideIdentity(stored: fixed);
      expect(id!.fixedRoute, isTrue);
      expect(id.kind.title, "Fixed route · Chelston to town");
      expect(id.kind.subtitle, "Board at Chelston, get off at Town Centre");
    });

    test('server wins over a wrong caller/stored value', () {
      final id = resolveSharedRideIdentity(
          server: const SharedRideIdentity.flexible(), caller: fixed, stored: fixed);
      expect(id!.fixedRoute, isFalse);
      expect(id.kind.title, "Flexible shared ride");
    });

    test('server fixed without names is filled from what the phone knows', () {
      final id = resolveSharedRideIdentity(
          server: const SharedRideIdentity.fixed(), stored: fixed);
      expect(id!.kind.title, "Fixed route · Chelston to town");
    });

    test('caller wins over stored', () {
      final id = resolveSharedRideIdentity(
          caller: const SharedRideIdentity.flexible(), stored: fixed);
      expect(id!.fixedRoute, isFalse);
    });

    test('a fixed route with unknown name is still a fixed route', () {
      final id = resolveSharedRideIdentity(caller: const SharedRideIdentity.fixed());
      expect(id!.kind.isFixedRoute, isTrue);
      expect(id.kind.title, "Fixed route");
    });
  });

  group('server status parsing', () {
    test('old backend without ride_kind -> no identity', () {
      final s = SharedTripStatus.fromJson({"outcome": "searching"});
      expect(s.identity, isNull);
    });

    test('ride_kind flexible', () {
      final s = SharedTripStatus.fromJson({"outcome": "assigned", "ride_kind": "flexible"});
      expect(s.identity, const SharedRideIdentity.flexible());
    });

    test('ride_kind fixed_route with route and stop names', () {
      final s = SharedTripStatus.fromJson({
        "outcome": "assigned",
        "ride_kind": "fixed_route",
        "route": {
          "id": 1,
          "name": "Chelston to town",
          "pickup_stop": {"id": 3, "name": "Chelston"},
          "dropoff_stop": {"id": 4, "name": "Town Centre"},
        },
      });
      expect(s.identity, fixed);
    });

    test('ride_kind fixed_route with route null is still fixed', () {
      final s = SharedTripStatus.fromJson(
          {"outcome": "searching", "ride_kind": "fixed_route", "route": null});
      expect(s.identity!.fixedRoute, isTrue);
      expect(s.identity!.routeName, isNull);
    });

    test('unknown ride_kind value is ignored, never guessed', () {
      final s = SharedTripStatus.fromJson({"outcome": "searching", "ride_kind": "other"});
      expect(s.identity, isNull);
    });
  });

  group('Corporate mode', () {
    test('shared_route -> fixed with stop names', () {
      final id = identityForCorporateMode(kCorporateModeSharedRoute,
          boardAt: "Chelston", getOffAt: "Town Centre");
      expect(id!.fixedRoute, isTrue);
      expect(id.kind.subtitle, "Board at Chelston, get off at Town Centre");
    });

    test('shared_flexible -> flexible', () {
      expect(identityForCorporateMode(kCorporateModeSharedFlexible),
          const SharedRideIdentity.flexible());
    });

    test('taxi or unknown -> null', () {
      expect(identityForCorporateMode(kCorporateModeTaxi), isNull);
      expect(identityForCorporateMode(null), isNull);
    });
  });

  group('json + store', () {
    test('round trip', () {
      expect(SharedRideIdentity.fromJson(fixed.toJson()), fixed);
      expect(SharedRideIdentity.fromJson(const SharedRideIdentity.flexible().toJson()),
          const SharedRideIdentity.flexible());
      expect(SharedRideIdentity.fromJson({"route_name": "x"}), isNull);
      expect(SharedRideIdentity.fromJson("junk"), isNull);
    });

    test('saved per trip id and read back after "reopen"', () async {
      SharedPreferences.setMockInitialValues({});
      LocalStorageService.prefs = null;
      await SharedRideIdentityStore.save(41, fixed);
      await SharedRideIdentityStore.save(42, const SharedRideIdentity.flexible());
      LocalStorageService.prefs = null; // simulate app restart
      expect(await SharedRideIdentityStore.load(41), fixed);
      expect(await SharedRideIdentityStore.load(42), const SharedRideIdentity.flexible());
      expect(await SharedRideIdentityStore.load(43), isNull);
      expect(await SharedRideIdentityStore.load(null), isNull);
    });
  });
}
