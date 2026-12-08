/// ROUTE-BASED SHARED RIDES (customer) — models for the admin-managed fixed
/// routes the backend exposes via the discovery API. Every field is nullable and
/// null-safe parsed (a missing/null value never throws), mirroring the existing
/// shared-ride models. The backend is authoritative: the app only renders what
/// these carry (fares, availability, stop order) and never computes its own.
library;

double _d(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

double? _dn(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

int _i(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toInt();
  return int.tryParse("$v") ?? 0;
}

int? _inOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  return int.tryParse("$v");
}

/// A single designated pickup/drop-off point on a route corridor.
class SharedRouteStop {
  final int id;
  final String name;
  final double latitude;
  final double longitude;
  final int sequence;
  final bool isPickup;
  final bool isDropoff;

  SharedRouteStop({
    this.id = 0,
    this.name = "",
    this.latitude = 0,
    this.longitude = 0,
    this.sequence = 0,
    this.isPickup = true,
    this.isDropoff = true,
  });

  factory SharedRouteStop.fromJson(Map<String, dynamic>? json) {
    final j = json ?? {};
    return SharedRouteStop(
      id: _i(j["id"]),
      name: "${j["name"] ?? ""}",
      latitude: _d(j["latitude"]),
      longitude: _d(j["longitude"]),
      sequence: _i(j["sequence"]),
      isPickup: j["is_pickup"] != false,
      isDropoff: j["is_dropoff"] != false,
    );
  }
}

/// A terminus label + coordinates (origin or destination of a route).
class RouteEndpoint {
  final String? label;
  final double? latitude;
  final double? longitude;

  RouteEndpoint({this.label, this.latitude, this.longitude});

  factory RouteEndpoint.fromJson(Map<String, dynamic>? json) {
    final j = json ?? {};
    return RouteEndpoint(
      label: j["label"]?.toString(),
      latitude: _dn(j["latitude"]),
      longitude: _dn(j["longitude"]),
    );
  }
}

/// An admin-managed fixed route as the customer sees it. `status` is one of
/// active / temporarily_unavailable / coming_soon (server-decided). `bookable`
/// is the single source of truth for whether booking is allowed right now.
class SharedRoute {
  final int id;
  final String name;
  final String? code;
  final String? direction; // one_way | two_way
  final RouteEndpoint origin;
  final RouteEndpoint destination;
  final String? corridorPolyline;
  final dynamic operatingHours; // raw map as stored; shown read-only
  final String? fareStrategy; // flat | per_stop | zone | distance
  final double estimatedFare; // route base fare (indicative only)
  final int? currencyId;
  final int maxSeats;
  final int availableSeats;
  final String status;
  final bool bookable;
  final List<SharedRouteStop> stops;

  // Only present on search results (route suggested for a pickup→destination).
  final SharedRouteStop? suggestedPickupStop;
  final SharedRouteStop? suggestedDropoffStop;
  final double? searchEstimatedFare;

  SharedRoute({
    this.id = 0,
    this.name = "",
    this.code,
    this.direction,
    RouteEndpoint? origin,
    RouteEndpoint? destination,
    this.corridorPolyline,
    this.operatingHours,
    this.fareStrategy,
    this.estimatedFare = 0,
    this.currencyId,
    this.maxSeats = 0,
    this.availableSeats = 0,
    this.status = "coming_soon",
    this.bookable = false,
    this.stops = const [],
    this.suggestedPickupStop,
    this.suggestedDropoffStop,
    this.searchEstimatedFare,
  })  : origin = origin ?? RouteEndpoint(),
        destination = destination ?? RouteEndpoint();

  factory SharedRoute.fromJson(Map<String, dynamic>? json) {
    final j = json ?? {};
    final stopsRaw = j["stops"];
    final stops = stopsRaw is List
        ? stopsRaw
            .whereType<Map>()
            .map((e) => SharedRouteStop.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <SharedRouteStop>[];
    return SharedRoute(
      id: _i(j["id"]),
      name: "${j["name"] ?? ""}",
      code: j["code"]?.toString(),
      direction: j["direction"]?.toString(),
      origin: j["origin"] is Map
          ? RouteEndpoint.fromJson(Map<String, dynamic>.from(j["origin"]))
          : RouteEndpoint(),
      destination: j["destination"] is Map
          ? RouteEndpoint.fromJson(Map<String, dynamic>.from(j["destination"]))
          : RouteEndpoint(),
      corridorPolyline: j["corridor_polyline"]?.toString(),
      operatingHours: j["operating_hours"],
      fareStrategy: j["fare_strategy"]?.toString(),
      estimatedFare: _d(j["estimated_fare"]),
      currencyId: _inOrNull(j["currency_id"]),
      maxSeats: _i(j["max_seats"]),
      availableSeats: _i(j["available_seats"]),
      status: "${j["status"] ?? "coming_soon"}",
      bookable: j["bookable"] == true,
      stops: stops,
      suggestedPickupStop: j["suggested_pickup_stop"] is Map
          ? SharedRouteStop.fromJson(
              Map<String, dynamic>.from(j["suggested_pickup_stop"]))
          : null,
      suggestedDropoffStop: j["suggested_dropoff_stop"] is Map
          ? SharedRouteStop.fromJson(
              Map<String, dynamic>.from(j["suggested_dropoff_stop"]))
          : null,
      searchEstimatedFare: _dn(j["estimated_fare"]),
    );
  }

  /// Pure client-side stop-order check (UX pre-validation only; the backend is
  /// authoritative and re-validates). Pickup and drop-off must differ, and on a
  /// one-way corridor the drop-off must come after the pickup in sequence.
  static bool stopsOrderValid({
    required bool oneWay,
    required SharedRouteStop? pickup,
    required SharedRouteStop? dropoff,
  }) {
    if (pickup == null || dropoff == null) return false;
    if (pickup.id == dropoff.id) return false;
    if (oneWay) return pickup.sequence < dropoff.sequence;
    return true;
  }

  bool get isOneWay => direction == "one_way";
  bool get isActive => status == "active";
  bool get isComingSoon => status == "coming_soon";
  bool get isTemporarilyUnavailable => status == "temporarily_unavailable";

  /// Active stops that may be boarded / alighted, in corridor order.
  List<SharedRouteStop> get pickupStops =>
      (stops.where((s) => s.isPickup).toList()
        ..sort((a, b) => a.sequence.compareTo(b.sequence)));

  List<SharedRouteStop> get dropoffStops =>
      (stops.where((s) => s.isDropoff).toList()
        ..sort((a, b) => a.sequence.compareTo(b.sequence)));
}

/// Server-authoritative fare + availability for a chosen pickup/drop-off pair,
/// exactly as `POST /taxi/shared/routes/{route}/quote` returns it. The app NEVER
/// computes a fare or distance of its own — it only displays these values.
class SharedRouteQuote {
  final int? routeId;
  final SharedRouteStop? pickupStop;
  final SharedRouteStop? dropoffStop;
  final double fare;
  final String? fareStrategy;
  final String? fareSource; // google | straight_line_fallback | flat | fare_table | ...
  final double? distanceKm;
  final int? currencyId;
  final int availableSeats;
  final String status;
  final bool bookable;
  final String? message;

  SharedRouteQuote({
    this.routeId,
    this.pickupStop,
    this.dropoffStop,
    this.fare = 0,
    this.fareStrategy,
    this.fareSource,
    this.distanceKm,
    this.currencyId,
    this.availableSeats = 0,
    this.status = "coming_soon",
    this.bookable = false,
    this.message,
  });

  factory SharedRouteQuote.fromJson(Map<String, dynamic>? json) {
    final j = json ?? {};
    return SharedRouteQuote(
      routeId: _inOrNull(j["route_id"]),
      pickupStop: j["pickup_stop"] is Map
          ? SharedRouteStop.fromJson(Map<String, dynamic>.from(j["pickup_stop"]))
          : null,
      dropoffStop: j["dropoff_stop"] is Map
          ? SharedRouteStop.fromJson(Map<String, dynamic>.from(j["dropoff_stop"]))
          : null,
      fare: _d(j["fare"]),
      fareStrategy: j["fare_strategy"]?.toString(),
      fareSource: j["fare_source"]?.toString(),
      distanceKm: _dn(j["distance_km"]),
      currencyId: _inOrNull(j["currency_id"]),
      availableSeats: _i(j["available_seats"]),
      status: "${j["status"] ?? "coming_soon"}",
      bookable: j["bookable"] == true,
      message: j["message"]?.toString(),
    );
  }

  /// The fare came from a straight-line estimate because Google road distance
  /// was unavailable — the UI must disclose this to the customer.
  bool get isStraightLineFallback => fareSource == "straight_line_fallback";

  /// This is a true road-distance-based fare (disclose the measured distance).
  bool get isDistanceBased => fareStrategy == "distance";

  bool get hasDistance => distanceKm != null && distanceKm! > 0;
  bool get hasSeats => availableSeats > 0;
}
