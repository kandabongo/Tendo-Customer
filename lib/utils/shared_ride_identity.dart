import 'dart:convert';

import 'package:fuodz/services/local_storage.service.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/utils/shared_ride_kind.dart';

/// SHARED RIDES — what kind of shared ride a trip is (fixed route or flexible),
/// kept so the trip never loses that identity when it is reopened later
/// (tracking screen, trip history, Corporate trip list).
///
/// Sources, strongest first:
///  1. the server (`ride_kind` / `route` on the trip-status response, sent by
///     backends that have the additive route-identity change);
///  2. the screen that opened the trip and knows it (booking screens,
///     Corporate trip list — Corporate gets `mode` from the server);
///  3. what this phone saved when the trip was booked.
/// When none of them knows, the trip is shown as a neutral "Shared ride" and
/// is never guessed to be flexible.
class SharedRideIdentity {
  final bool fixedRoute;
  final String? routeName;
  final String? boardAt;
  final String? getOffAt;

  const SharedRideIdentity({
    required this.fixedRoute,
    this.routeName,
    this.boardAt,
    this.getOffAt,
  });

  const SharedRideIdentity.flexible()
      : fixedRoute = false,
        routeName = null,
        boardAt = null,
        getOffAt = null;

  const SharedRideIdentity.fixed({this.routeName, this.boardAt, this.getOffAt})
      : fixedRoute = true;

  SharedRideKind get kind => sharedRideKind(
        routeName: fixedRoute ? routeName : null,
        boardAt: fixedRoute ? boardAt : null,
        getOffAt: fixedRoute ? getOffAt : null,
        fixedRoute: fixedRoute,
      );

  /// Fill blanks in this identity from [other] when both describe the same
  /// kind of ride (e.g. server says fixed but has no stop names yet).
  SharedRideIdentity mergedWith(SharedRideIdentity? other) {
    if (other == null || other.fixedRoute != fixedRoute) return this;
    String? pick(String? a, String? b) =>
        (a != null && a.trim().isNotEmpty) ? a : b;
    return SharedRideIdentity(
      fixedRoute: fixedRoute,
      routeName: pick(routeName, other.routeName),
      boardAt: pick(boardAt, other.boardAt),
      getOffAt: pick(getOffAt, other.getOffAt),
    );
  }

  Map<String, dynamic> toJson() => {
        "fixed_route": fixedRoute,
        "route_name": routeName,
        "board_at": boardAt,
        "get_off_at": getOffAt,
      };

  static SharedRideIdentity? fromJson(dynamic j) {
    if (j is! Map) return null;
    final f = j["fixed_route"];
    if (f is! bool) return null;
    String? s(dynamic v) => v == null ? null : "$v";
    return SharedRideIdentity(
      fixedRoute: f,
      routeName: s(j["route_name"]),
      boardAt: s(j["board_at"]),
      getOffAt: s(j["get_off_at"]),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SharedRideIdentity &&
      other.fixedRoute == fixedRoute &&
      other.routeName == routeName &&
      other.boardAt == boardAt &&
      other.getOffAt == getOffAt;

  @override
  int get hashCode => Object.hash(fixedRoute, routeName, boardAt, getOffAt);
}

/// Neutral label for a shared trip whose kind nobody knows.
const SharedRideKind kUnknownSharedRideKind =
    SharedRideKind("Shared ride", null, false);

/// Pick the identity to show. Pure; unit-tested.
SharedRideIdentity? resolveSharedRideIdentity({
  SharedRideIdentity? server,
  SharedRideIdentity? caller,
  SharedRideIdentity? stored,
}) {
  if (server != null) return server.mergedWith(caller).mergedWith(stored);
  if (caller != null) return caller.mergedWith(stored);
  return stored;
}

/// Label for an identity, neutral when unknown.
SharedRideKind sharedRideKindFor(SharedRideIdentity? identity) =>
    identity?.kind ?? kUnknownSharedRideKind;

/// Identity of a company-paid shared trip from its server `mode`.
/// Taxi or an unknown mode -> null (never guessed).
SharedRideIdentity? identityForCorporateMode(String? mode,
    {String? routeName, String? boardAt, String? getOffAt}) {
  if (mode == kCorporateModeSharedRoute) {
    return SharedRideIdentity.fixed(
        routeName: routeName, boardAt: boardAt, getOffAt: getOffAt);
  }
  if (mode == kCorporateModeSharedFlexible) {
    return const SharedRideIdentity.flexible();
  }
  return null;
}

/// Saved on this phone when a shared ride is booked, keyed by shared trip id.
/// Cleared with the rest of local storage on logout.
class SharedRideIdentityStore {
  static const String _prefix = "shared_ride_identity_v1:";

  static Future<void> save(int? tripId, SharedRideIdentity identity) async {
    if (tripId == null) return;
    try {
      final prefs = await LocalStorageService.getPrefs();
      await prefs.setString("$_prefix$tripId", jsonEncode(identity.toJson()));
    } catch (_) {
      // best effort: labels fall back to the server or "Shared ride"
    }
  }

  static Future<SharedRideIdentity?> load(int? tripId) async {
    if (tripId == null) return null;
    try {
      final prefs = await LocalStorageService.getPrefs();
      final raw = prefs.getString("$_prefix$tripId");
      if (raw == null) return null;
      return SharedRideIdentity.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }
}
