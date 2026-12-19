import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

class AppModernDropdownItem<T> {
  final T value;
  final String label;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailingAction;
  final String? searchKeywords;

  const AppModernDropdownItem({
    required this.value,
    required this.label,
    this.subtitle,
    this.leading,
    this.trailingAction,
    this.searchKeywords,
  });
}

/// Modern animated anchored dropdown menu with smooth spring scale/slide/fade
/// transitions, rotating chevron, optional search, and guaranteed upward opening
/// support (so bottom-bar menus never clip behind the navigation bar).
class AppModernDropdown<T> extends StatefulWidget {
  final T value;
  final List<AppModernDropdownItem<T>> items;
  final ValueChanged<T>? onChanged;
  final String? menuTitle;
  final IconData? leadingIcon;
  final bool preferOpenUpward;
  final bool searchable;
  final String? searchHint;
  final bool isExpanded;
  final bool compact;
  final double maxMenuHeight;
  final double minMenuWidth;

  const AppModernDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.menuTitle,
    this.leadingIcon,
    this.preferOpenUpward = false,
    this.searchable = false,
    this.searchHint,
    this.isExpanded = true,
    this.compact = false,
    this.maxMenuHeight = 320,
    this.minMenuWidth = 190,
  });

  @override
  State<AppModernDropdown<T>> createState() => _AppModernDropdownState<T>();
}

class _AppModernDropdownState<T> extends State<AppModernDropdown<T>> {
  final GlobalKey _triggerKey = GlobalKey();
  bool _isOpen = false;

  AppModernDropdownItem<T>? get _selectedItem {
    for (final item in widget.items) {
      if (item.value == widget.value) return item;
    }
    return widget.items.isNotEmpty ? widget.items.first : null;
  }

  Future<void> _openMenu() async {
    if (widget.onChanged == null || widget.items.isEmpty) return;

    final renderBox = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final offset = renderBox.localToGlobal(Offset.zero);
    final anchorRect = offset & renderBox.size;

    HapticFeedback.selectionClick();
    setState(() => _isOpen = true);

    final selected = await Navigator.of(context, rootNavigator: true).push<T>(
      _ModernDropdownRoute<T>(
        anchorRect: anchorRect,
        items: widget.items,
        selectedValue: widget.value,
        menuTitle: widget.menuTitle,
        preferOpenUpward: widget.preferOpenUpward,
        searchable: widget.searchable,
        searchHint: widget.searchHint ?? AppStrings.of(context).quranSearchPlaceholder,
        barrierDismissLabel: AppStrings.of(context).quranCloseMenu,
        maxMenuHeight: widget.maxMenuHeight,
        minMenuWidth: widget.minMenuWidth,
        textDirection: Directionality.of(context),
      ),
    );

    if (mounted) {
      setState(() => _isOpen = false);
      if (selected != null && selected != widget.value) {
        HapticFeedback.selectionClick();
        widget.onChanged?.call(selected);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final primary = context.themeColors.primary;
    final onBg = context.themeColors.onBackground;
    final enabled = widget.onChanged != null && widget.items.isNotEmpty;
    final selectedLabel = _selectedItem?.label ?? '';

    final bgColor = _isOpen
        ? primary.withValues(alpha: isDark ? 0.22 : 0.12)
        : primary.withValues(alpha: isDark ? 0.11 : 0.06);
    final borderColor = _isOpen
        ? primary.withValues(alpha: 0.72)
        : primary.withValues(alpha: isDark ? 0.22 : 0.15);

    final child = Material(
      color: Colors.transparent,
      child: InkWell(
        key: _triggerKey,
        borderRadius: BorderRadius.circular(13),
        onTap: enabled ? _openMenu : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 190),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 10 : 12,
            vertical: widget.compact ? 7 : 9,
          ),
          decoration: BoxDecoration(
            color: enabled ? bgColor : onBg.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: enabled ? borderColor : onBg.withValues(alpha: 0.12),
              width: _isOpen ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: widget.isExpanded ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (widget.leadingIcon != null) ...[
                Icon(
                  widget.leadingIcon,
                  size: widget.compact ? 15 : 17,
                  color: enabled ? primary : onBg.withValues(alpha: 0.4),
                ),
                const SizedBox(width: 6),
              ],
              if (widget.isExpanded)
                Expanded(
                  child: Text(
                    selectedLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: widget.compact ? 12.5 : 13.5,
                      fontWeight: FontWeight.w700,
                      color: enabled ? onBg : onBg.withValues(alpha: 0.45),
                    ),
                  ),
                )
              else
                Flexible(
                  child: Text(
                    selectedLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: widget.compact ? 12.5 : 13.5,
                      fontWeight: FontWeight.w700,
                      color: enabled ? onBg : onBg.withValues(alpha: 0.45),
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              AnimatedRotation(
                turns: _isOpen ? 0.5 : 0.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: Icon(
                  widget.preferOpenUpward
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: widget.compact ? 18 : 20,
                  color: enabled ? primary : onBg.withValues(alpha: 0.4),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return child;
  }
}

/// Modern animated icon-triggered popover menu (e.g., top bar 3-dots or alarm
/// repeat icon) sharing the exact same animated floating card style as
/// [AppModernDropdown].
class AppModernIconMenu<T> extends StatefulWidget {
  final Widget icon;
  final String? tooltip;
  final String? menuTitle;
  final T? selectedValue;
  final List<AppModernDropdownItem<T>> items;
  final ValueChanged<T> onSelected;
  final double minMenuWidth;
  final double maxMenuHeight;

  const AppModernIconMenu({
    super.key,
    required this.icon,
    required this.items,
    required this.onSelected,
    this.tooltip,
    this.menuTitle,
    this.selectedValue,
    this.minMenuWidth = 215,
    this.maxMenuHeight = 320,
  });

  @override
  State<AppModernIconMenu<T>> createState() => _AppModernIconMenuState<T>();
}

class _AppModernIconMenuState<T> extends State<AppModernIconMenu<T>> {
  final GlobalKey _triggerKey = GlobalKey();

  Future<void> _openMenu() async {
    if (widget.items.isEmpty) return;
    final renderBox = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final offset = renderBox.localToGlobal(Offset.zero);
    final anchorRect = offset & renderBox.size;

    HapticFeedback.selectionClick();
    final selected = await Navigator.of(context, rootNavigator: true).push<T>(
      _ModernDropdownRoute<T>(
        anchorRect: anchorRect,
        items: widget.items,
        selectedValue: widget.selectedValue,
        menuTitle: widget.menuTitle,
        preferOpenUpward: false,
        searchable: false,
        searchHint: '',
        barrierDismissLabel: AppStrings.of(context).quranCloseMenu,
        maxMenuHeight: widget.maxMenuHeight,
        minMenuWidth: widget.minMenuWidth,
        textDirection: Directionality.of(context),
      ),
    );

    if (mounted && selected != null) {
      HapticFeedback.selectionClick();
      widget.onSelected(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: _triggerKey,
      tooltip: widget.tooltip,
      icon: widget.icon,
      onPressed: _openMenu,
    );
  }
}

class _ModernDropdownRoute<T> extends PopupRoute<T> {
  final Rect anchorRect;
  final List<AppModernDropdownItem<T>> items;
  final T? selectedValue;
  final String? menuTitle;
  final bool preferOpenUpward;
  final bool searchable;
  final String searchHint;
  final String barrierDismissLabel;
  final double maxMenuHeight;
  final double minMenuWidth;
  final TextDirection textDirection;

  _ModernDropdownRoute({
    required this.anchorRect,
    required this.items,
    required this.selectedValue,
    required this.menuTitle,
    required this.preferOpenUpward,
    required this.searchable,
    required this.searchHint,
    required this.barrierDismissLabel,
    required this.maxMenuHeight,
    required this.minMenuWidth,
    required this.textDirection,
  });

  @override
  Color? get barrierColor => Colors.black.withValues(alpha: 0.18);

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => barrierDismissLabel;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 240);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 170);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final media = MediaQuery.of(context);
    final screenSize = media.size;
    final topSafe = media.padding.top + 12;
    final bottomSafe = media.padding.bottom + media.viewInsets.bottom + 12;

    final spaceAbove = (anchorRect.top - topSafe - 8).clamp(120.0, maxMenuHeight);
    final spaceBelow =
        (screenSize.height - bottomSafe - anchorRect.bottom - 8).clamp(120.0, maxMenuHeight);

    final estimatedContentHeight = (items.length * 52.0) +
        (menuTitle != null ? 44.0 : 0.0) +
        (searchable ? 56.0 : 0.0) +
        20.0;

    final bool openUpward;
    if (preferOpenUpward) {
      openUpward = true;
    } else {
      openUpward = spaceBelow < estimatedContentHeight && spaceAbove > spaceBelow;
    }

    final effectiveMaxHeight = (openUpward ? spaceAbove : spaceBelow)
        .clamp(120.0, maxMenuHeight);

    final desiredWidth = anchorRect.width < minMenuWidth
        ? minMenuWidth
        : anchorRect.width;
    final menuWidth = desiredWidth.clamp(160.0, screenSize.width - 24.0);

    double left = textDirection == TextDirection.rtl
        ? anchorRect.right - menuWidth
        : anchorRect.left;
    left = left.clamp(12.0, screenSize.width - menuWidth - 12.0);

    final curvedFade = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final curvedScale = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInCubic,
    );

    return Directionality(
      textDirection: textDirection,
      child: Stack(
        children: [
          Positioned(
            left: left,
            top: openUpward ? null : (anchorRect.bottom + 8),
            bottom: openUpward ? (screenSize.height - anchorRect.top + 8) : null,
            width: menuWidth,
            child: FadeTransition(
              opacity: curvedFade,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: Offset(0, openUpward ? 0.08 : -0.08),
                  end: Offset.zero,
                ).animate(curvedFade),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.92, end: 1.0).animate(curvedScale),
                  alignment: openUpward ? Alignment.bottomCenter : Alignment.topCenter,
                  child: _ModernDropdownMenuCard<T>(
                    items: items,
                    selectedValue: selectedValue,
                    menuTitle: menuTitle,
                    searchable: searchable,
                    searchHint: searchHint,
                    maxHeight: effectiveMaxHeight,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModernDropdownMenuCard<T> extends StatefulWidget {
  final List<AppModernDropdownItem<T>> items;
  final T? selectedValue;
  final String? menuTitle;
  final bool searchable;
  final String searchHint;
  final double maxHeight;

  const _ModernDropdownMenuCard({
    required this.items,
    required this.selectedValue,
    required this.menuTitle,
    required this.searchable,
    required this.searchHint,
    required this.maxHeight,
  });

  @override
  State<_ModernDropdownMenuCard<T>> createState() => _ModernDropdownMenuCardState<T>();
}

class _ModernDropdownMenuCardState<T> extends State<_ModernDropdownMenuCard<T>> {
  final TextEditingController _searchController = TextEditingController();
  late final ScrollController _scrollController;
  String _query = '';

  @override
  void initState() {
    super.initState();
    final selectedIdx = widget.items.indexWhere((e) => e.value == widget.selectedValue);
    final initialOffset = selectedIdx > 2 ? (selectedIdx - 2) * 50.0 : 0.0;
    _scrollController = ScrollController(initialScrollOffset: initialOffset);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<AppModernDropdownItem<T>> get _filteredItems {
    final trimmed = _query.trim().removeTashkil.toLowerCase();
    if (trimmed.isEmpty) return widget.items;
    return widget.items.where((item) {
      final hay =
          '${item.label} ${item.subtitle ?? ''} ${item.searchKeywords ?? ''}'
              .removeTashkil
              .toLowerCase();
      return hay.contains(trimmed);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final primary = context.themeColors.primary;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final onBg = context.themeColors.onBackground;
    final visibleItems = _filteredItems;

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        child: Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
                blurRadius: 24,
                spreadRadius: 1,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.menuTitle != null)
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 11, 14, 9),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: isDark ? 0.10 : 0.05),
                      border: Border(bottom: BorderSide(color: border)),
                    ),
                    child: Text(
                      widget.menuTitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                  ),
                if (widget.searchable)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _query = val),
                      style: const TextStyle(fontSize: 13.5),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: widget.searchHint,
                        prefixIcon: Icon(Icons.search_rounded, size: 18, color: primary),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 16),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: border),
                        ),
                      ),
                    ),
                  ),
                Flexible(
                  child: visibleItems.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            AppStrings.of(context).quranNoMatchingResults,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: onBg.withValues(alpha: 0.6),
                            ),
                          ),
                        )
                      : ListView.separated(
                          controller: _scrollController,
                          shrinkWrap: true,
                          padding: const EdgeInsets.all(8),
                          itemCount: visibleItems.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 3),
                          itemBuilder: (context, index) {
                            final item = visibleItems[index];
                            final isSelected = item.value == widget.selectedValue;
                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => Navigator.of(context).pop(item.value),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? primary.withValues(alpha: isDark ? 0.22 : 0.11)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      if (item.leading != null) ...[
                                        item.leading!,
                                        const SizedBox(width: 8),
                                      ],
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              item.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: isSelected
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: isSelected ? primary : onBg,
                                              ),
                                            ),
                                            if (item.subtitle != null) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                item.subtitle!,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: onBg.withValues(alpha: 0.58),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      if (item.trailingAction != null) ...[
                                        const SizedBox(width: 4),
                                        item.trailingAction!,
                                      ],
                                      if (isSelected) ...[
                                        const SizedBox(width: 6),
                                        Icon(
                                          Icons.check_circle_rounded,
                                          size: 18,
                                          color: primary,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
