import 'package:flutter/material.dart';
import 'package:fuodz/extensions/context.dart';
import 'package:fuodz/models/payment_method.dart';
import 'package:fuodz/models/shared_ride.dart';
import 'package:fuodz/models/shared_route.dart';
import 'package:fuodz/requests/payment_method.request.dart';
import 'package:fuodz/requests/shared_ride.request.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:fuodz/views/pages/taxi/shared/shared_ride_tracking.page.dart';
import 'package:fuodz/views/shared/payment_method_selection.page.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:fuodz/utils/shared_ride_identity.dart';

/// ROUTE-BASED SHARED RIDES — customer booking view model for a single fixed
/// route: choose pickup/drop-off stops + seats, fetch a SERVER-authoritative
/// fare quote, then confirm. The app never computes or trusts a fare/distance;
/// it displays exactly what the quote returns (including a straight-line
/// fallback disclosure) and the backend re-validates everything at booking.
class SharedRouteBookingViewModel extends MyBaseViewModel {
  SharedRouteBookingViewModel(
    BuildContext context,
    this.routeId, {
    this.initialPickupStopId,
    this.initialDropoffStopId,
  }) {
    viewContext = context;
  }

  final int routeId;
  final int? initialPickupStopId;
  final int? initialDropoffStopId;
  final SharedRideRequest _request = SharedRideRequest();
  final PaymentMethodRequest _paymentRequest = PaymentMethodRequest();

  SharedRoute? route;
  SharedRouteStop? pickupStop;
  SharedRouteStop? dropoffStop;
  int seats = 1;

  List<PaymentMethod> paymentMethods = [];
  PaymentMethod? paymentMethod;

  SharedRouteQuote? quote;
  bool quoting = false;
  String? lastError;

  // ---------- load ----------
  Future<void> initialise() async {
    setBusy(true);
    try {
      route = await _request.routeDetails(routeId);
      if (route == null) {
        lastError = "This route is not available.".tr();
      } else {
        // Suggested stops (from the customer's own pickup/destination).
        pickupStop = stopById(route!.stops, initialPickupStopId);
        dropoffStop = stopById(route!.stops, initialDropoffStopId);
      }
    } catch (error) {
      lastError = "$error";
      setError(error);
    }
    setBusy(false);
    notifyListeners();
    if (pickupStop != null && dropoffStop != null) _maybeQuote();
  }

  /// The stop with [id] in [stops], or null (unknown id or none given).
  static SharedRouteStop? stopById(List<SharedRouteStop> stops, int? id) {
    if (id == null) return null;
    for (final s in stops) {
      if (s.id == id) return s;
    }
    return null;
  }

  // ---------- selection (client-side UX only; server is authoritative) ----------
  void selectPickup(SharedRouteStop? stop) {
    pickupStop = stop;
    quote = null;
    notifyListeners();
    _maybeQuote();
  }

  void selectDropoff(SharedRouteStop? stop) {
    dropoffStop = stop;
    quote = null;
    notifyListeners();
    _maybeQuote();
  }

  void setSeats(int value) {
    seats = value < 1 ? 1 : value;
    notifyListeners();
  }

  /// Convenience for the UI to warn early; the backend still enforces order.
  bool get localStopOrderValid => SharedRoute.stopsOrderValid(
        oneWay: route?.isOneWay == true,
        pickup: pickupStop,
        dropoff: dropoffStop,
      );

  bool get stopsChosen =>
      pickupStop != null && dropoffStop != null && pickupStop!.id != dropoffStop!.id;

  void _maybeQuote() {
    if (stopsChosen && localStopOrderValid) {
      getQuote();
    }
  }

  // ---------- server-authoritative quote ----------
  Future<void> getQuote() async {
    if (!stopsChosen) return;
    lastError = null;
    quoting = true;
    notifyListeners();
    try {
      quote = await _request.routeQuote(
        routeId: routeId,
        pickupStopId: pickupStop!.id,
        dropoffStopId: dropoffStop!.id,
      );
    } catch (error) {
      lastError = "$error";
      quote = null;
      setError(error);
    }
    quoting = false;
    notifyListeners();
  }

  // ---------- payment ----------
  Future<void> openPaymentMethodSelection() async {
    try {
      if (paymentMethods.isEmpty) {
        setBusy(true);
        paymentMethods = await _paymentRequest.getTaxiPaymentOptions();
        setBusy(false);
      }
      final selected = await viewContext.push(
        (context) => PaymentMethodSelectionPage(list: paymentMethods),
      );
      if (selected is PaymentMethod) {
        paymentMethod = selected;
        notifyListeners();
      }
    } catch (error) {
      setBusy(false);
      toastError("$error");
    }
  }

  // ---------- confirm ----------
  bool get canConfirm =>
      stopsChosen &&
      localStopOrderValid &&
      paymentMethod != null &&
      (quote?.bookable ?? false) &&
      (quote?.hasSeats ?? false) &&
      seats <= (quote?.availableSeats ?? 0);

  Future<void> confirmBooking() async {
    if (!stopsChosen) {
      toastError("Select a pickup and drop-off stop".tr());
      return;
    }
    if (paymentMethod == null) {
      toastError("Select a payment method".tr());
      return;
    }
    if (!(quote?.bookable ?? false)) {
      toastError(quote?.message ?? "This route is not accepting bookings right now".tr());
      return;
    }
    lastError = null;
    setBusy(true);
    try {
      final SharedRideBooking booking = await _request.bookRoute(
        routeId: routeId,
        pickupStopId: pickupStop!.id,
        dropoffStopId: dropoffStop!.id,
        paymentMethodId: paymentMethod!.id,
        seats: seats,
      );
      setBusy(false);
      toastSuccessful("Route booking confirmed".tr());
      notifyListeners();
      // Reuse the existing dispatch/tracking screen (searching -> assigned ->
      // trip updates). It owns its own polling.
      if (booking.sharedTripId != null) {
        // remember it was a FIXED-ROUTE ride (route + stops) for later reopening
        final identity = SharedRideIdentity.fixed(
          routeName: route?.name,
          boardAt: pickupStop?.name,
          getOffAt: dropoffStop?.name,
        );
        SharedRideIdentityStore.save(booking.sharedTripId, identity);
        viewContext.push(
          (_) => SharedRideTrackingPage(
            tripId: booking.sharedTripId!,
            identity: identity,
          ),
        );
      }
    } catch (error) {
      lastError = "$error";
      setBusy(false);
      setError(error);
      toastError("$error");
      notifyListeners();
    }
  }

  void retry() => getQuote();
}
