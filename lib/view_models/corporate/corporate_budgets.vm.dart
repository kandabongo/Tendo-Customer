import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/corporate_admin.dart';
import 'package:fuodz/requests/corporate_admin.request.dart';
import 'package:fuodz/utils/corporate_admin_rules.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// TENDO CORPORATE — transport budgets (company, branch, department, employee) and the travel
/// policy (maximum per trip, approval amount, hours, days, trips per day). Enforced on the server
/// at every booking.
class CorporateBudgetsViewModel extends MyBaseViewModel {
  CorporateBudgetsViewModel(BuildContext context, this.membership) {
    viewContext = context;
  }

  final CorporateMembership membership;
  final CorporateAdminRequest _request = CorporateAdminRequest();

  List<CorporateBudgetRow> budgets = [];
  CorporatePolicyRow? policy;
  List<CorporateUnit> branches = [];
  List<CorporateUnit> departments = [];
  List<CorporateMemberRow> members = [];
  String? lastError;

  // policy form
  final maxBookingTEC = TextEditingController();
  final thresholdTEC = TextEditingController();
  final perDayTEC = TextEditingController();
  String overMax = "approval";
  String overBudget = "approval";
  bool approveAll = false;
  bool policyActive = true;
  String? from;
  String? until;
  Set<int> days = {};

  int get companyId => membership.company.id;
  bool get canBudgets => membership.has("manage_finance");
  bool get canPolicy => membership.has("manage_finance") || membership.has("manage_transport");

  Future<void> initialise() async {
    lastError = null;
    setBusy(true);
    try {
      final c = await _request.company(companyId);
      branches = c.branches;
      departments = c.departments;
      members = c.members.where((m) => m.isActive || m.isInvited).toList();
      if (membership.has("view_finance")) budgets = await _request.budgets(companyId);
      policy = await _request.transportPolicy(companyId);
      _fillPolicy();
    } catch (error) {
      lastError = "$error";
    }
    setBusy(false);
    notifyListeners();
  }

  void _fillPolicy() {
    final p = policy;
    String k(int? m) => m == null ? "" : (m / 100).toStringAsFixed(2);
    maxBookingTEC.text = k(p?.maxBookingMinor);
    thresholdTEC.text = k(p?.approvalThresholdMinor);
    perDayTEC.text = p?.maxBookingsPerDay?.toString() ?? "";
    overMax = p?.overMaxAction ?? "approval";
    overBudget = p?.overBudgetAction ?? "approval";
    approveAll = p?.requireApprovalForAll ?? false;
    policyActive = p?.isActive ?? true;
    from = p?.allowedFrom;
    until = p?.allowedUntil;
    days = (p?.allowedDays ?? []).toSet();
  }

  String scopeName(CorporateBudgetRow b) {
    switch (b.scopeType) {
      case "company":
        return "Whole company".tr();
      case "branch":
        return "${"Branch".tr()}: ${_name(branches, b.scopeId)}";
      case "department":
        return "${"Department".tr()}: ${_name(departments, b.scopeId)}";
      default:
        final m = members.where((x) => x.id == b.scopeId).toList();
        return "${"Employee".tr()}: ${m.isEmpty ? "#${b.scopeId}" : m.first.displayName}";
    }
  }

  String _name(List<CorporateUnit> list, int? id) {
    final u = list.where((x) => x.id == id).toList();
    return u.isEmpty ? "#$id" : u.first.name;
  }

  Future<void> _run(Future<void> Function() action, String ok) async {
    setBusy(true);
    try {
      await action();
      toastSuccessful(ok);
    } catch (error) {
      toastError("$error");
    }
    await initialise();
  }

  Future<void> createBudget({required String scope, int? scopeId, required String period, required String limitText}) async {
    final limit = corporateAmountText(limitText);
    if (limit == null) {
      toastError("Enter an amount in Kwacha, e.g. 1500".tr());
      return;
    }
    if (scope != "company" && scopeId == null) {
      toastError("Choose who this budget is for".tr());
      return;
    }
    await _run(() => _request.createBudget(companyId, scopeType: scope, scopeId: scopeId, period: period, limit: limit), "Budget saved".tr());
  }

  Future<void> updateBudget(CorporateBudgetRow b, {String? limitText, bool? active}) async {
    String? limit;
    if (limitText != null) {
      limit = corporateAmountText(limitText);
      if (limit == null) {
        toastError("Enter an amount in Kwacha, e.g. 1500".tr());
        return;
      }
    }
    await _run(() => _request.updateBudget(b.id, limit: limit, isActive: active), "Budget saved".tr());
  }

  void setOverMax(String v) {
    overMax = v;
    notifyListeners();
  }

  void setOverBudget(String v) {
    overBudget = v;
    notifyListeners();
  }

  void setApproveAll(bool v) {
    approveAll = v;
    notifyListeners();
  }

  void setPolicyActive(bool v) {
    policyActive = v;
    notifyListeners();
  }

  void toggleDay(int d) {
    if (days.contains(d)) {
      days.remove(d);
    } else {
      days.add(d);
    }
    notifyListeners();
  }

  Future<void> pickTime({required bool start}) async {
    final t = await showTimePicker(context: viewContext, initialTime: TimeOfDay(hour: start ? 6 : 22, minute: 0));
    if (t == null) return;
    final s = "${t.hour.toString().padLeft(2, "0")}:${t.minute.toString().padLeft(2, "0")}";
    if (start) {
      from = s;
    } else {
      until = s;
    }
    notifyListeners();
  }

  void clearHours() {
    from = null;
    until = null;
    notifyListeners();
  }

  Future<void> savePolicy() async {
    String? money(TextEditingController c) => c.text.trim().isEmpty ? null : corporateAmountText(c.text);
    if ((maxBookingTEC.text.trim().isNotEmpty && money(maxBookingTEC) == null) ||
        (thresholdTEC.text.trim().isNotEmpty && money(thresholdTEC) == null)) {
      toastError("Enter amounts in Kwacha, e.g. 500".tr());
      return;
    }
    final perDay = perDayTEC.text.trim().isEmpty ? null : int.tryParse(perDayTEC.text.trim());
    if (perDayTEC.text.trim().isNotEmpty && (perDay == null || perDay < 1 || perDay > 100)) {
      toastError("Trips per day must be between 1 and 100".tr());
      return;
    }
    if ((from == null) != (until == null)) {
      toastError("Set both start and end time, or neither".tr());
      return;
    }
    await _run(
      () => _request.saveTransportPolicy(companyId, {
        "is_active": policyActive,
        "max_booking": money(maxBookingTEC),
        "over_max_action": overMax,
        "approval_threshold": money(thresholdTEC),
        "require_approval_for_all": approveAll,
        "over_budget_action": overBudget,
        "max_bookings_per_day": perDay,
        "allowed_from": from,
        "allowed_until": until,
        "allowed_days": days.isEmpty ? null : (days.toList()..sort()),
      }),
      "Travel policy saved".tr(),
    );
  }

  @override
  void dispose() {
    maxBookingTEC.dispose();
    thresholdTEC.dispose();
    perDayTEC.dispose();
    super.dispose();
  }
}
