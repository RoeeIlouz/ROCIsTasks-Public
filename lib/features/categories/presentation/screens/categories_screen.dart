import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rocis_tasks/features/tasks/presentation/providers/task_provider.dart';
import 'package:rocis_tasks/core/services/subscription_service.dart';
import 'package:rocis_tasks/features/categories/domain/models/category.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';
import 'package:rocis_tasks/core/services/validation_service.dart';
import 'package:rocis_tasks/core/utils/icon_utils.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rocis_tasks/shared/ui/widgets/glass_container.dart';
import 'package:rocis_tasks/shared/ui/theme/theme_service.dart';
import 'package:rocis_tasks/shared/ui/widgets/app_color_picker_sheet.dart';
import 'package:rocis_tasks/shared/ui/widgets/easter_egg_spinner.dart';
import 'package:rocis_tasks/features/categories/presentation/widgets/share_list_action.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.categories,
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
      ),
      body: Consumer<TaskProvider>(
        builder: (context, provider, child) {
          final categories = provider.categories;

          if (categories.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.category_outlined,
                    size: 80,
                    color: theme.disabledColor.withValues(alpha: 0.2),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.noCategoriesYet,
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: theme.disabledColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _showCategorySheet(context),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(
                      l10n.addCategory,
                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              return GlassContainer(
                margin: const EdgeInsets.only(bottom: 12),
                borderRadius: BorderRadius.circular(20),
                child: Semantics(
                  label: AppLocalizations.of(
                    context,
                  )!.a11yCategory(category.name),
                  hint: AppLocalizations.of(context)!.a11yEditCategory,
                  child: Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      onTap: () =>
                          _showCategorySheet(context, category: category),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Color(
                            category.colorValue,
                          ).withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          IconUtils.getIconData(category.iconCode),
                          color: Color(category.colorValue),
                          size: 24,
                        ),
                      ),
                      title: Text(
                        category.name,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (category.isPrivate)
                            Icon(
                              Icons.lock_rounded,
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.7,
                              ),
                              size: 18,
                            ),
                          if (ShareListAction.canShare(context, category))
                            IconButton(
                              tooltip: AppLocalizations.of(context)!.shareList,
                              icon: Icon(
                                Icons.share_rounded,
                                color: theme.colorScheme.primary.withValues(
                                  alpha: 0.8,
                                ),
                              ),
                              onPressed: () =>
                                  ShareListAction.share(context, category),
                            ),
                          Semantics(
                            label: AppLocalizations.of(
                              context,
                            )!.a11yDeleteCategory,
                            button: true,
                            child: IconButton(
                              tooltip: AppLocalizations.of(
                                context,
                              )!.a11yDeleteCategory,
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: theme.colorScheme.error.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                              onPressed: () {
                                provider.deleteCategory(category.id);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: Consumer<TaskProvider>(
        builder: (context, provider, child) {
          final isAtLimit = !provider.canAddCategory;
          final theme = Theme.of(context);
          final themeService = Provider.of<ThemeService>(context);
          final subscriptionService = Provider.of<SubscriptionService>(context);
          final useGlass = themeService.glassActive(
            subscriptionService.isPremium,
          );

          return EasterEggSpinner(
            child: GlassContainer(
              borderRadius: BorderRadius.circular(16),
              elevation: 4.0,
              color: useGlass
                  ? theme.colorScheme.primary.withValues(alpha: 0.15)
                  : theme.colorScheme.primary,
              opacity: 0.15,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _showCategorySheet(context),
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isAtLimit ? Icons.lock_rounded : Icons.add_rounded,
                          size: isAtLimit ? 18 : 24,
                          color: useGlass
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onPrimary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.addCategory,
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            color: useGlass
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onPrimary,
                          ),
                        ),
                        if (isAtLimit) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'PRO',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showCategorySheet(BuildContext context, {Category? category}) {
    final provider = Provider.of<TaskProvider>(context, listen: false);

    // Check limit only if creating new category (not editing)
    if (category == null && !provider.canAddCategory) {
      final subscriptionService = Provider.of<SubscriptionService>(
        context,
        listen: false,
      );
      subscriptionService.showPaywall(source: PaywallSource.categoryLimit);
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CategorySheet(category: category),
    );
  }
}

class _CategorySheet extends StatefulWidget {
  final Category? category;

  const _CategorySheet({this.category});

  @override
  State<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<_CategorySheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late int _selectedColor;
  late int _selectedIcon;
  late bool _isPrivate;

  static const List<Color> _colors = [
    Color(0xFF6366F1), // Indigo
    Color(0xFF10B981), // Emerald
    Color(0xFFF59E0B), // Amber
    Color(0xFFEF4444), // Red
    Color(0xFFEC4899), // Pink
    Color(0xFF8B5CF6), // Violet
    Color(0xFF3B82F6), // Blue
    Color(0xFF06B6D4), // Cyan
    Color(0xFF14B8A6), // Teal
    Color(0xFF84CC16), // Lime
    Color(0xFFEAB308), // Yellow
    Color(0xFFF97316), // Orange
    Color(0xFF78350F), // Brown
    Color(0xFF64748B), // Slate
    Color(0xFFE11D48), // Rose
    Color(0xFFFB7185), // Coral
    Color(0xFFD946EF), // Fuchsia
    Color(0xFF6D28D9), // Deep Purple
    Color(0xFF1D4ED8), // Navy Blue
    Color(0xFF0EA5E9), // Sky Blue
    Color(0xFF34D399), // Mint
    Color(0xFF15803D), // Forest Green
    Color(0xFFB45309), // Warm Bronze
    Color(0xFF334155), // Charcoal
  ];

  final List<IconData> _icons = IconUtils.categoryIcons;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.category?.name ?? '');
    _selectedColor = widget.category?.colorValue ?? _colors.first.toARGB32();
    _selectedIcon = widget.category?.iconCode ?? Icons.category.codePoint;
    _isPrivate = widget.category?.isPrivate ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final subscriptionService = Provider.of<SubscriptionService>(
      context,
      listen: true,
    );

    return GlassContainer(
      opacity: 0.9,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      padding: EdgeInsets.only(
        // Keyboard and the system navigation bar.
        bottom:
            MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).viewPadding.bottom +
            24,
        top: 12,
        left: 24,
        right: 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: theme.dividerColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              widget.category == null ? l10n.newCategory : l10n.editCategory,
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),

            // Preview Section
            Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Color(_selectedColor).withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  IconUtils.getIconData(_selectedIcon),
                  color: Color(_selectedColor),
                  size: 48,
                ),
              ),
            ),
            const SizedBox(height: 32),

            Form(
              key: _formKey,
              child: TextFormField(
                controller: _nameController,
                onChanged: (value) => setState(() {}),
                style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  labelText: l10n.name,
                  labelStyle: GoogleFonts.outfit(),
                  prefixIcon: const Icon(Icons.edit_rounded, size: 22),
                  filled: true,
                  fillColor: theme.brightness == Brightness.light
                      ? Colors.grey.withValues(alpha: 0.05)
                      : Colors.white.withValues(alpha: 0.05),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(18),
                ),
                maxLength: 30,
                validator: ValidationService.validateCategoryName,
              ),
            ),
            const SizedBox(height: 28),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                _isPrivate ? Icons.lock_rounded : Icons.lock_open_rounded,
              ),
              title: Text(
                l10n.privateCategory,
                style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                l10n.privateCategorySubtitle,
                style: GoogleFonts.outfit(fontSize: 13),
              ),
              value: _isPrivate,
              onChanged: (value) {
                if (!subscriptionService.isPremium) {
                  subscriptionService.showPaywall(
                    source: PaywallSource.privateCategory,
                  );
                  return;
                }
                setState(() => _isPrivate = value);
              },
            ),
            const SizedBox(height: 16),

            Text(
              l10n.color,
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 50,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _colors.length + 1,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  if (index == _colors.length) {
                    final isCustomSelected = !_colors.any(
                      (c) => c.toARGB32() == _selectedColor,
                    );
                    return Semantics(
                      label: l10n.customColor,
                      selected: isCustomSelected,
                      button: true,
                      child: GestureDetector(
                        onTap: () {
                          AppColorPickerSheet.show(
                            context: context,
                            title: l10n.customColor,
                            initialColor: Color(_selectedColor),
                            presetColors: _colors,
                            onColorChanged: (newColor) {
                              setState(
                                () => _selectedColor = newColor.toARGB32(),
                              );
                            },
                          );
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: isCustomSelected
                                ? Color(_selectedColor)
                                : theme.colorScheme.surfaceContainerHighest
                                      .withValues(alpha: 0.5),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isCustomSelected
                                  ? theme.colorScheme.onSurface
                                  : theme.colorScheme.outline.withValues(
                                      alpha: 0.4,
                                    ),
                              width: isCustomSelected ? 3 : 1.5,
                            ),
                            boxShadow: [
                              if (isCustomSelected)
                                BoxShadow(
                                  color: Color(
                                    _selectedColor,
                                  ).withValues(alpha: 0.4),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                            ],
                          ),
                          child: Icon(
                            isCustomSelected
                                ? Icons.check_rounded
                                : Icons.colorize_rounded,
                            size: 20,
                            color: isCustomSelected
                                ? (Color(_selectedColor).computeLuminance() >
                                          0.5
                                      ? Colors.black
                                      : Colors.white)
                                : theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    );
                  }

                  final color = _colors[index];
                  final isSelected = _selectedColor == color.toARGB32();
                  return Semantics(
                    label: AppLocalizations.of(
                      context,
                    )!.a11yColorOption('${index + 1}'),
                    selected: isSelected,
                    button: true,
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _selectedColor = color.toARGB32()),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(
                                  color: theme.colorScheme.onSurface,
                                  width: 3,
                                )
                              : null,
                        ),
                        child: isSelected
                            ? Icon(
                                Icons.check_rounded,
                                size: 24,
                                color: color.computeLuminance() > 0.5
                                    ? Colors.black
                                    : Colors.white,
                              )
                            : null,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 28),

            Text(
              l10n.icon,
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              itemCount: _icons.length,
              itemBuilder: (context, index) {
                final icon = _icons[index];
                final isSelected = _selectedIcon == icon.codePoint;
                return Semantics(
                  label: AppLocalizations.of(
                    context,
                  )!.a11yIconOption('${index + 1}'),
                  selected: isSelected,
                  button: true,
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedIcon = icon.codePoint),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Color(_selectedColor).withValues(alpha: 0.1)
                            : theme.brightness == Brightness.light
                            ? Colors.grey.withValues(alpha: 0.05)
                            : Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? Color(_selectedColor)
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        icon,
                        color: isSelected
                            ? Color(_selectedColor)
                            : theme.disabledColor,
                        size: 24,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 40),

            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      l10n.cancel,
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        final taskProvider = Provider.of<TaskProvider>(
                          context,
                          listen: false,
                        );

                        if (widget.category != null) {
                          taskProvider.updateCategory(
                            widget.category!,
                            name: _nameController.text.trim(),
                            colorValue: _selectedColor,
                            iconCode: _selectedIcon,
                            isPrivate: _isPrivate,
                          );
                        } else {
                          taskProvider.addCategory(
                            _nameController.text.trim(),
                            _selectedColor,
                            _selectedIcon,
                            isPrivate: _isPrivate,
                          );
                        }
                        Navigator.pop(context);
                      }
                    },
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Color(_selectedColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 2,
                    ),
                    child: Text(
                      widget.category == null ? l10n.add : l10n.save,
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
