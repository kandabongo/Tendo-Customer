import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/corporate_admin.dart';
import 'package:fuodz/requests/corporate_admin.request.dart';
import 'package:fuodz/services/alert.service.dart';
import 'package:fuodz/utils/corporate_admin_rules.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:fuodz/views/pages/corporate/corporate_widgets.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// TENDO CORPORATE — invite and manage employees: roles, placement, transport access, suspension.
/// The server enforces scope (managers only within their branch / department) and role rules.
class CorporateEmployeesViewModel extends MyBaseViewModel {
  CorporateEmployeesViewModel(BuildContext context, this.membership) {
    viewContext = context;
  }

  final CorporateMembership membership;
  final CorporateAdminRequest _request = CorporateAdminRequest();

  List<CorporateMemberRow> members = [];
  List<CorporateUnit> branches = [];
  List<CorporateUnit> departments = [];
  String filter = "all";
  String? lastError;

  int get companyId => membership.company.id;
  bool get canAssignRoles => membership.has("assign_roles");

  List<CorporateMemberRow> get visible =>
      filter == "all" ? members.where((m) => m.status != "deactivated").toList() : members.where((m) => m.status == filter).toList();

  String unitName(List<CorporateUnit> list, int? id) {
    if (id == null) return "—";
    final u = list.where((x) => x.id == id).toList();
    return u.isEmpty ? "#$id" : u.first.name;
  }

  Future<void> initialise() async {
    lastError = null;
    setBusy(true);
    try {
      final c = await _request.company(companyId);
      branches = c.branches;
      departments = c.departments;
      members = await _request.members(companyId);
    } catch (error) {
      lastError = "$error";
    }
    setBusy(false);
    notifyListeners();
  }

  void setFilter(String f) {
    filter = f;
    notifyListeners();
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

  Future<void> invite({
    required String name,
    required String phone,
    required String role,
    int? branchId,
    int? departmentId,
  }) =>
      _run(
        () => _request.invite(companyId, name: name, phone: phone, role: role, branchId: branchId, departmentId: departmentId),
        "Invitation sent. The employee joins from the Tendo app with this phone number.".tr(),
      );

  Future<void> changeRole(CorporateMemberRow m) async {
    final role = await _pick<String>(
      "Role".tr(),
      kCorporateAssignableRoles.map((r) => MapEntry(r, corporateRoleLabel(r).tr())).toList(),
    );
    if (role == null || role == m.role) return;
    await _run(() => _request.setRole(m.id, role), "Role changed".tr());
  }

  Future<void> move(CorporateMemberRow m) async {
    final b = await _pick<int>("Branch".tr(), [const MapEntry(-1, "—"), ...branches.map((x) => MapEntry(x.id, x.name))]);
    if (b == null) return;
    final d = await _pick<int>("Department".tr(), [const MapEntry(-1, "—"), ...departments.map((x) => MapEntry(x.id, x.name))]);
    if (d == null) return;
    await _run(() => _request.place(m.id, branchId: b == -1 ? null : b, departmentId: d == -1 ? null : d), "Employee moved".tr());
  }

  Future<void> toggleTransport(CorporateMemberRow m) {
    final current = m.services;
    final hasTransport = current == null || current.contains("transport");
    final List<String> next = hasTransport
        ? (current ?? const <String>["transport", "assist"]).where((s) => s != "transport").toList()
        : <String>[...current, "transport"];
    return _run(() => _request.setServices(m.id, next), hasTransport ? "Company transport turned off".tr() : "Company transport turned on".tr());
  }

  Future<void> suspend(CorporateMemberRow m) async {
    final reason = await askCorporateReason(viewContext, title: "Suspend %s".tr().replaceFirst("%s", m.displayName));
    if (reason == null) return;
    await _run(() => _request.suspend(m.id, reason), "Employee suspended".tr());
  }

  Future<void> reinstate(CorporateMemberRow m) => _run(() => _request.reinstate(m.id), "Employee reinstated".tr());

  Future<void> remove(CorporateMemberRow m) async {
    final ok = await AlertService.showConfirm(
      title: "Remove employee".tr(),
      text: "%s will no longer be able to book company-paid trips.".tr().replaceFirst("%s", m.displayName),
      confirmBtnText: "Remove",
    );
    if (!ok) return;
    await _run(() => _request.deactivate(m.id), "Employee removed".tr());
  }

  Future<T?> _pick<T>(String title, List<MapEntry<T, String>> options) {
    return showModalBottomSheet<T>(
      context: viewContext,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        children: [
          ListTile(title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
          ...options.map((o) => ListTile(title: Text(o.value), onTap: () => Navigator.of(ctx).pop(o.key))),
        ],
      ),
    );
  }

  static String statusLabel(String s) {
    switch (s) {
      case "invited":
        return "Invited";
      case "active":
        return "Active";
      case "suspended":
        return "Suspended";
      case "deactivated":
        return "Removed";
      default:
        return s;
    }
  }

  static String? validateInvite(String name, String phone) {
    if (name.trim().length < 2) return "Enter the employee's name.";
    if (phone.replaceAll(RegExp(r"\D"), "").length < 9) return "Enter the employee's phone number.";
    return null;
  }

  String? amountHint(String s) => corporateAmountText(s);
}
