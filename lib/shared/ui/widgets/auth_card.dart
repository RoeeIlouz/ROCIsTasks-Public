import 'package:flutter/material.dart';
import 'package:rocis_tasks/shared/ui/widgets/glass_container.dart';

/// Lays out a sign-in or sign-up form.
///
/// On phones the fields keep the full width. From [cardBreakpoint] up (web,
/// tablets, desktop) the form is capped at [maxWidth] and sits on a card, so
/// fields and buttons do not stretch across a wide window.
class AuthCard extends StatelessWidget {
  const AuthCard({super.key, required this.children, this.maxWidth = 440});

  final List<Widget> children;
  final double maxWidth;

  static const double cardBreakpoint = 600;

  @override
  Widget build(BuildContext context) {
    final form = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );

    if (MediaQuery.sizeOf(context).width < cardBreakpoint) return form;

    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 40),
      borderRadius: BorderRadius.circular(28),
      child: form,
    );
  }
}
