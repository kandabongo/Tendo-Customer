import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/requests/corporate.request.dart';
import 'package:fuodz/utils/corporate_rules.dart';

/// TENDO CORPORATE — customer app rules and parsing (no network).
void main() {
  group('money and labels', () {
    test('formats integer ngwee as Kwacha', () {
      expect(corporateMoney(0), "K0.00");
      expect(corporateMoney(5), "K0.05");
      expect(corporateMoney(12345), "K123.45");
      expect(corporateMoney(123456789), "K1,234,567.89");
      expect(corporateMoney(-2500), "-K25.00");
      expect(corporateMoney(null), "K0.00");
    });

    test('status labels and cancel / final rules mirror the server', () {
      expect(corporateStatusLabel("pending_approval"), "Waiting for manager approval");
      expect(corporateCanCancel("confirmed"), isTrue);
      expect(corporateCanCancel("pending_approval"), isTrue);
      expect(corporateCanCancel("completed"), isFalse);
      expect(corporateCanCancel("authorizing"), isFalse);
      for (final s in ["completed", "cancelled", "rejected", "failed", "expired"]) {
        expect(corporateIsFinal(s), isTrue, reason: s);
      }
      expect(corporateIsFinal("confirmed"), isFalse);
    });

    test('approval reasons from the policy service read as plain words', () {
      expect(corporateApprovalReason("over_max_amount"), "Above the maximum per trip");
      expect(corporateApprovalReason("over_approval_threshold"), contains("needs approval"));
      expect(corporateApprovalReason("approval_required_by_policy"), contains("every trip"));
      expect(corporateApprovalReason("over_budget"), "Over budget");
      expect(corporateApprovalReason("something_new"), "something new");
    });

    test('days summary', () {
      expect(corporateDays([1, 2, 3, 4, 5]), "Weekdays");
      expect(corporateDays([1, 2, 3, 4, 5, 6, 7]), "Every day");
      expect(corporateDays([6, 1]), "Mon, Sat");
    });
  });

  group('scheduling', () {
    test('shared rides cannot be scheduled; taxis can', () {
      expect(corporateScheduleBlock(mode: kCorporateModeSharedFlexible, scheduled: true), contains("only be booked for now"));
      expect(corporateScheduleBlock(mode: kCorporateModeSharedRoute, scheduled: true), isNotNull);
      expect(corporateScheduleBlock(mode: kCorporateModeTaxi, scheduled: true), isNull);
      expect(corporateScheduleBlock(mode: kCorporateModeSharedFlexible, scheduled: false), isNull);
    });

    test('pickup window is 5 minutes to 30 days ahead', () {
      final now = DateTime(2027, 1, 4, 8, 0);
      expect(corporateScheduleWithinWindow(now.add(const Duration(minutes: 4)), now: now), isFalse);
      expect(corporateScheduleWithinWindow(now.add(const Duration(minutes: 5)), now: now), isTrue);
      expect(corporateScheduleWithinWindow(now.add(const Duration(days: 30)), now: now), isTrue);
      expect(corporateScheduleWithinWindow(now.add(const Duration(days: 31)), now: now), isFalse);
    });

    test('server date format', () {
      expect(corporateScheduleString(DateTime(2027, 1, 4, 7, 5)), "2027-01-04 07:05");
    });
  });

  group('trip body never carries a price', () {
    test('taxi / flexible body has coordinates and vehicle only', () {
      final body = CorporateRequest.tripBody(
        mode: kCorporateModeTaxi,
        pickupLat: -15.41, pickupLng: 28.28, pickupAddress: "Cairo Road",
        dropoffLat: -15.38, dropoffLng: 28.32, dropoffAddress: "East Park",
        vehicleTypeId: 3,
      );
      expect(body["mode"], "taxi");
      expect(body["vehicle_type_id"], 3);
      expect((body["pickup"] as Map)["lat"], -15.41);
      for (final k in ["total", "price", "fare", "amount", "fare_minor", "quote_minor", "reserve_minor"]) {
        expect(body.containsKey(k), isFalse, reason: k);
      }
      expect(body.containsKey("shared_route_id"), isFalse);
    });

    test('route body has route and stops only', () {
      final body = CorporateRequest.tripBody(mode: kCorporateModeSharedRoute, sharedRouteId: 9, pickupStopId: 1, dropoffStopId: 3);
      expect(body, {"mode": "shared_route", "shared_route_id": 9, "pickup_stop_id": 1, "dropoff_stop_id": 3});
    });
  });

  group('parsing', () {
    test('membership permissions drive what the employee can do', () {
      final m = CorporateMembership.fromJson({
        "member_id": 7,
        "company": {"id": 2, "name": "Zed Mining", "status": "active"},
        "role": "department_manager",
        "status": "active",
        "branch": {"id": 1, "name": "Lusaka HQ"},
        "department": null,
        "permissions": ["book_services", "approve_bookings"],
      });
      expect(m.company.isActive, isTrue);
      expect(m.canBook, isTrue);
      expect(m.canApprove, isTrue);
      expect(m.canManageMembers, isFalse);
      expect(m.branch, "Lusaka HQ");
      expect(m.department, isNull);

      final suspended = CorporateMembership.fromJson({
        "member_id": 8, "company": {"id": 2, "name": "Z", "status": "active"},
        "status": "suspended", "permissions": [],
      });
      expect(suspended.canBook, isFalse);
    });

    test('booking and quote parse server fields; tolerant of missing ones', () {
      final b = CorporateBooking.fromJson({
        "id": 11, "mode": "shared_flexible", "status": "confirmed", "order_id": 501, "order_code": "ABC123",
        "fare_minor": 7340, "charged_minor": 0, "needs_approval": false, "can_cancel": true,
        "pickup": {"lat": -15.4, "lng": 28.2, "address": "A"}, "dropoff": {"address": "B"},
        "shared_trip_id": 44,
      });
      expect(b.fareMinor, 7340);
      expect(b.sharedTripId, 44);
      expect(b.isTaxi, isFalse);
      expect(b.pickupAddress, "A");
      expect(CorporateBooking.fromJson({"id": "3"}).id, 3);
      expect(CorporateBooking.fromJson(null).status, "");

      final q = CorporateQuote.fromJson({"fare_minor": 7340, "hold_minor": 7340, "eligible": true, "fare": "K73.40"});
      expect(q.fareMinor, 7340);
      expect(q.eligible, isTrue);
    });

    test('allowance, approvals, overruns and recurring parse', () {
      final a = CorporateAllowance.fromJson({
        "company_active": true,
        "eligible": {"transport": true, "assist": false},
        "allowances": [
          {"scope": "member", "service": "transport", "period": "monthly", "limit_minor": 50000, "used_minor": 12000, "remaining_minor": 38000},
          {"scope": "company", "service": "assist", "period": "monthly", "limit_minor": 1, "used_minor": 0, "remaining_minor": 1},
        ],
      });
      expect(a.transportEligible, isTrue);
      expect(a.transportLines.length, 1);
      expect(a.transportLines.first.remainingMinor, 38000);

      final r = CorporateApprovalRequest.fromJson({
        "id": 5, "status": "pending", "amount_minor": 45000, "approval_reasons": ["over_max_amount"],
        "member": {"branch": {"name": "Ndola"}, "department": {"name": "Ops"}},
        "employee": {"name": "Mwila Banda", "phone": "+26096"},
      });
      expect(r.employeeName, "Mwila Banda");
      expect(r.branch, "Ndola");
      expect(r.reasons, ["over_max_amount"]);

      final o = CorporateFareOverrun.fromJson({"id": 2, "booking_id": 9, "status": "pending", "amount": "K12.00"});
      expect(o.isPending, isTrue);

      final j = CorporateRecurringJourney.fromJson({
        "id": 1, "journey_type": "morning", "mode": "taxi", "days": [1, 2, 3, 4, 5], "pickup_time": "07:00", "is_active": true,
      });
      expect(j.days, [1, 2, 3, 4, 5]);
      expect(j.pickupTime, "07:00");
      expect(j.isActive, isTrue);
    });
  });
}
