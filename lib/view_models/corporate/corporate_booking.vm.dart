import 'dart:math';

import 'package:flutter/material.dart';
import 'package:fuodz/extensions/context.dart';
import 'package:fuodz/extensions/dynamic.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/delivery_address.dart';
import 'package:fuodz/models/shared_route.dart';
import 'package:fuodz/models/vehicle_type.dart';
import 'package:fuodz/requests/corporate.request.dart';
import 'package:fuodz/requests/order.request.dart';
import 'package:fuodz/requests/shared_ride.request.dart';
import 'package:fuodz/requests/taxi.request.dart';
import 'package:fuodz/services/alert.service.dart';
import 'package:fuodz/services/auth.service.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:fuodz/views/pages/order/taxi_order_details.page.dart';
import 'package:fuodz/views/pages/taxi/shared/shared_ride_tracking.page.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:fuodz/utils/shared_ride_identity.dart';

/// TENDO CORPORATE — book a company-paid trip. The employee picks the trip; the SERVER prices it
/// (fixed taxi fare = the quote), checks company policy, budget and funds, and either confirms,
/// sends it for manager approval, or refuses. The app never sends or computes a fare.
class CorporateBookingViewModel extends MyBaseViewModel {
  CorporateBookingViewModel(BuildContext context, this.membership) {
    viewContext = context;
  }

  final CorporateMembership membership;
  final CorporateRequest _request = CorporateRequest();

  String mode = kCorporateModeTaxi;
  DeliveryAddress? pickup;
  DeliveryAddress? dropoff;
  List<VehicleType> vehicleTypes = [];
  VehicleType? vehicleType;
  bool scheduled = false;
  DateTime? scheduledAt;

  bool routesEnabled = false;
  List<SharedRoute> routes = [];
  SharedRoute? route;
  SharedRouteStop? pickupStop;
  SharedRouteStop? dropoffStop;

  CorporateQuote? quote;
  bool quoting = false;
  bool booking = false;
  String? message;

  /// One key per booking attempt: a retry after a network error returns the same booking.
  String? _attemptKey;

  int get companyId => membership.company.id;

  Future<void> initialise() async {
    setBusy(true);
    try {
      vehicleTypes = await TaxiRequest().getVehicleTypes();
      if (vehicleTypes.isNotEmpty) vehicleType = vehicleTypes.first;
    } catch (error) {
      message = "$error";
    }
    try {
      final shared = SharedRideRequest();
      routesEnabled = await shared.routesEnabled();
      routes = routesEnabled ? (await shared.routes()).where((r) => r.bookable).toList() : [];
    } catch (_) {
      routesEnabled = false;
      routes = [];
    }
    setBusy(false);
    notifyListeners();
  }

  // ---------------------------------------------------------------- selection

  void setMode(String value) {
    if (mode == value) return;
    mode = value;
    if (mode != kCorporateModeTaxi) {
      scheduled = false;
      scheduledAt = null;
    }
    _reset();
  }

  Future<void> pickPickup() async {
    final a = await showDeliveryAddressPicker();
    if (a != null) {
      pickup = a;
      _reset();
    }
  }

  Future<void> pickDropoff() async {
    final a = await showDeliveryAddressPicker();
    if (a != null) {
      dropoff = a;
      _reset();
    }
  }

  void setVehicleType(VehicleType? v) {
    vehicleType = v;
    _reset();
  }

  void setRoute(SharedRoute? r) {
    route = r;
    pickupStop = null;
    dropoffStop = null;
    _reset();
  }

  void setPickupStop(SharedRouteStop? s) {
    pickupStop = s;
    _reset();
  }

  void setDropoffStop(SharedRouteStop? s) {
    dropoffStop = s;
    _reset();
  }

  Future<void> toggleSchedule(bool value) async {
    final block = corporateScheduleBlock(mode: mode, scheduled: value);
    if (block != null) {
      toastError(block.tr());
      return;
    }
    scheduled = value;
    if (!value) {
      scheduledAt = null;
    } else {
      await pickScheduleTime();
    }
    _reset();
  }

  Future<void> pickScheduleTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: viewContext,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
    );
    if (date == null) return;
    final time = await showTimePicker(
      context: viewContext,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(minutes: 30))),
    );
    if (time == null) return;
    final at = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (!corporateScheduleWithinWindow(at)) {
      toastError("Choose a pickup time at least 5 minutes from now and within 30 days.".tr());
      return;
    }
    scheduledAt = at;
    _reset();
  }

  void _reset() {
    quote = null;
    message = null;
    _attemptKey = null;
    notifyListeners();
    getQuote();
  }

  bool get tripComplete {
    if (mode == kCorporateModeSharedRoute) {
      return route != null && pickupStop != null && dropoffStop != null;
    }
    return pickup?.latitude != null && dropoff?.latitude != null && vehicleType != null;
  }

  Map<String, dynamic> get _trip => CorporateRequest.tripBody(
        mode: mode,
        pickupLat: pickup?.latitude,
        pickupLng: pickup?.longitude,
        pickupAddress: pickup?.address ?? pickup?.name,
        dropoffLat: dropoff?.latitude,
        dropoffLng: dropoff?.longitude,
        dropoffAddress: dropoff?.address ?? dropoff?.name,
        vehicleTypeId: vehicleType?.id,
        sharedRouteId: route?.id,
        pickupStopId: pickupStop?.id,
        dropoffStopId: dropoffStop?.id,
      );

  Future<void> getQuote() async {
    if (!tripComplete) return;
    quoting = true;
    notifyListeners();
    try {
      quote = await _request.quote(companyId, _trip);
      message = null;
    } on CorporateDisabledException catch (e) {
      message = "$e";
    } catch (error) {
      quote = null;
      message = "$error";
    }
    quoting = false;
    notifyListeners();
  }

  bool get canConfirm =>
      tripComplete && quote != null && !booking && (!scheduled || scheduledAt != null);

  // ---------------------------------------------------------------- confirm

  Future<void> confirm() async {
    if (!canConfirm) return;
    final ok = await AlertService.showConfirm(
      title: "Confirm company-paid trip".tr(),
      text: "%s will pay %s for this trip. You will not be charged.".tr().fill([
        membership.company.name,
        corporateMoney(quote!.fareMinor),
      ]),
      confirmBtnText: "Book",
    );
    if (!ok) return;

    booking = true;
    notifyListeners();
    try {
      final user = await AuthServices.getCurrentUser();
      _attemptKey ??= corporateIdempotencyKey(user.id, DateTime.now(), Random().nextInt(1 << 30));
      final result = await _request.book(
        companyId,
        _trip,
        idempotencyKey: _attemptKey!,
        scheduledFor: scheduled && scheduledAt != null ? corporateScheduleString(scheduledAt!) : null,
      );
      booking = false;
      notifyListeners();
      await _afterBooking(result);
    } on CorporateDisabledException catch (e) {
      booking = false;
      message = "$e";
      notifyListeners();
    } catch (error) {
      // the same key is kept, so trying again cannot create a second trip
      booking = false;
      message = "$error";
      notifyListeners();
      toastError("$error");
    }
  }

  Future<void> _afterBooking(CorporateBooking b) async {
    switch (b.status) {
      case "pending_approval":
        await AlertService.success(
          title: "Sent for approval".tr(),
          text: "Your manager has been asked to approve this trip. Nothing is booked until they approve.".tr(),
        );
        viewContext.pop();
        return;
      case "confirmed":
        toastSuccessful(scheduled
            ? "Trip scheduled. Your company pays.".tr()
            : "Trip booked. Your company pays.".tr());
        await openTracking(b);
        return;
      default:
        await AlertService.error(
          title: corporateStatusLabel(b.status).tr(),
          text: (b.failureReason ?? "This trip could not be booked. No charge was made.").tr(),
        );
    }
  }

  Future<void> openTracking(CorporateBooking b) async {
    if (!b.isTaxi && b.sharedTripId != null) {
      final identity = identityForCorporateMode(b.mode,
          routeName: route?.name,
          boardAt: pickupStop?.name,
          getOffAt: dropoffStop?.name);
      if (identity != null) {
        SharedRideIdentityStore.save(b.sharedTripId, identity);
      }
      await viewContext.push((_) => SharedRideTrackingPage(
            tripId: b.sharedTripId!,
            identity: identity,
          ));
      viewContext.pop();
      return;
    }
    if (b.orderId != null) {
      try {
        final order = await OrderRequest().getOrderDetails(id: b.orderId!);
        await viewContext.push((_) => TaxiOrderDetailPage(order: order));
      } catch (_) {
        // the trip exists; the employee can open it from My company trips
      }
    }
    viewContext.pop();
  }
}
