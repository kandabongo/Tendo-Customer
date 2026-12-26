import 'dart:io';

import 'package:flutter/material.dart';
import 'package:fuodz/extensions/context.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/corporate_admin.dart';
import 'package:fuodz/requests/corporate_admin.request.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:fuodz/views/pages/corporate/corporate_approvals.page.dart';
import 'package:fuodz/views/pages/corporate/corporate_budgets.page.dart';
import 'package:fuodz/views/pages/corporate/corporate_employees.page.dart';
import 'package:fuodz/views/pages/corporate/corporate_reports.page.dart';
import 'package:fuodz/views/pages/corporate/corporate_structure.page.dart';
import 'package:fuodz/views/pages/corporate/corporate_wallet.page.dart';
import 'package:image_picker/image_picker.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// TENDO CORPORATE — owner / admin dashboard for one company.
class CorporateManageViewModel extends MyBaseViewModel {
  CorporateManageViewModel(BuildContext context, this.membership) {
    viewContext = context;
  }

  final CorporateMembership membership;
  final CorporateAdminRequest _request = CorporateAdminRequest();

  CorporateCompanyDetails? company;
  List<CorporateDocument> documents = [];
  CorporateWalletInfo? wallet;
  String? lastError;

  int get companyId => membership.company.id;

  Future<void> initialise() async {
    lastError = null;
    setBusy(true);
    try {
      company = await _request.company(companyId);
      if (membership.has("manage_company")) {
        documents = await _request.documents(companyId);
      }
      if (membership.has("view_finance")) {
        wallet = await _request.wallet(companyId);
      }
    } catch (error) {
      lastError = "$error";
    }
    setBusy(false);
    notifyListeners();
  }

  int get activeMembers => company?.members.where((m) => m.isActive).length ?? 0;
  int get invitedMembers => company?.members.where((m) => m.isInvited).length ?? 0;

  Future<void> editField(String key, String label, String? current) async {
    final value = await _askText(label, current);
    if (value == null) return;
    setBusy(true);
    try {
      await _request.updateCompany(companyId, {key: value});
      toastSuccessful("Saved".tr());
    } catch (error) {
      toastError("$error");
    }
    await initialise();
  }

  Future<String?> _askText(String label, String? current) async {
    final c = TextEditingController(text: current ?? "");
    return showDialog<String>(
      context: viewContext,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: TextField(controller: c),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text("Cancel".tr())),
          TextButton(onPressed: () => Navigator.of(ctx).pop(c.text.trim()), child: Text("Save".tr())),
        ],
      ),
    );
  }

  Future<void> addDocument(String type) async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;
    setBusy(true);
    try {
      await _request.uploadDocument(companyId, type, File(picked.path));
      toastSuccessful("Document uploaded".tr());
    } catch (error) {
      toastError("$error");
    }
    await initialise();
  }

  void openStructure() => viewContext.push((_) => CorporateStructurePage(membership: membership)).then((_) => initialise());
  void openEmployees() => viewContext.push((_) => CorporateEmployeesPage(membership: membership)).then((_) => initialise());
  void openBudgets() => viewContext.push((_) => CorporateBudgetsPage(membership: membership));
  void openReports() => viewContext.push((_) => CorporateReportsPage(membership: membership));
  void openWallet() => viewContext.push((_) => CorporateWalletPage(membership: membership)).then((_) => initialise());
  void openApprovals() => viewContext.push((_) => CorporateApprovalsPage(membership: membership));
}
