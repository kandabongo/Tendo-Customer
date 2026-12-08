import 'package:fuodz/constants/api.dart';
import 'package:fuodz/models/api_response.dart';
import 'package:fuodz/models/delivery_address.dart';
import 'package:fuodz/models/shared_ride.dart';
import 'package:fuodz/models/shared_route.dart';
import 'package:fuodz/models/shared_trip_status.dart';
import 'package:fuodz/services/http.service.dart';

/// SHARED RIDES — customer API. All calls are server-authoritative; the backend
/// returns {enabled:false} when the feature is off, which the UI honours.
class SharedRideRequest extends HttpService {
  /// Transparent per-passenger quote + pooling preview.
  Future<SharedRideQuote> quote({
    required DeliveryAddress pickup,
    required DeliveryAddress dropoff,
    required int vehicleTypeId,
    int seats = 1,
  }) async {
    final apiResult = await post(Api.sharedRideQuote, {
      "pickup": "${pickup.latitude},${pickup.longitude}",
      "dropoff": "${dropoff.latitude},${dropoff.longitude}",
      "vehicle_type_id": vehicleTypeId,
      "seats": seats,
    });
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood || apiResponse.body is Map) {
      return SharedRideQuote.fromJson(
        apiResponse.body is Map
            ? Map<String, dynamic>.from(apiResponse.body)
            : null,
      );
    }
    throw apiResponse.message ?? "Unable to get a shared ride quote";
  }

  /// Create a shared booking: the customer's own order + match/create trip.
  Future<SharedRideBooking> book({
    required DeliveryAddress pickup,
    required DeliveryAddress dropoff,
    required int vehicleTypeId,
    required int paymentMethodId,
    int seats = 1,
  }) async {
    final apiResult = await post(Api.sharedRideBook, {
      "pickup": {
        "lat": pickup.latitude,
        "lng": pickup.longitude,
        "address": pickup.address,
      },
      "dropoff": {
        "lat": dropoff.latitude,
        "lng": dropoff.longitude,
        "address": dropoff.address,
      },
      "vehicle_type_id": vehicleTypeId,
      "payment_method_id": paymentMethodId,
      "seats": seats,
    });
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood || apiResponse.body is Map) {
      final booking = SharedRideBooking.fromJson(
        apiResponse.body is Map
            ? Map<String, dynamic>.from(apiResponse.body)
            : null,
      );
      if (!booking.success) {
        throw booking.message ?? apiResponse.message ?? "Shared booking failed";
      }
      return booking;
    }
    throw apiResponse.message ?? "Shared booking failed";
  }

  /// Raw-params quote — used by the taxi booking view model, which already
  /// holds pickup/dropoff coordinates and the selected vehicle type.
  Future<SharedRideQuote> quoteRaw({
    required double pickupLat,
    required double pickupLng,
    required double dropoffLat,
    required double dropoffLng,
    required int vehicleTypeId,
    int seats = 1,
  }) async {
    final apiResult = await post(Api.sharedRideQuote, {
      "pickup": "$pickupLat,$pickupLng",
      "dropoff": "$dropoffLat,$dropoffLng",
      "vehicle_type_id": vehicleTypeId,
      "seats": seats,
    });
    final apiResponse = ApiResponse.fromResponse(apiResult);
    return SharedRideQuote.fromJson(
      apiResponse.body is Map
          ? Map<String, dynamic>.from(apiResponse.body)
          : null,
    );
  }

  /// Raw-params book — mirrors [book] but takes primitives from the taxi VM,
  /// so the existing private-taxi address/vehicle types are not coupled in.
  Future<SharedRideBooking> bookRaw({
    required double pickupLat,
    required double pickupLng,
    String? pickupAddress,
    required double dropoffLat,
    required double dropoffLng,
    String? dropoffAddress,
    required int vehicleTypeId,
    required int paymentMethodId,
    int seats = 1,
  }) async {
    final apiResult = await post(Api.sharedRideBook, {
      "pickup": {"lat": pickupLat, "lng": pickupLng, "address": pickupAddress},
      "dropoff": {
        "lat": dropoffLat,
        "lng": dropoffLng,
        "address": dropoffAddress,
      },
      "vehicle_type_id": vehicleTypeId,
      "payment_method_id": paymentMethodId,
      "seats": seats,
    });
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood || apiResponse.body is Map) {
      final booking = SharedRideBooking.fromJson(
        apiResponse.body is Map
            ? Map<String, dynamic>.from(apiResponse.body)
            : null,
      );
      if (!booking.success) {
        throw booking.message ?? apiResponse.message ?? "Shared booking failed";
      }
      return booking;
    }
    throw apiResponse.message ?? "Shared booking failed";
  }

  /// Poll the dispatch outcome for a trip the customer booked onto
  /// (searching | assigned | no_driver). Server-authoritative; restricted to a
  /// rider on that trip. Returns `searching` on any transient read failure so the
  /// UI keeps waiting rather than falsely reporting no driver.
  Future<SharedTripStatus> tripStatus(int tripId) async {
    try {
      final apiResult = await get("${Api.sharedRideTrip}/$tripId/status");
      final apiResponse = ApiResponse.fromResponse(apiResult);
      if (apiResponse.body is Map) {
        return SharedTripStatus.fromJson(Map<String, dynamic>.from(apiResponse.body));
      }
    } catch (_) {}
    return SharedTripStatus(outcome: "searching");
  }

  /// Customer cancels their own seat (frees it; no charge was raised).
  Future<ApiResponse> cancel(int passengerId) async {
    final apiResult = await post(
      "${Api.sharedRidePassenger}/$passengerId/cancel",
      {},
    );
    return ApiResponse.fromResponse(apiResult);
  }

  // ===================== ROUTE-BASED SHARED RIDES =========================
  // All server-authoritative. When routesEnabled is OFF the backend middleware
  // returns {routesEnabled:false, routes:[]}; these helpers degrade to empty /
  // not-bookable rather than throwing, so the UI simply hides the feature.

  /// Browse all customer-visible fixed routes (drafts excluded server-side).
  Future<List<SharedRoute>> routes() async {
    final apiResult = await get(Api.sharedRoutes);
    final apiResponse = ApiResponse.fromResponse(apiResult);
    final body = apiResponse.body;
    if (body is Map && body["routes"] is List) {
      return (body["routes"] as List)
          .whereType<Map>()
          .map((e) => SharedRoute.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return <SharedRoute>[];
  }

  /// Whether the route layer is usable for this app session. Routes require BOTH
  /// server flags: the parent Shared Rides gate AND the routes gate. The discovery
  /// index returns {enabled:false} when Shared Rides is off, {routesEnabled:false,
  /// routes:[]} when only routes are off, and {routes:[...]} when both are on.
  /// So routes are enabled ONLY when a genuine routes payload comes back and
  /// neither gate reported itself off.
  Future<bool> routesEnabled() async {
    try {
      final apiResult = await get(Api.sharedRoutes);
      final apiResponse = ApiResponse.fromResponse(apiResult);
      return routesEnabledFrom(apiResponse.body);
    } catch (_) {
      return false;
    }
  }

  /// Pure, side-effect-free gate parser (unit-testable without a network call).
  /// Routes are usable ONLY when both server gates are on, which the discovery
  /// index signals by returning a genuine {routes:[...]} payload with neither
  /// gate reporting itself off.
  static bool routesEnabledFrom(dynamic body) {
    if (body is! Map) return false;
    if (body["enabled"] == false) return false; // parent Shared Rides off
    if (body["routesEnabled"] == false) return false; // routes gate off
    return body["routes"] is List; // genuine routes payload => on
  }

  /// One route with its stops, operating hours and current availability.
  Future<SharedRoute?> routeDetails(int routeId) async {
    final apiResult = await get("${Api.sharedRoutes}/$routeId");
    final apiResponse = ApiResponse.fromResponse(apiResult);
    final body = apiResponse.body;
    if (body is Map && body["route"] is Map) {
      return SharedRoute.fromJson(Map<String, dynamic>.from(body["route"]));
    }
    return null;
  }

  /// The active stops of a route, in corridor order.
  Future<List<SharedRouteStop>> routeStops(int routeId) async {
    final apiResult = await get("${Api.sharedRoutes}/$routeId/stops");
    final apiResponse = ApiResponse.fromResponse(apiResult);
    final body = apiResponse.body;
    if (body is Map && body["stops"] is List) {
      return (body["stops"] as List)
          .whereType<Map>()
          .map((e) => SharedRouteStop.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return <SharedRouteStop>[];
  }

  /// Find routes serving a pickup→destination pair (each carries a suggested
  /// pickup/drop-off stop + an estimated fare).
  Future<List<SharedRoute>> searchRoutes({
    required double pickupLat,
    required double pickupLng,
    required double destinationLat,
    required double destinationLng,
  }) async {
    final apiResult = await post(Api.sharedRoutesSearch, {
      "pickup_latitude": pickupLat,
      "pickup_longitude": pickupLng,
      "destination_latitude": destinationLat,
      "destination_longitude": destinationLng,
    });
    final apiResponse = ApiResponse.fromResponse(apiResult);
    final body = apiResponse.body;
    if (body is Map && body["routes"] is List) {
      return (body["routes"] as List)
          .whereType<Map>()
          .map((e) => SharedRoute.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return <SharedRoute>[];
  }

  /// Server-authoritative fare + availability for a chosen pickup/drop-off pair.
  /// The app sends ONLY the stop ids — never a fare or distance.
  Future<SharedRouteQuote> routeQuote({
    required int routeId,
    required int pickupStopId,
    required int dropoffStopId,
  }) async {
    final apiResult = await post("${Api.sharedRoutes}/$routeId/quote", {
      "pickup_stop_id": pickupStopId,
      "dropoff_stop_id": dropoffStopId,
    });
    final apiResponse = ApiResponse.fromResponse(apiResult);
    return SharedRouteQuote.fromJson(
      apiResponse.body is Map
          ? Map<String, dynamic>.from(apiResponse.body)
          : null,
    );
  }

  /// Confirm a route booking. Reuses the shared booking endpoint with a
  /// shared_route_id + stop ids; the fare is recomputed server-side (any client
  /// price is ignored). vehicleTypeId is optional (backend picks a default).
  Future<SharedRideBooking> bookRoute({
    required int routeId,
    required int pickupStopId,
    required int dropoffStopId,
    required int paymentMethodId,
    int seats = 1,
    int? vehicleTypeId,
  }) async {
    final payload = <String, dynamic>{
      "shared_route_id": routeId,
      "pickup_stop_id": pickupStopId,
      "dropoff_stop_id": dropoffStopId,
      "payment_method_id": paymentMethodId,
      "seats": seats,
    };
    if (vehicleTypeId != null) {
      payload["vehicle_type_id"] = vehicleTypeId;
    }
    final apiResult = await post(Api.sharedRideBook, payload);
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood || apiResponse.body is Map) {
      final booking = SharedRideBooking.fromJson(
        apiResponse.body is Map
            ? Map<String, dynamic>.from(apiResponse.body)
            : null,
      );
      if (!booking.success) {
        throw booking.message ?? apiResponse.message ?? "Route booking failed";
      }
      return booking;
    }
    throw apiResponse.message ?? "Route booking failed";
  }
}
