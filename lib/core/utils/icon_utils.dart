import 'package:flutter/material.dart';

class IconUtils {
  static const List<IconData> categoryIcons = [
    Icons.category,
    Icons.work,
    Icons.home,
    Icons.school,
    Icons.flight,
    Icons.local_cafe,
    Icons.local_grocery_store,
    Icons.fitness_center,
    Icons.local_hospital,
    Icons.code,
    Icons.build,
    Icons.pets,
    Icons.local_florist,
    Icons.wifi,
    Icons.local_dining,
    Icons.directions_car,
    Icons.directions_bus,
    Icons.directions_bike,
    Icons.directions_boat,
    Icons.local_mall,
    Icons.local_offer,
    // Expanded general-purpose icons (shared with ROCIs Schedule)
    Icons.account_balance_wallet_rounded,
    Icons.savings_rounded,
    Icons.auto_stories_rounded,
    Icons.headphones_rounded,
    Icons.brush_rounded,
    Icons.camera_alt_rounded,
    Icons.movie_rounded,
    Icons.sports_esports_rounded,
    Icons.family_restroom_rounded,
    Icons.groups_rounded,
    Icons.favorite_rounded,
    Icons.star_rounded,
    Icons.lightbulb_rounded,
    Icons.rocket_launch_rounded,
    Icons.flag_rounded,
    Icons.event_rounded,
    Icons.timer_rounded,
    Icons.medication_rounded,
    Icons.self_improvement_rounded,
    Icons.park_rounded,
    Icons.terrain_rounded,
    Icons.cleaning_services_rounded,
    Icons.card_giftcard_rounded,
  ];

  static IconData getIconData(int codePoint) {
    try {
      return categoryIcons.firstWhere(
        (icon) => icon.codePoint == codePoint,
        orElse: () => Icons.category,
      );
    } catch (_) {
      return Icons.category;
    }
  }
}
