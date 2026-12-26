import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/corporate_admin.dart';
import 'package:fuodz/requests/corporate_admin.request.dart';
import 'package:fuodz/utils/corporate_admin_rules.dart';
import 'package:fuodz/view_models/base.view_model.dart';

/// TENDO CORPORATE — trip and spending report for a period (scoped by the server to what this
/// person may see: the whole company, or their branch / department).
class CorporateReportsViewModel extends MyBaseViewModel {
  CorporateReportsViewModel(BuildContext context, this.membership) {
    viewContext = context;
    final r = corporateMonthRange(DateTime.now());
    from = r[0];
    to = r[1];
  }

  final CorporateMembership membership;
  final CorporateAdminRequest _request = CorporateAdminRequest();

  late String from;
  late String to;
  CorporateReport? report;
  String? lastError;

  Future<void> initialise() async {
    lastError = null;
    setBusy(true);
    try {
      report = await _request.report(membership.company.id, from: from, to: to);
    } catch (error) {
      lastError = "$error";
    }
    setBusy(false);
    notifyListeners();
  }

  Future<void> pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: viewContext,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: DateTimeRange(start: DateTime.parse(from), end: DateTime.parse(to).isAfter(now) ? now : DateTime.parse(to)),
    );
    if (picked == null) return;
    String d(DateTime x) => "${x.year}-${x.month.toString().padLeft(2, "0")}-${x.day.toString().padLeft(2, "0")}";
    from = d(picked.start);
    to = d(picked.end);
    await initialise();
  }
}
