import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/requests/corporate.request.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// TENDO CORPORATE — manager inbox: trip requests that need approval, and fare changes above
/// the authorised amount. The server checks the manager's scope and the company's funds.
class CorporateApprovalsViewModel extends MyBaseViewModel {
  CorporateApprovalsViewModel(BuildContext context, this.membership) {
    viewContext = context;
  }

  final CorporateMembership membership;
  final CorporateRequest _request = CorporateRequest();

  List<CorporateApprovalRequest> requests = [];
  List<CorporateFareOverrun> overruns = [];
  String? lastError;

  Future<void> initialise() async {
    lastError = null;
    setBusy(true);
    try {
      requests = await _request.pendingApprovals(membership.company.id);
      overruns = (await _request.fareOverruns(membership.company.id)).where((o) => o.isPending).toList();
    } catch (error) {
      lastError = "$error";
    }
    setBusy(false);
    notifyListeners();
  }

  bool get isEmpty => requests.isEmpty && overruns.isEmpty;

  Future<void> approve(CorporateApprovalRequest r) async {
    setBusyForObject("r${r.id}", true);
    try {
      await _request.approve(r.id);
      toastSuccessful("Approved. The trip is being booked.".tr());
    } catch (error) {
      toastError("$error");
    }
    setBusyForObject("r${r.id}", false);
    await initialise();
  }

  Future<void> reject(CorporateApprovalRequest r, String reason) async {
    setBusyForObject("r${r.id}", true);
    try {
      await _request.reject(r.id, reason);
      toastSuccessful("Request declined".tr());
    } catch (error) {
      toastError("$error");
    }
    setBusyForObject("r${r.id}", false);
    await initialise();
  }

  Future<void> decideOverrun(CorporateFareOverrun o, {required bool approve, String? reason}) async {
    setBusyForObject("o${o.id}", true);
    try {
      await _request.decideFareOverrun(o.id, approve: approve, reason: reason);
      toastSuccessful(approve ? "Fare change approved".tr() : "Fare change declined".tr());
    } catch (error) {
      toastError("$error");
    }
    setBusyForObject("o${o.id}", false);
    await initialise();
  }
}
