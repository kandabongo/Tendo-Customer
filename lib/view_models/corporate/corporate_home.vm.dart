import 'package:flutter/material.dart';
import 'package:fuodz/extensions/context.dart';
import 'package:fuodz/extensions/dynamic.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/requests/corporate.request.dart';
import 'package:fuodz/services/alert.service.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:fuodz/views/pages/corporate/corporate_approvals.page.dart';
import 'package:fuodz/views/pages/corporate/corporate_booking.page.dart';
import 'package:fuodz/views/pages/corporate/corporate_manage.page.dart';
import 'package:fuodz/views/pages/corporate/corporate_register.page.dart';
import 'package:fuodz/views/pages/corporate/corporate_recurring.page.dart';
import 'package:fuodz/views/pages/corporate/corporate_trips.page.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// TENDO CORPORATE — the employee's company account: memberships, invitations, allowance and
/// the entry points to book, see trips, approve (managers) and regular trips.
class CorporateHomeViewModel extends MyBaseViewModel {
  CorporateHomeViewModel(BuildContext context) {
    viewContext = context;
  }

  final CorporateRequest _request = CorporateRequest();

  bool enabled = true;
  String? lastError;
  List<CorporateMembership> memberships = [];
  List<CorporateInvitation> invitations = [];
  CorporateMembership? selected;
  CorporateAllowance? allowance;
  int pendingApprovals = 0;

  Future<void> initialise() async {
    lastError = null;
    setBusy(true);
    try {
      memberships = await _request.memberships();
      invitations = await _request.invitations();
      if (memberships.isNotEmpty) {
        final keep = selected == null
            ? null
            : memberships.where((m) => m.memberId == selected!.memberId).toList();
        selected = (keep != null && keep.isNotEmpty) ? keep.first : memberships.first;
        await _loadSelected();
      } else {
        selected = null;
        allowance = null;
      }
      enabled = true;
    } on CorporateDisabledException {
      enabled = false;
    } catch (error) {
      lastError = "$error";
    }
    setBusy(false);
    notifyListeners();
  }

  Future<void> _loadSelected() async {
    final m = selected;
    if (m == null) return;
    try {
      allowance = await _request.allowance(m.company.id);
    } catch (error) {
      allowance = null;
      lastError = "$error";
    }
    pendingApprovals = 0;
    if (m.canApprove) {
      try {
        final approvals = await _request.pendingApprovals(m.company.id);
        final overruns = await _request.fareOverruns(m.company.id);
        pendingApprovals = approvals.length + overruns.length;
      } catch (_) {
        pendingApprovals = 0;
      }
    }
  }

  Future<void> selectCompany(CorporateMembership m) async {
    selected = m;
    setBusy(true);
    await _loadSelected();
    setBusy(false);
    notifyListeners();
  }

  bool get canBook =>
      selected != null &&
      selected!.canBook &&
      selected!.company.isActive &&
      (allowance?.transportEligible ?? false);

  String? get cannotBookReason {
    final m = selected;
    if (m == null) return null;
    if (!m.company.isActive) {
      return "Your company account is waiting for Tendo approval.".tr();
    }
    if (!m.isActive) return "Your company access is suspended.".tr();
    if (!m.canBook || !(allowance?.transportEligible ?? false)) {
      return "Company-paid transport is not enabled for you. Contact your company administrator.".tr();
    }
    return null;
  }

  Future<void> acceptInvitation(CorporateInvitation inv) async {
    final ok = await AlertService.showConfirm(
      title: "Join company".tr(),
      text: "Join %s on Tendo? Your company will pay for trips it allows.".tr().fill([inv.company.name]),
      confirmBtnText: "Join",
    );
    if (!ok) return;
    setBusy(true);
    try {
      await _request.acceptInvitation(inv.memberId);
      toastSuccessful("You joined %s".tr().fill([inv.company.name]));
    } catch (error) {
      toastError("$error");
    }
    setBusy(false);
    await initialise();
  }

  void openBooking() {
    if (selected == null) return;
    viewContext
        .push((_) => CorporateBookingPage(membership: selected!))
        .then((_) => initialise());
  }

  void openTrips() {
    if (selected == null) return;
    viewContext.push((_) => CorporateTripsPage(membership: selected!));
  }

  void openApprovals() {
    if (selected == null) return;
    viewContext
        .push((_) => CorporateApprovalsPage(membership: selected!))
        .then((_) => initialise());
  }

  void openRegister() {
    viewContext.push((_) => const CorporateRegisterPage()).then((_) => initialise());
  }

  void openManage() {
    if (selected == null) return;
    viewContext.push((_) => CorporateManagePage(membership: selected!)).then((_) => initialise());
  }

  void openRecurring() {
    if (selected == null) return;
    viewContext.push((_) => CorporateRecurringPage(membership: selected!));
  }
}
