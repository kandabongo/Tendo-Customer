import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/corporate_admin.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/view_models/corporate/corporate_budgets.vm.dart';
import 'package:fuodz/views/pages/corporate/corporate_widgets.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:fuodz/widgets/buttons/custom_button.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// TENDO CORPORATE — transport budgets and travel policy.
class CorporateBudgetsPage extends StatelessWidget {
  const CorporateBudgetsPage({required this.membership, Key? key}) : super(key: key);

  final CorporateMembership membership;

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CorporateBudgetsViewModel>.reactive(
      viewModelBuilder: () => CorporateBudgetsViewModel(context, membership),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        return BasePage(
          title: "Budgets and travel policy".tr(),
          showAppBar: true,
          showLeadingAction: true,
          isLoading: vm.isBusy,
          body: RefreshIndicator(
            onRefresh: vm.initialise,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (vm.lastError != null) vm.lastError!.text.red600.make(),
                HStack([
                  "Transport budgets".tr().text.semiBold.lg.make().expand(),
                  if (vm.canBudgets) TextButton.icon(onPressed: () => _addBudget(context, vm), icon: const Icon(Icons.add), label: Text("Add".tr())),
                ]),
                if (vm.budgets.isEmpty) "No budgets yet. Without a budget, the travel policy and the company balance still apply.".tr().text.sm.gray600.make(),
                ...vm.budgets.map((b) => _budget(context, vm, b).pOnly(bottom: 10)),
                corporateSection("Travel policy".tr()),
                _policy(context, vm),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _budget(BuildContext context, CorporateBudgetsViewModel vm, CorporateBudgetRow b) {
    return CorporateCard(
      child: VStack([
        HStack([
          vm.scopeName(b).text.semiBold.make().expand(),
          (b.isActive ? "Active" : "Off").tr().text.sm.color(b.isActive ? Colors.green : Colors.grey).make(),
        ]),
        "${b.period.tr()} · ${"limit".tr()} ${corporateMoney(b.limitMinor)}${b.used != null ? " · ${"used".tr()} ${b.used}" : ""}".text.sm.make(),
        if (vm.canBudgets)
          Wrap(spacing: 4, children: [
            TextButton(
              onPressed: () async {
                final v = await askCorporateText(context, title: "New limit (K)".tr(), initial: (b.limitMinor / 100).toStringAsFixed(2));
                if (v != null) vm.updateBudget(b, limitText: v);
              },
              child: Text("Change limit".tr()),
            ),
            TextButton(onPressed: () => vm.updateBudget(b, active: !b.isActive), child: Text(b.isActive ? "Turn off".tr() : "Turn on".tr())),
          ]),
      ]),
    );
  }

  Future<void> _addBudget(BuildContext context, CorporateBudgetsViewModel vm) async {
    String scope = "company";
    int? scopeId;
    String period = "monthly";
    final limitC = TextEditingController();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final options = scope == "branch"
              ? vm.branches.map((b) => DropdownMenuItem(value: b.id, child: Text(b.name))).toList()
              : scope == "department"
                  ? vm.departments.map((d) => DropdownMenuItem(value: d.id, child: Text(d.name))).toList()
                  : vm.members.map((m) => DropdownMenuItem(value: m.id, child: Text(m.displayName))).toList();
          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                "New transport budget".tr().text.semiBold.lg.make(),
                DropdownButtonFormField<String>(
                  value: scope,
                  decoration: InputDecoration(labelText: "Applies to".tr()),
                  items: [
                    DropdownMenuItem(value: "company", child: Text("Whole company".tr())),
                    if (vm.branches.isNotEmpty) DropdownMenuItem(value: "branch", child: Text("A branch".tr())),
                    if (vm.departments.isNotEmpty) DropdownMenuItem(value: "department", child: Text("A department".tr())),
                    DropdownMenuItem(value: "member", child: Text("One employee (allowance)".tr())),
                  ],
                  onChanged: (v) => setState(() {
                    scope = v ?? "company";
                    scopeId = null;
                  }),
                ),
                if (scope != "company")
                  DropdownButtonFormField<int>(
                    value: scopeId,
                    decoration: InputDecoration(labelText: "Choose".tr()),
                    items: options,
                    onChanged: (v) => setState(() => scopeId = v),
                  ),
                DropdownButtonFormField<String>(
                  value: period,
                  decoration: InputDecoration(labelText: "Period".tr()),
                  items: ["daily", "weekly", "monthly"].map((p) => DropdownMenuItem(value: p, child: Text(p.tr()))).toList(),
                  onChanged: (v) => setState(() => period = v ?? "monthly"),
                ),
                TextField(controller: limitC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: "Limit (K)".tr())),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    vm.createBudget(scope: scope, scopeId: scopeId, period: period, limitText: limitC.text);
                  },
                  child: Text("Save budget".tr()),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _policy(BuildContext context, CorporateBudgetsViewModel vm) {
    final enabled = vm.canPolicy;
    const dayNames = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
    return CorporateCard(
      child: VStack([
        TextField(controller: vm.maxBookingTEC, enabled: enabled, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: "Maximum per trip (K) — empty for none".tr())),
        DropdownButtonFormField<String>(
          value: vm.overMax,
          decoration: InputDecoration(labelText: "Trips above the maximum".tr()),
          items: [
            DropdownMenuItem(value: "approval", child: Text("Need manager approval".tr())),
            DropdownMenuItem(value: "reject", child: Text("Are refused".tr())),
          ],
          onChanged: enabled ? (v) => vm.setOverMax(v ?? "approval") : null,
        ),
        TextField(controller: vm.thresholdTEC, enabled: enabled, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: "Approval needed from (K) — empty for none".tr())),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text("Every trip needs manager approval".tr()),
          value: vm.approveAll,
          onChanged: enabled ? vm.setApproveAll : null,
        ),
        DropdownButtonFormField<String>(
          value: vm.overBudget,
          decoration: InputDecoration(labelText: "Trips over budget".tr()),
          items: [
            DropdownMenuItem(value: "approval", child: Text("Need manager approval".tr())),
            DropdownMenuItem(value: "reject", child: Text("Are refused".tr())),
          ],
          onChanged: enabled ? (v) => vm.setOverBudget(v ?? "approval") : null,
        ),
        TextField(controller: vm.perDayTEC, enabled: enabled, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: "Maximum trips per employee per day".tr())),
        const SizedBox(height: 8),
        HStack([
          "${"Allowed hours".tr()}: ${vm.from != null && vm.until != null ? "${vm.from}–${vm.until}" : "any time".tr()}".text.sm.make().expand(),
          if (enabled) TextButton(onPressed: () => vm.pickTime(start: true), child: Text("From".tr())),
          if (enabled) TextButton(onPressed: () => vm.pickTime(start: false), child: Text("Until".tr())),
          if (enabled && vm.from != null) IconButton(onPressed: vm.clearHours, icon: const Icon(Icons.clear, size: 18)),
        ]),
        Wrap(
          spacing: 4,
          children: List.generate(7, (i) => FilterChip(
                label: Text(dayNames[i].tr()),
                selected: vm.days.contains(i + 1),
                onSelected: enabled ? (_) => vm.toggleDay(i + 1) : null,
              )),
        ),
        "No days selected means any day.".tr().text.xs.gray600.make(),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text("Policy active".tr()),
          value: vm.policyActive,
          onChanged: enabled ? vm.setPolicyActive : null,
        ),
        if (enabled) CustomButton(title: "Save travel policy".tr(), onPressed: vm.savePolicy).h(44),
      ]),
    );
  }
}
