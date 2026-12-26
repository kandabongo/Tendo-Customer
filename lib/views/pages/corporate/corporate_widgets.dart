import 'package:flutter/material.dart';
import 'package:fuodz/utils/ui_spacer.dart';
import 'package:fuodz/widgets/buttons/custom_button.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:velocity_x/velocity_x.dart';

/// Small shared building blocks for the Corporate screens (native Tendo styling).
class CorporateCard extends StatelessWidget {
  const CorporateCard({required this.child, this.onTap, this.color, Key? key}) : super(key: key);

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color ?? Colors.grey.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: child,
      ),
    );
  }
}

class CompanyPaidBadge extends StatelessWidget {
  const CompanyPaidBadge({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.business_rounded, size: 14, color: Colors.green),
          UiSpacer.horizontalSpace(space: 4),
          "Company paid".tr().text.sm.color(Colors.green).make(),
        ],
      ),
    );
  }
}

class CorporateStatusChip extends StatelessWidget {
  const CorporateStatusChip({required this.status, required this.label, Key? key}) : super(key: key);

  final String status;
  final String label;

  Color get _color {
    switch (status) {
      case "confirmed":
      case "completed":
        return Colors.green;
      case "pending_approval":
      case "authorizing":
        return Colors.orange;
      case "rejected":
      case "failed":
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: label.text.sm.color(_color).make(),
    );
  }
}

/// Empty / error / unavailable state used by every Corporate list.
Widget corporateMessage({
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

/// Ask for a short reason (rejections). Returns null when cancelled.
Future<String?> askCorporateReason(BuildContext context, {required String title}) async {
  final controller = TextEditingController();
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        maxLength: 255,
        decoration: InputDecoration(hintText: "Reason".tr()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text("Cancel".tr())),
        TextButton(
          onPressed: () {
            final text = controller.text.trim();
            if (text.length >= 3) Navigator.of(ctx).pop(text);
          },
          child: Text("Submit".tr()),
        ),
      ],
    ),
  );
  return result;
}

/// Ask for one line of text (names, references). Returns null when cancelled or empty.
Future<String?> askCorporateText(BuildContext context, {required String title, String? hint, String? initial}) async {
  final controller = TextEditingController(text: initial ?? "");
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(controller: controller, decoration: InputDecoration(hintText: hint)),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text("Cancel".tr())),
        TextButton(
          onPressed: () {
            final t = controller.text.trim();
            if (t.isNotEmpty) Navigator.of(ctx).pop(t);
          },
          child: Text("Save".tr()),
        ),
      ],
    ),
  );
  return result;
}

/// Section title used on the company management screens.
Widget corporateSection(String title) => title.text.semiBold.lg.make().pOnly(top: 16, bottom: 8);
