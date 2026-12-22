import 'package:fuodz/constants/api.dart';
import 'package:fuodz/models/api_response.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/services/http.service.dart';

/// Thrown when the backend reports Corporate is switched off ({enabled:false}).
class CorporateDisabledException implements Exception {
  @override
  String toString() => "Corporate accounts are not available yet.";
}

/// TENDO CORPORATE — customer API. The server prices every trip and checks every rule; the app
/// only displays what it returns and never sends a fare.
class CorporateRequest extends HttpService {
  Map<String, dynamic> _body(ApiResponse r) =>
      r.body is Map ? Map<String, dynamic>.from(r.body) : <String, dynamic>{};

  /// Unwraps {success, data} and turns {enabled:false} into [CorporateDisabledException].
  dynamic _data(dynamic apiResult, String fallbackError) {
    final r = ApiResponse.fromResponse(apiResult);
    final body = _body(r);
    if (body["enabled"] == false) throw CorporateDisabledException();
    if (r.allGood && body["success"] != false) return body["data"];
    throw (body["message"] ?? r.message ?? fallbackError).toString();
  }

  /// True when Corporate is switched on for this platform (used to show the menu entry).
  Future<bool> isEnabled() async {
    try {
      final r = ApiResponse.fromResponse(await get(Api.corporateMe));
      final body = _body(r);
      return r.allGood && body["enabled"] != false && body["success"] != false;
    } catch (_) {
      return false;
    }
  }

  Future<List<CorporateMembership>> memberships() async {
    final data = _data(await get(Api.corporateMe), "Could not load your company accounts");
    return (data is List ? data : const []).map((e) => CorporateMembership.fromJson(e)).toList();
  }

  Future<List<CorporateInvitation>> invitations() async {
    final data = _data(await get(Api.corporateInvitations), "Could not load invitations");
    return (data is List ? data : const []).map((e) => CorporateInvitation.fromJson(e)).toList();
  }

  Future<void> acceptInvitation(int memberId) async {
    _data(await post("${Api.corporateInvitations}/$memberId/accept", {}), "Could not accept the invitation");
  }

  Future<CorporateAllowance> allowance(int companyId) async {
    final data = _data(await get("${Api.corporateCompanies}/$companyId/my-allowance"), "Could not load your allowance");
    return CorporateAllowance.fromJson(data);
  }

  /// Body for quote / book. Coordinates and ids only — never a price.
  static Map<String, dynamic> tripBody({
    required String mode,
    double? pickupLat,
    double? pickupLng,
    String? pickupAddress,
    double? dropoffLat,
    double? dropoffLng,
    String? dropoffAddress,
    int? vehicleTypeId,
    int? sharedRouteId,
    int? pickupStopId,
    int? dropoffStopId,
  }) {
    final body = <String, dynamic>{"mode": mode};
    if (mode == "shared_route") {
      body["shared_route_id"] = sharedRouteId;
      body["pickup_stop_id"] = pickupStopId;
      body["dropoff_stop_id"] = dropoffStopId;
    } else {
      body["pickup"] = {"lat": pickupLat, "lng": pickupLng, "address": pickupAddress};
      body["dropoff"] = {"lat": dropoffLat, "lng": dropoffLng, "address": dropoffAddress};
      body["vehicle_type_id"] = vehicleTypeId;
    }
    return body;
  }

  Future<CorporateQuote> quote(int companyId, Map<String, dynamic> trip) async {
    final data = _data(
      await post("${Api.corporateCompanies}/$companyId/transport/quote", trip),
      "Could not get a fare",
    );
    return CorporateQuote.fromJson(data);
  }

  Future<CorporateBooking> book(
    int companyId,
    Map<String, dynamic> trip, {
    required String idempotencyKey,
    String? scheduledFor,
  }) async {
    final body = Map<String, dynamic>.from(trip)..["idempotency_key"] = idempotencyKey;
    if (scheduledFor != null) body["scheduled_for"] = scheduledFor;
    final data = _data(
      await post("${Api.corporateCompanies}/$companyId/transport/bookings", body),
      "Booking failed. No charge was made.",
    );
    return CorporateBooking.fromJson(data);
  }

  Future<List<CorporateBooking>> myBookings(int companyId, {int page = 1}) async {
    final data = _data(
      await get("${Api.corporateCompanies}/$companyId/transport/bookings/mine", queryParameters: {"page": page}),
      "Could not load your trips",
    );
    final rows = data is Map ? data["data"] : data;
    return (rows is List ? rows : const []).map((e) => CorporateBooking.fromJson(e)).toList();
  }

  Future<CorporateBooking> cancel(int bookingId) async {
    final data = _data(await post("${Api.corporateBookings}/$bookingId/cancel", {}), "Could not cancel this trip");
    return CorporateBooking.fromJson(data);
  }

  // ---------------------------------------------------------------- approvers

  Future<List<CorporateApprovalRequest>> pendingApprovals(int companyId) async {
    final data = _data(await get("${Api.corporateCompanies}/$companyId/approvals"), "Could not load approvals");
    return (data is List ? data : const []).map((e) => CorporateApprovalRequest.fromJson(e)).toList();
  }

  Future<void> approve(int requestId, {String? note}) async {
    _data(await post("${Api.corporateApprovals}/$requestId/approve", {"note": note}), "Could not approve");
  }

  Future<void> reject(int requestId, String reason) async {
    _data(await post("${Api.corporateApprovals}/$requestId/reject", {"reason": reason}), "Could not reject");
  }

  Future<List<CorporateFareOverrun>> fareOverruns(int companyId) async {
    final data = _data(
      await get("${Api.corporateCompanies}/$companyId/transport/fare-overruns", queryParameters: {"status": "pending"}),
      "Could not load fare changes",
    );
    return (data is List ? data : const []).map((e) => CorporateFareOverrun.fromJson(e)).toList();
  }

  Future<void> decideFareOverrun(int overrunId, {required bool approve, String? reason}) async {
    _data(
      await post("${Api.corporateFareOverruns}/$overrunId/${approve ? "approve" : "reject"}", {"reason": reason}),
      "Could not save the decision",
    );
  }

  // ---------------------------------------------------------------- recurring journeys

  Future<List<CorporateRecurringJourney>> recurring(int companyId) async {
    final data = _data(await get("${Api.corporateCompanies}/$companyId/transport/recurring"), "Could not load regular trips");
    return (data is List ? data : const []).map((e) => CorporateRecurringJourney.fromJson(e)).toList();
  }

  Future<void> createRecurring(
    int companyId,
    Map<String, dynamic> trip, {
    required String journeyType,
    required List<int> days,
    required String pickupTime,
    String? startsOn,
    String? endsOn,
  }) async {
    final body = Map<String, dynamic>.from(trip)
      ..["journey_type"] = journeyType
      ..["days"] = days
      ..["pickup_time"] = pickupTime;
    if (startsOn != null) body["starts_on"] = startsOn;
    if (endsOn != null) body["ends_on"] = endsOn;
    _data(await post("${Api.corporateCompanies}/$companyId/transport/recurring", body), "Could not save the regular trip");
  }

  Future<void> deactivateRecurring(int journeyId) async {
    _data(await post("${Api.corporateRecurring}/$journeyId/deactivate", {}), "Could not stop the regular trip");
  }
}
