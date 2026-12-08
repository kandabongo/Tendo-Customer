import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/constants/api.dart';
import 'package:fuodz/models/shared_ride.dart';
import 'package:fuodz/models/shared_route.dart';
import 'package:fuodz/requests/shared_ride.request.dart';

/// ROUTE-BASED SHARED RIDES (customer) — model/contract tests.
/// They assert the Flutter models parse the ACTUAL backend M1–M3 response fields
/// (SharedRouteDiscoveryController + the route booking branch), that fares and
/// distances come ONLY from the server, that a straight-line fallback is
/// disclosed, and that missing/null values never throw.
void main() {
  group('SharedRoute (discovery present() shape)', () {
    final json = {
      "id": 12,
      "name": "City ↔ Airport",
      "code": "CC-AIR",
      "direction": "one_way",
      "origin": {"label": "City", "latitude": -15.41, "longitude": 28.28},
      "destination": {"label": "Airport", "latitude": -15.43, "longitude": 28.45},
      "operating_hours": {"mon": [["06:00", "20:00"]]},
      "fare_strategy": "distance",
      "estimated_fare": 10,
      "currency_id": 1,
      "max_seats": 4,
      "available_seats": 3,
      "status": "active",
      "bookable": true,
      "stops": [
        {"id": 40, "name": "A", "latitude": -15.41, "longitude": 28.28, "sequence": 0, "is_pickup": true, "is_dropoff": false},
        {"id": 41, "name": "B", "latitude": -15.42, "longitude": 28.30, "sequence": 1, "is_pickup": true, "is_dropoff": true},
        {"id": 42, "name": "C", "latitude": -15.43, "longitude": 28.45, "sequence": 2, "is_pickup": false, "is_dropoff": true},
      ],
    };

    test('parses core fields, stops and availability', () {
      final r = SharedRoute.fromJson(json);
      expect(r.id, 12);
      expect(r.name, "City ↔ Airport");
      expect(r.isOneWay, true);
      expect(r.isActive, true);
      expect(r.bookable, true);
      expect(r.maxSeats, 4);
      expect(r.availableSeats, 3);
      expect(r.origin.label, "City");
      expect(r.destination.label, "Airport");
      expect(r.stops.length, 3);
    });

    test('pickup/drop-off stop lists honour role flags and order', () {
      final r = SharedRoute.fromJson(json);
      expect(r.pickupStops.map((s) => s.id).toList(), [40, 41]); // A, B
      expect(r.dropoffStops.map((s) => s.id).toList(), [41, 42]); // B, C
      // ordered by sequence
      expect(r.pickupStops.first.sequence, 0);
    });

    test('stop role flags default to true when omitted', () {
      final s = SharedRouteStop.fromJson({"id": 1, "name": "X"});
      expect(s.isPickup, true);
      expect(s.isDropoff, true);
    });

    test('null / empty json never throws', () {
      final r = SharedRoute.fromJson(null);
      expect(r.id, 0);
      expect(r.bookable, false);
      expect(r.stops, isEmpty);
    });
  });

  group('SharedRoute search result', () {
    test('parses suggested stops + estimated fare', () {
      final r = SharedRoute.fromJson({
        "id": 5,
        "name": "R",
        "bookable": true,
        "estimated_fare": 25,
        "suggested_pickup_stop": {"id": 40, "name": "A", "sequence": 0},
        "suggested_dropoff_stop": {"id": 42, "name": "C", "sequence": 2},
      });
      expect(r.suggestedPickupStop?.id, 40);
      expect(r.suggestedDropoffStop?.id, 42);
      expect(r.searchEstimatedFare, 25);
    });
  });

  group('SharedRouteQuote (server-authoritative)', () {
    test('parses a distance fare with google source', () {
      final q = SharedRouteQuote.fromJson({
        "route_id": 12,
        "pickup_stop": {"id": 40, "name": "A"},
        "dropoff_stop": {"id": 42, "name": "C"},
        "fare": 30,
        "fare_strategy": "distance",
        "fare_source": "google",
        "distance_km": 4,
        "available_seats": 3,
        "status": "active",
        "bookable": true,
      });
      expect(q.fare, 30);
      expect(q.isDistanceBased, true);
      expect(q.isStraightLineFallback, false);
      expect(q.hasDistance, true);
      expect(q.distanceKm, 4);
      expect(q.bookable, true);
      expect(q.hasSeats, true);
    });

    test('discloses a straight-line fallback', () {
      final q = SharedRouteQuote.fromJson({
        "fare": 18.5,
        "fare_strategy": "distance",
        "fare_source": "straight_line_fallback",
        "distance_km": 1.7,
        "available_seats": 2,
        "status": "active",
        "bookable": true,
      });
      expect(q.isStraightLineFallback, true);
    });

    test('full capacity -> hasSeats false', () {
      final q = SharedRouteQuote.fromJson({"fare": 20, "available_seats": 0, "bookable": true});
      expect(q.hasSeats, false);
    });

    test('suspended / not bookable carries a message', () {
      final q = SharedRouteQuote.fromJson({
        "bookable": false,
        "status": "temporarily_unavailable",
        "message": "This route is not accepting bookings right now.",
      });
      expect(q.bookable, false);
      expect(q.status, "temporarily_unavailable");
      expect(q.message, contains("not accepting"));
    });

    test('null / string-coerced values never throw', () {
      final q = SharedRouteQuote.fromJson(null);
      expect(q.fare, 0);
      expect(q.bookable, false);
      final q2 = SharedRouteQuote.fromJson({"fare": "12.50", "distance_km": "3.2"});
      expect(q2.fare, 12.5);
      expect(q2.distanceKm, 3.2);
    });
  });

  group('SharedRideBooking — route booking fields', () {
    test('parses the route booking branch response', () {
      final b = SharedRideBooking.fromJson({
        "success": true,
        "route_based": true,
        "pooled": false,
        "needs_offer": false,
        "shared_trip_id": 88,
        "passenger_id": 211,
        "shared_route_id": 12,
        "pickup_stop_id": 40,
        "dropoff_stop_id": 42,
        "fare": {"amount": 30, "strategy": "distance", "source": "google", "distance_km": 4},
      });
      expect(b.success, true);
      expect(b.routeBased, true);
      expect(b.sharedTripId, 88);
      expect(b.passengerId, 211);
      expect(b.sharedRouteId, 12);
      expect(b.pickupStopId, 40);
      expect(b.dropoffStopId, 42);
      expect(b.routeFareAmount, 30);
      expect(b.routeFareSource, "google");
      expect(b.routeFareDistanceKm, 4);
      expect(b.isStraightLineFallback, false);
    });

    test('route booking with a fallback fare is disclosed', () {
      final b = SharedRideBooking.fromJson({
        "success": true,
        "route_based": true,
        "shared_trip_id": 90,
        "fare": {"amount": 18.5, "strategy": "distance", "source": "straight_line_fallback", "distance_km": 1.7},
      });
      expect(b.isStraightLineFallback, true);
      expect(b.routeFareAmount, 18.5);
    });

    test('a failed route booking exposes success=false + message', () {
      final b = SharedRideBooking.fromJson({"success": false, "message": "Drop-off must be after pickup along the route."});
      expect(b.success, false);
      expect(b.message, contains("after pickup"));
    });

    test('flexible booking still parses (no route fields)', () {
      final b = SharedRideBooking.fromJson({
        "success": true,
        "pooled": true,
        "shared_trip_id": 7,
        "passenger_id": 9,
        "fare": {"passenger_fare": 36},
      });
      expect(b.routeBased, false);
      expect(b.pooled, true);
      expect(b.fare.passengerFare, 36);
    });
  });

  group('Route feature-flag gate (discovery index)', () {
    test('both gates on (genuine routes payload) -> enabled', () {
      expect(SharedRideRequest.routesEnabledFrom({"routes": []}), isTrue);
      expect(
          SharedRideRequest.routesEnabledFrom({
            "routes": [
              {"id": 1, "name": "R"}
            ]
          }),
          isTrue);
    });
    test('routes gate off -> disabled', () {
      expect(
          SharedRideRequest.routesEnabledFrom(
              {"routesEnabled": false, "routes": []}),
          isFalse);
    });
    test('parent Shared Rides off -> disabled', () {
      expect(
          SharedRideRequest.routesEnabledFrom({"enabled": false, "message": "x"}),
          isFalse);
    });
    test('malformed / null -> disabled', () {
      expect(SharedRideRequest.routesEnabledFrom(null), isFalse);
      expect(SharedRideRequest.routesEnabledFrom("nope"), isFalse);
      expect(SharedRideRequest.routesEnabledFrom({"foo": "bar"}), isFalse);
    });
  });

  group('Client-side pickup/drop-off order validation (UX pre-check)', () {
    final a = SharedRouteStop(id: 40, sequence: 0);
    final b = SharedRouteStop(id: 41, sequence: 1);
    test('one-way: forward order valid, reversed invalid', () {
      expect(SharedRoute.stopsOrderValid(oneWay: true, pickup: a, dropoff: b), isTrue);
      expect(SharedRoute.stopsOrderValid(oneWay: true, pickup: b, dropoff: a), isFalse);
    });
    test('same stop invalid', () {
      expect(SharedRoute.stopsOrderValid(oneWay: true, pickup: a, dropoff: a), isFalse);
      expect(SharedRoute.stopsOrderValid(oneWay: false, pickup: a, dropoff: a), isFalse);
    });
    test('two-way: either order valid', () {
      expect(SharedRoute.stopsOrderValid(oneWay: false, pickup: b, dropoff: a), isTrue);
    });
    test('missing selection invalid', () {
      expect(SharedRoute.stopsOrderValid(oneWay: true, pickup: null, dropoff: b), isFalse);
      expect(SharedRoute.stopsOrderValid(oneWay: true, pickup: a, dropoff: null), isFalse);
    });
  });

  group('API endpoint contracts', () {
    test('route discovery + booking endpoints are correct', () {
      expect(Api.sharedRoutes, "/taxi/shared/routes");
      expect(Api.sharedRoutesSearch, "/taxi/shared/routes/search");
      expect(Api.sharedRideBook, "/taxi/shared/book");
      // path builders used by the request layer
      expect("${Api.sharedRoutes}/12/quote", "/taxi/shared/routes/12/quote");
      expect("${Api.sharedRoutes}/12/stops", "/taxi/shared/routes/12/stops");
    });
  });
}
