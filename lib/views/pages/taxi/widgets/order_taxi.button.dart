import 'package:flutter/material.dart';
import 'package:fuodz/constants/app_strings.dart';
import 'package:fuodz/extensions/string.dart';
import 'package:fuodz/services/app_currency_system.service.dart';
import 'package:fuodz/utils/ui_spacer.dart';
import 'package:fuodz/utils/utils.dart';
import 'package:fuodz/view_models/taxi.vm.dart';
import 'package:fuodz/views/pages/cart/widgets/amount_tile.dart';
import 'package:fuodz/widgets/buttons/custom_button.dart';
import 'package:fuodz/widgets/currency_hstack.dart';
import 'package:fuodz/widgets/directional_chevron.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:velocity_x/velocity_x.dart';

class OrderTaxiButton extends StatelessWidget {
  const OrderTaxiButton(this.vm, {Key? key}) : super(key: key);

  final TaxiViewModel vm;

  @override
  Widget build(BuildContext context) {
    //
    final currencySymbol =
        (vm.selectedVehicleType?.currency != null
            ? vm.selectedVehicleType?.currency?.symbol
            : AppStrings.currentCurrencySymbol);
    final textColor = Utils.textColorByTheme();
    //
    return Visibility(
      visible: vm.selectedVehicleType != null,
      child: VStack([
        5.heightBox,
        //possible driver eta
        if (vm.possibleDriverETA != null)
          AmountTile(
            "Avg. Driver ETA".tr(),
            "~ ${vm.possibleDriverETA}" + "min(s)".tr() + "",
            amountStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ).px(12),

        //surge rate
        if (vm.selectedVehicleType != null && vm.selectedVehicleType!.hasSurge)
          //show surge rate
          AmountTile(
            "Surge".tr(),
            "x${vm.selectedVehicleType!.surgeRate}",
            amountStyle: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.red,
            ),
          ).px(12),

        //
        5.heightBox,
        CustomButton(
          loading: vm.isBusy || vm.busy("summary") ||
              (vm.isSharedMode && vm.busy("sharedQuote")),
          shapeRadius: 0,
          isFixedHeight: false,
          height: context.percentHeight * 7,
          child: Padding(
            padding: const EdgeInsets.all(0),
            child: HStack(
              [
                "Book".tr().text.medium.color(textColor).xl.make().expand(),
                UiSpacer.hSpace(10),
                // SHARED RIDES: in Shared mode the amount is ONLY the server
                // shared quote (vm.displayTotal); never the private total.
                if (vm.isSharedMode && vm.busy("sharedQuote"))
                  "...".text.color(textColor).bold.xl.make()
                else if (vm.displayTotal == null)
                  "--".text.color(textColor).bold.xl.make()
                else
                  CurrencyHStack([
                    "${currencySymbol} ".text.bold.color(textColor).xl2.make(),
                    Visibility(
                      visible: (vm.displaySubTotal ?? 0) > vm.displayTotal!,
                      child: HStack([
                        "${(vm.displaySubTotal ?? 0).convertIf(vm.selectedVehicleType?.currency == null).currencyValueFormat()}"
                            .text
                            .color(textColor)
                            .medium
                            .lineThrough
                            .make(),
                        "${vm.displayTotal!.convertIf(vm.selectedVehicleType?.currency == null).currencyValueFormat()}"
                            .text
                            .color(textColor)
                            .semiBold
                            .xl
                            .make(),
                      ]),
                    ),
                    Visibility(
                      visible: !((vm.displaySubTotal ?? 0) > vm.displayTotal!),
                      child:
                          "${vm.displayTotal!.convertIf(vm.selectedVehicleType?.currency == null).currencyValueFormat()}"
                              .text
                              .color(textColor)
                              .bold
                              .xl
                              .make(),
                    ),
                  ]),
                //
                DirectionalChevron()
                    .centered()
                    .box
                    .roundedFull
                    .color(textColor)
                    .make(),
              ],
              spacing: 10,
              crossAlignment: CrossAxisAlignment.center,
            ),
          ),
          onPressed: vm.canBook ? vm.processNewOrder : null,
        ).wFull(context),
      ], spacing: 5),
    );
  }
}
