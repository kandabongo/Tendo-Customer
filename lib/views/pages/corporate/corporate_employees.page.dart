import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/corporate_admin.dart';
import 'package:fuodz/utils/corporate_admin_rules.dart';
import 'package:fuodz/utils/corporate_rules.dart';
import 'package:fuodz/view_models/corporate/corporate_employees.vm.dart';
import 'package:fuodz/views/pages/corporate/corporate_widgets.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// TENDO CORPORATE — employees, invitations and roles.
class CorporateEmployeesPage extends StatelessWidget {
  const CorporateEmployeesPage({required this.membership, Key? key}) : super(key: key);

  final CorporateMembership membership;

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CorporateEmployeesViewModel>.reactive(
      viewModelBuilder: () => CorporateEmployeesViewModel(context, membership),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        return BasePage(
          title: "Employees".tr(),
          showAppBar: true,
          showLeadingAction: true,
          isLoading: vm.isBusy,
          fab: FloatingActionButton.extended(
            onPressed: () => _inviteSheet(context, vm),
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: Text("Invite".tr()),
          ),
          body: RefreshIndicator(
            onRefresh: vm.initialise,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                Wrap(
                  spacing: 6,
                  children: ["all", "active", "invited", "suspended", "deactivated"]
                      .map((f) => ChoiceChip(
                            label: Text((f == "all" ? "All" : CorporateEmployeesViewModel.statusLabel(f)).tr()),
                            selected: vm.filter == f,
                            onSelected: (_) => vm.setFilter(f),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                if (vm.lastError != null) vm.lastError!.text.red600.make(),
                if (vm.visible.isEmpty && !vm.isBusy) "No employees in this view.".tr().text.gray600.make(),
                ...vm.visible.map((m) => _member(vm, m).pOnly(bottom: 10)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _member(CorporateEmployeesViewModel vm, CorporateMemberRow m) {
    final transport = m.services == null || m.services!.contains("transport");
    return CorporateCard(
      child: VStack([
        HStack([
          m.displayName.text.semiBold.make().expand(),
          CorporateStatusChip(
            status: m.isActive ? "confirmed" : (m.isInvited ? "pending_approval" : "cancelled"),
            label: CorporateEmployeesViewModel.statusLabel(m.status).tr(),
          ),
        ]),
        if (m.phone != null) m.phone!.text.sm.gray600.make(),
        "${corporateRoleLabel(m.role).tr()} · ${vm.unitName(vm.branches, m.branchId)} / ${vm.unitName(vm.departments, m.departmentId)}"
            .text
            .sm
            .make(),
        if (!transport) "Company transport: off".tr().text.xs.orange600.make(),
        if (m.role != "owner" && m.status != "deactivated")
          Wrap(spacing: 2, children: [
            if (vm.canAssignRoles) TextButton(onPressed: () => vm.changeRole(m), child: Text("Role".tr())),
            TextButton(onPressed: () => vm.move(m), child: Text("Move".tr())),
            TextButton(onPressed: () => vm.toggleTransport(m), child: Text(transport ? "Turn off transport".tr() : "Turn on transport".tr())),
            if (m.isActive) TextButton(onPressed: () => vm.suspend(m), child: Text("Suspend".tr())),
            if (m.isSuspended) TextButton(onPressed: () => vm.reinstate(m), child: Text("Reinstate".tr())),
            TextButton(onPressed: () => vm.remove(m), child: Text("Remove".tr())),
          ]),
      ]),
    );
  }

  Future<void> _inviteSheet(BuildContext context, CorporateEmployeesViewModel vm) async {
    final nameC = TextEditingController();
    final phoneC = TextEditingController();
    String role = "employee";
    int? branchId;
    int? deptId;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              "Invite employee".tr().text.semiBold.lg.make(),
              TextField(controller: nameC, decoration: InputDecoration(labelText: "Full name".tr())),
              TextField(controller: phoneC, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: "Phone (+260…)".tr())),
              if (vm.canAssignRoles)
                DropdownButtonFormField<String>(
                  value: role,
                  decoration: InputDecoration(labelText: "Role".tr()),
                  items: kCorporateAssignableRoles.map((r) => DropdownMenuItem(value: r, child: Text(corporateRoleLabel(r).tr()))).toList(),
                  onChanged: (v) => setState(() => role = v ?? "employee"),
                ),
              if (vm.branches.isNotEmpty)
                DropdownButtonFormField<int>(
                  value: branchId,
                  decoration: InputDecoration(labelText: "Branch".tr()),
                  items: vm.branches.map((b) => DropdownMenuItem(value: b.id, child: Text(b.name))).toList(),
                  onChanged: (v) => setState(() => branchId = v),
                ),
              if (vm.departments.isNotEmpty)
                DropdownButtonFormField<int>(
                  value: deptId,
                  decoration: InputDecoration(labelText: "Department".tr()),
                  items: vm.departments.map((d) => DropdownMenuItem(value: d.id, child: Text(d.name))).toList(),
                  onChanged: (v) => setState(() => deptId = v),
                ),
              const SizedBox(height: 12),
              "The phone number must match the employee's Tendo account. They accept in the app under My company.".tr().text.xs.gray600.make(),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  final err = CorporateEmployeesViewModel.validateInvite(nameC.text, phoneC.text);
                  if (err != null) {
                    vm.toastError(err.tr());
                    return;
                  }
                  Navigator.of(ctx).pop();
                  vm.invite(name: nameC.text.trim(), phone: phoneC.text.trim(), role: role, branchId: branchId, departmentId: deptId);
                },
                child: Text("Send invitation".tr()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
