import 'package:flutter/material.dart';
import 'package:fuodz/constants/app_strings.dart';
import 'package:fuodz/models/shared_route.dart';
import 'package:fuodz/utils/ui_spacer.dart';
import 'package:fuodz/view_models/shared_routes.vm.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:fuodz/widgets/buttons/custom_button.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

/// ROUTE-BASED SHARED RIDES (customer) — browse available fixed routes.
/// Feature-gated: when the backend reports routes are off, a clear
/// "not available" state is shown instead of an empty or broken list.
class SharedRoutesPage extends StatelessWidget {
  const SharedRoutesPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<SharedRoutesViewModel>.reactive(
      viewModelBuilder: () => SharedRoutesViewModel(context),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        return BasePage(
          title: "Shared Routes".tr(),
          showAppBar: true,
          showLeadingAction: true,
          isLoading: vm.isBusy,
          body: RefreshIndicator(
            onRefresh: vm.loadRoutes,
            child: _body(vm),
          ),
        );
      },
    );
  }

  Widget _body(SharedRoutesViewModel vm) {
    if (vm.isUnavailable) {
      return _message(
        icon: Icons.info_outline,
        title: "Shared Routes aren't available yet".tr(),
        subtitle: "Please check back later.".tr(),
      );
    }
    if (vm.lastError != null && vm.routes.isEmpty) {
      return _message(
        icon: Icons.wifi_off_rounded,
        title: "Couldn't load routes".tr(),
        subtitle: vm.lastError,
        onRetry: vm.retry,
      );
    }
    if (vm.isEmpty) {
      return _message(
        icon: Icons.alt_route_rounded,
        title: "No shared routes right now".tr(),
        subtitle: "New routes will appear here when they open.".tr(),
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: vm.routes.length,
      separatorBuilder: (_, __) => UiSpacer.verticalSpace(space: 12),
      itemBuilder: (context, i) => _routeCard(vm, vm.routes[i]),
    );
  }

  Widget _routeCard(SharedRoutesViewModel vm, SharedRoute route) {
    return InkWell(
      onTap: route.bookable ? () => vm.openRoute(route) : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: route.name.text.semiBold.lg.make(),
                ),
                _statusChip(route),
              ],
            ),
            UiSpacer.verticalSpace(space: 6),
            Row(
              children: [
                const Icon(Icons.trip_origin, size: 14),
                UiSpacer.horizontalSpace(space: 6),
                Expanded(
                  child: ((route.origin.label ?? route.name) +
                          "  →  " +
                          (route.destination.label ?? ""))
                      .text
                      .gray700
                      .sm
                      .make(),
                ),
              ],
            ),
            UiSpacer.verticalSpace(space: 10),
            Row(
              children: [
                "From ${AppStrings.currencySymbol}${route.estimatedFare.toStringAsFixed(2)}"
                    .text
                    .semiBold
                    .make(),
                const Spacer(),
                if (route.bookable)
                  "${route.availableSeats} ${'seats'.tr()}".text.sm.gray600.make()
                else
                  _statusLabel(route).text.sm.gray600.make(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(SharedRoute route) {
    final color = route.bookable
        ? Colors.green
        : (route.isComingSoon ? Colors.orange : Colors.grey);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: _statusLabel(route).text.color(color).sm.make(),
    );
  }

  String _statusLabel(SharedRoute route) {
    if (route.bookable) return "Available".tr();
    if (route.isComingSoon) return "Coming soon".tr();
    return "Unavailable".tr();
  }

  Widget _message({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onRetry,
  }) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        UiSpacer.verticalSpace(space: 80),
        Icon(icon, size: 56, color: Colors.grey),
        UiSpacer.verticalSpace(space: 12),
        title.text.center.lg.semiBold.makeCentered(),
        if (subtitle != null) ...[
          UiSpacer.verticalSpace(space: 6),
          subtitle.text.center.gray600.makeCentered().px16(),
        ],
        if (onRetry != null) ...[
          UiSpacer.verticalSpace(space: 16),
          CustomButton(title: "Retry".tr(), onPressed: onRetry).wh(140, 40).centered(),
        ],
      ],
    ).px16();
  }
}
