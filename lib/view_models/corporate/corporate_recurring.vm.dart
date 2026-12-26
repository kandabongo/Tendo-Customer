import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/delivery_address.dart';
import 'package:fuodz/models/vehicle_type.dart';
import 'package:fuodz/requests/corporate.request.dart';
import 'package:fuodz/requests/taxi.request.dart';
import 'package:fuodz/services/alert.service.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// TENDO CORPORATE — regular (recurring) company-paid taxi trips, e.g. the morning commute.
/// The server creates each trip ahead of time and checks policy, budget and funds every time.
class CorporateRecurringViewModel extends MyBaseViewModel {
  CorporateRecurringViewModel(BuildContext context, this.membership) {
    viewContext = context;
  }

  final CorporateMembership membership;
  final CorporateRequest _request = CorporateRequest();

  List<CorporateRecurringJourney> journeys = [];
  String? lastError;

  // new journey form
  bool showForm = false;
  String journeyType = "morning";
  DeliveryAddress? pickup;
  DeliveryAddress? dropoff;
  List<VehicleType> vehicleTypes = [];
  VehicleType? vehicleType;
  Set<int> days = {1, 2, 3, 4, 5};
  TimeOfDay pickupTime = const TimeOfDay(hour: 7, minute: 0);
  bool saving = false;

  Future<void> initialise() async {
    lastError = null;
    setBusy(true);
    try {
      journeys = await _request.recurring(membership.company.id);
    } catch (error) {
      lastError = "$error";
    }
    if (vehicleTypes.isEmpty) {
      try {
        vehicleTypes = await TaxiRequest().getVehicleTypes();
        if (vehicleTypes.isNotEmpty) vehicleType = vehicleTypes.first;
      } catch (_) {}
    }
    setBusy(false);
    notifyListeners();
  }

  void toggleForm() {
    showForm = !showForm;
    notifyListeners();
  }

  void setJourneyType(String v) {
    journeyType = v;
    notifyListeners();
  }

  void toggleDay(int d) {
    if (days.contains(d)) {
      if (days.length > 1) days.remove(d);
    } else {
      days.add(d);
    }
    notifyListeners();
  }

  void setVehicleType(VehicleType? v) {
    vehicleType = v;
    notifyListeners();
  }

  Future<void> pickPickup() async {
    final a = await showDeliveryAddressPicker();
    if (a != null) {
      pickup = a;
      notifyListeners();
    }
  }

  Future<void> pickDropoff() async {
    final a = await showDeliveryAddressPicker();
    if (a != null) {
      dropoff = a;
      notifyListeners();
    }
  }

  Future<void> pickTime() async {
    final t = await showTimePicker(context: viewContext, initialTime: pickupTime);
    if (t != null) {
      pickupTime = t;
      notifyListeners();
    }
  }

  String get pickupTimeString =>
      "${pickupTime.hour.toString().padLeft(2, "0")}:${pickupTime.minute.toString().padLeft(2, "0")}";

  bool get formComplete => pickup?.latitude != null && dropoff?.latitude != null && vehicleType != null && days.isNotEmpty;

  Future<void> save() async {
    if (!formComplete || saving) return;
    saving = true;
    notifyListeners();
    try {
      final trip = CorporateRequest.tripBody(
        mode: kCorporateModeTaxi,
        pickupLat: pickup!.latitude,
        pickupLng: pickup!.longitude,
        pickupAddress: pickup!.address ?? pickup!.name,
        dropoffLat: dropoff!.latitude,
        dropoffLng: dropoff!.longitude,
        dropoffAddress: dropoff!.address ?? dropoff!.name,
        vehicleTypeId: vehicleType!.id,
      );
      await _request.createRecurring(
        membership.company.id,
        trip,
        journeyType: journeyType,
        days: days.toList()..sort(),
        pickupTime: pickupTimeString,
      );
      toastSuccessful("Regular trip saved. Each trip is booked ahead of time and paid by your company.".tr());
      showForm = false;
      pickup = null;
      dropoff = null;
    } catch (error) {
      toastError("$error");
    }
    saving = false;
    notifyListeners();
    await initialise();
  }

  Future<void> stop(CorporateRecurringJourney j) async {
    final ok = await AlertService.showConfirm(
      title: "Stop regular trip".tr(),
      text: "No new trips will be booked for this schedule.".tr(),
      confirmBtnText: "Stop",
    );
    if (!ok) return;
    setBusyForObject(j.id, true);
    try {
      await _request.deactivateRecurring(j.id);
    } catch (error) {
      toastError("$error");
    }
    setBusyForObject(j.id, false);
    await initialise();
  }
}
