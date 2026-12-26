import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/corporate_admin.dart';
import 'package:fuodz/requests/corporate_admin.request.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:fuodz/views/pages/corporate/corporate_widgets.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// TENDO CORPORATE — branches, departments and their managers.
class CorporateStructureViewModel extends MyBaseViewModel {
  CorporateStructureViewModel(BuildContext context, this.membership) {
    viewContext = context;
  }

  final CorporateMembership membership;
  final CorporateAdminRequest _request = CorporateAdminRequest();

  CorporateCompanyDetails? company;
  List<CorporateMemberRow> members = [];
  String? lastError;

  int get companyId => membership.company.id;
  bool get canBranches => membership.has("manage_branches");
  bool get canDepartments => membership.has("manage_departments");

  List<CorporateMemberRow> get activeMembers => members.where((m) => m.isActive).toList();

  String memberName(int? memberId) {
    if (memberId == null) return "No manager".tr();
    final m = members.where((x) => x.id == memberId).toList();
    return m.isEmpty ? "#$memberId" : m.first.displayName;
  }

  String branchName(int? id) {
    if (id == null) return "Company-wide".tr();
    final b = company?.branches.where((x) => x.id == id).toList() ?? [];
    return b.isEmpty ? "#$id" : b.first.name;
  }

  Future<void> initialise() async {
    lastError = null;
    setBusy(true);
    try {
      company = await _request.company(companyId);
      members = await _request.members(companyId);
    } catch (error) {
      lastError = "$error";
    }
    setBusy(false);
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

  Future<void> addBranch() async {
    final name = await askCorporateText(viewContext, title: "New branch".tr(), hint: "Branch name".tr());
    if (name == null) return;
    await _run(() => _request.addBranch(companyId, name), "Branch added".tr());
  }

  Future<void> renameBranch(CorporateUnit b) async {
    final name = await askCorporateText(viewContext, title: "Rename branch".tr(), initial: b.name);
    if (name == null) return;
    await _run(() => _request.updateBranch(b.id, {"name": name}), "Saved".tr());
  }

  Future<void> toggleBranch(CorporateUnit b) =>
      _run(() => _request.updateBranch(b.id, {"is_active": !b.isActive}), "Saved".tr());

  Future<void> addDepartment({int? branchId}) async {
    final name = await askCorporateText(viewContext, title: "New department".tr(), hint: "Department name".tr());
    if (name == null) return;
    await _run(() => _request.addDepartment(companyId, name, branchId: branchId), "Department added".tr());
  }

  Future<void> renameDepartment(CorporateUnit d) async {
    final name = await askCorporateText(viewContext, title: "Rename department".tr(), initial: d.name);
    if (name == null) return;
    await _run(() => _request.updateDepartment(d.id, {"name": name}), "Saved".tr());
  }

  Future<void> chooseManager({required bool branch, required CorporateUnit unit}) async {
    final picked = await showModalBottomSheet<int>(
      context: viewContext,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        children: [
          ListTile(title: Text("No manager".tr()), onTap: () => Navigator.of(ctx).pop(-1)),
          ...activeMembers.map((m) => ListTile(title: Text(m.displayName), onTap: () => Navigator.of(ctx).pop(m.id))),
        ],
      ),
    );
    if (picked == null) return;
    await _run(
      () => _request.setManager(branch: branch, unitId: unit.id, memberId: picked == -1 ? null : picked),
      "Manager updated".tr(),
    );
  }
}
