import 'package:flutter/material.dart';
import 'package:fuodz/models/corporate.dart';
import 'package:fuodz/models/corporate_admin.dart';
import 'package:fuodz/view_models/corporate/corporate_structure.vm.dart';
import 'package:fuodz/views/pages/corporate/corporate_widgets.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// TENDO CORPORATE — branches and departments.
class CorporateStructurePage extends StatelessWidget {
  const CorporateStructurePage({required this.membership, Key? key}) : super(key: key);

  final CorporateMembership membership;

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CorporateStructureViewModel>.reactive(
      viewModelBuilder: () => CorporateStructureViewModel(context, membership),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        final c = vm.company;
        return BasePage(
          title: "Branches and departments".tr(),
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
                  "Branches".tr().text.semiBold.lg.make().expand(),
                  if (vm.canBranches) TextButton.icon(onPressed: vm.addBranch, icon: const Icon(Icons.add), label: Text("Add".tr())),
                ]),
                if (c != null && c.branches.isEmpty) "No branches yet.".tr().text.gray600.make(),
                ...?c?.branches.map((b) => _unit(
                      vm,
                      b,
                      subtitle: "${"Manager".tr()}: ${vm.memberName(b.managerMemberId)}${b.isActive ? "" : " · ${"Inactive".tr()}"}",
                      onRename: vm.canBranches ? () => vm.renameBranch(b) : null,
                      onManager: vm.canBranches ? () => vm.chooseManager(branch: true, unit: b) : null,
                      onToggle: vm.canBranches ? () => vm.toggleBranch(b) : null,
                      active: b.isActive,
                    )),
                const SizedBox(height: 16),
                HStack([
                  "Departments".tr().text.semiBold.lg.make().expand(),
                  if (vm.canDepartments) TextButton.icon(onPressed: () => _addDepartment(context, vm), icon: const Icon(Icons.add), label: Text("Add".tr())),
                ]),
                if (c != null && c.departments.isEmpty) "No departments yet.".tr().text.gray600.make(),
                ...?c?.departments.map((d) => _unit(
                      vm,
                      d,
                      subtitle: "${vm.branchName(d.branchId)} · ${"Manager".tr()}: ${vm.memberName(d.managerMemberId)}",
                      onRename: vm.canDepartments ? () => vm.renameDepartment(d) : null,
                      onManager: vm.canDepartments ? () => vm.chooseManager(branch: false, unit: d) : null,
                    )),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _addDepartment(BuildContext context, CorporateStructureViewModel vm) async {
    final branches = vm.company?.branches ?? [];
    if (branches.isEmpty) {
      await vm.addDepartment();
      return;
    }
    final picked = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        children: [
          ListTile(title: Text("Company-wide".tr()), onTap: () => Navigator.of(ctx).pop(-1)),
          ...branches.map((b) => ListTile(title: Text(b.name), onTap: () => Navigator.of(ctx).pop(b.id))),
        ],
      ),
    );
    if (picked == null) return;
    await vm.addDepartment(branchId: picked == -1 ? null : picked);
  }

  Widget _unit(
    CorporateStructureViewModel vm,
    CorporateUnit u, {
    required String subtitle,
    VoidCallback? onRename,
    VoidCallback? onManager,
    VoidCallback? onToggle,
    bool active = true,
  }) {
    return CorporateCard(
      child: VStack([
        u.name.text.semiBold.make(),
        subtitle.text.sm.gray600.make(),
        Wrap(spacing: 4, children: [
          if (onRename != null) TextButton(onPressed: onRename, child: Text("Rename".tr())),
          if (onManager != null) TextButton(onPressed: onManager, child: Text("Manager".tr())),
          if (onToggle != null) TextButton(onPressed: onToggle, child: Text(active ? "Deactivate".tr() : "Activate".tr())),
        ]),
      ]),
    ).pOnly(bottom: 10);
  }
}
