import 'package:flutter/material.dart';
import 'package:fuodz/extensions/context.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/requests/corporate.request.dart';
import 'package:fuodz/requests/order.request.dart';
import 'package:fuodz/services/alert.service.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:fuodz/views/pages/order/taxi_order_details.page.dart';
import 'package:fuodz/views/pages/taxi/shared/shared_ride_tracking.page.dart';
import 'package:fuodz/utils/shared_ride_identity.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// TENDO CORPORATE — the employee's company-paid trips: status, what the company paid, cancel.
class CorporateTripsViewModel extends MyBaseViewModel {
  CorporateTripsViewModel(BuildContext context, this.membership) {
    viewContext = context;
  }

  final CorporateMembership membership;
  final CorporateRequest _request = CorporateRequest();

  List<CorporateBooking> trips = [];
  String? lastError;

  Future<void> initialise() async {
    lastError = null;
    setBusy(true);
    try {
      trips = await _request.myBookings(membership.company.id);
    } catch (error) {
      lastError = "$error";
    }
    setBusy(false);
    notifyListeners();
  }

  Future<void> cancel(CorporateBooking b) async {
    final ok = await AlertService.showConfirm(
      title: "Cancel trip".tr(),
      text: "Cancel this company-paid trip? The company's hold is released.".tr(),
      confirmBtnText: "Cancel trip",
      cancelBtnText: "Keep",
    );
    if (!ok) return;
    setBusyForObject(b.id, true);
    try {
      await _request.cancel(b.id);
      toastSuccessful("Trip cancelled".tr());
    } catch (error) {
      toastError("$error");
    }
    setBusyForObject(b.id, false);
    await initialise();
  }

  Future<void> open(CorporateBooking b) async {
    if (!b.isTaxi && b.sharedTripId != null) {
      // mode comes from the server, so this is authoritative for company trips
      final identity = identityForCorporateMode(b.mode,
          boardAt: b.pickupAddress, getOffAt: b.dropoffAddress);
      await viewContext.push((_) => SharedRideTrackingPage(
            tripId: b.sharedTripId!,
            identity: identity,
          ));
      return;
    }
    if (b.orderId == null) return;
    setBusyForObject("open-${b.id}", true);
    try {
      final order = await OrderRequest().getOrderDetails(id: b.orderId!);
      setBusyForObject("open-${b.id}", false);
      await viewContext.push((_) => TaxiOrderDetailPage(order: order));
    } catch (error) {
      setBusyForObject("open-${b.id}", false);
      toastError("$error");
    }
  }
}
