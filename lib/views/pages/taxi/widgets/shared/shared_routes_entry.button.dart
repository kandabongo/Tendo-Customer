import 'package:flutter/material.dart';
import 'package:fuodz/extensions/context.dart';
import 'package:fuodz/requests/shared_ride.request.dart';
import 'package:fuodz/views/pages/taxi/shared/shared_routes.page.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:velocity_x/velocity_x.dart';

/// ROUTE-BASED SHARED RIDES (customer) — a self-gating entry into the fixed-route
/// discovery flow. It asks the backend whether routes are enabled and renders
/// NOTHING when they are off (the default), so existing taxi flows are untouched
/// unless the feature is switched on server-side.
class SharedRoutesEntryButton extends StatefulWidget {
  const SharedRoutesEntryButton({Key? key}) : super(key: key);

  @override
  State<SharedRoutesEntryButton> createState() =>
      _SharedRoutesEntryButtonState();
}

class _SharedRoutesEntryButtonState extends State<SharedRoutesEntryButton> {
  bool _enabled = false;
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    bool enabled = false;
    try {
      enabled = await SharedRideRequest().routesEnabled();
    } catch (_) {
      enabled = false;
    }
    if (mounted) {
      setState(() {
        _enabled = enabled;
        _checked = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked || !_enabled) {
      return const SizedBox.shrink();
    }
    final color = Theme.of(context).colorScheme.primary;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => context.push((_) => const SharedRoutesPage()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.35)),
        ),
        child: Row(
          children: [
            Icon(Icons.alt_route_rounded, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: "Browse shared routes".tr().text.medium.color(color).make(),
            ),
            Icon(Icons.chevron_right, size: 18, color: color),
          ],
        ),
      ),
    );
  }
}
