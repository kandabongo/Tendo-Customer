import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/models/shared_route.dart';
import 'package:fuodz/view_models/shared_route_booking.vm.dart';
import 'package:fuodz/views/pages/taxi/widgets/shared/shared_route_suggestion.dart';

SharedRoute route(int id, double fare, {bool bookable = true, bool stops = true}) {
  return SharedRoute.fromJson({
    "id": id,
    "name": "Route $id",
    "bookable": bookable,
    "estimated_fare": fare,
    if (stops) "suggested_pickup_stop": {"id": id * 10 + 1, "name": "Chelston", "latitude": -15.36, "longitude": 28.38},
    if (stops) "suggested_dropoff_stop": {"id": id * 10 + 2, "name": "Town Centre", "latitude": -15.41, "longitude": 28.28},
    "stops": [],
  });
}

void main() {
  group('routeSearchKey', () {
    test('null until pickup and destination are both known', () {
      expect(routeSearchKey(null, 28.3, -15.4, 28.2), isNull);
      expect(routeSearchKey(-15.3, 28.3, -15.4, null), isNull);
    });

    test('same key for tiny GPS jitter, new key when a point really moves', () {
      final a = routeSearchKey(-15.365821, 28.385261, -15.416712, 28.283301);
      final b = routeSearchKey(-15.365824, 28.385264, -15.416709, 28.283298);
      final c = routeSearchKey(-15.370000, 28.385261, -15.416712, 28.283301);
      expect(a, b);
      expect(a, isNot(c));
    });
  });

  group('visibleSuggestions', () {
    test('only routes with both suggested stops, bookable first, cheapest first, max 2', () {
      final list = visibleSuggestions([
        route(1, 30),
        route(2, 25, bookable: false),
        route(3, 20),
        route(4, 10, stops: false),
        route(5, 22),
      ]);
      expect(list.map((r) => r.id).toList(), [3, 5]);
    });

    test('empty when nothing matches', () {
      expect(visibleSuggestions([]), isEmpty);
    });
  });

  group('stopById', () {
    final stops = [
      SharedRouteStop.fromJson({"id": 11, "name": "Chelston"}),
      SharedRouteStop.fromJson({"id": 12, "name": "Town Centre"}),
    ];
    test('finds the suggested stop', () {
      expect(SharedRouteBookingViewModel.stopById(stops, 12)?.name, "Town Centre");
    });
    test('null for unknown or missing id (customer chooses manually)', () {
      expect(SharedRouteBookingViewModel.stopById(stops, 99), isNull);
      expect(SharedRouteBookingViewModel.stopById(stops, null), isNull);
    });
  });
}
