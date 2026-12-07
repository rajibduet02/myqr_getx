import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_styles.dart';
import '../../core/theme/glass_theme.dart';
import '../utils/search_query.dart';
import 'app_search_field.dart';

/// Dropdown with an opaque menu so open items stay readable over glass forms.
///
/// Passing [searchText] enables a search field at the top of the opened menu.
/// The closed field is rendered exactly as without search.
class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.items,
    required this.onChanged,
    this.value,
    this.icon,
    this.isExpanded = true,
    this.hint,
    this.menuMaxHeight = 320,
    this.searchText,
    this.searchHint = 'Search...',
  });

  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final Widget? icon;
  final bool isExpanded;
  final Widget? hint;
  final double menuMaxHeight;

  /// Text matched against the search query for each item value.
  final String Function(T value)? searchText;
  final String searchHint;

  bool get _isSearchable => searchText != null && onChanged != null;

  @override
  Widget build(BuildContext context) {
    final field = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(GlassTheme.borderRadiusSmall),
        border: Border.all(color: GlassTheme.borderColorSubtle, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.07),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: isExpanded,
          value: value,
          hint: hint,
          items: items,
          onChanged: onChanged,
          icon:
              icon ??
              const Icon(
                Icons.arrow_drop_down_rounded,
                color: AppColors.primary,
              ),
          dropdownColor: AppColors.white,
          borderRadius: BorderRadius.circular(GlassTheme.borderRadiusSmall),
          elevation: 16,
          menuMaxHeight: menuMaxHeight,
          style: AppStyles.normalText,
          iconSize: 28,
        ),
      ),
    );

    if (!_isSearchable) {
      return field;
    }
    return _SearchableDropdownTrigger<T>(dropdown: this, child: field);
  }
}

class _SearchableDropdownTrigger<T> extends StatelessWidget {
  const _SearchableDropdownTrigger({
    required this.dropdown,
    required this.child,
  });

  final AppDropdown<T> dropdown;
  final Widget child;

  Future<void> _open(BuildContext context) async {
    final navigator = Navigator.of(context);
    final fieldBox = context.findRenderObject()! as RenderBox;
    final overlayBox =
        navigator.overlay!.context.findRenderObject()! as RenderBox;
    final anchor =
        fieldBox.localToGlobal(Offset.zero, ancestor: overlayBox) &
        fieldBox.size;

    FocusManager.instance.primaryFocus?.unfocus();

    final selection = await navigator.push(
      _SearchableDropdownRoute<T>(
        anchor: anchor,
        items: dropdown.items,
        selectedValue: dropdown.value,
        searchText: dropdown.searchText!,
        searchHint: dropdown.searchHint,
        menuMaxHeight: dropdown.menuMaxHeight,
        barrierLabel: MaterialLocalizations.of(
          context,
        ).modalBarrierDismissLabel,
        themes: InheritedTheme.capture(from: context, to: navigator.context),
      ),
    );
    if (selection != null) {
      dropdown.onChanged?.call(selection.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      onTap: () => _open(context),
      child: FocusableActionDetector(
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => _open(context),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _open(context),
          child: ExcludeSemantics(
            child: ExcludeFocus(child: IgnorePointer(child: child)),
          ),
        ),
      ),
    );
  }
}

class _DropdownSelection<T> {
  const _DropdownSelection(this.value);

  final T value;
}

class _SearchableDropdownRoute<T> extends PopupRoute<_DropdownSelection<T>> {
  _SearchableDropdownRoute({
    required this.anchor,
    required this.items,
    required this.selectedValue,
    required this.searchText,
    required this.searchHint,
    required this.menuMaxHeight,
    required this.barrierLabel,
    required this.themes,
  });

  final Rect anchor;
  final List<DropdownMenuItem<T>> items;
  final T? selectedValue;
  final String Function(T value) searchText;
  final String searchHint;
  final double menuMaxHeight;
  final CapturedThemes themes;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 200);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return themes.wrap(_SearchableDropdownMenu<T>(route: this));
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: child,
    );
  }
}

class _SearchableDropdownMenu<T> extends StatefulWidget {
  const _SearchableDropdownMenu({required this.route});

  final _SearchableDropdownRoute<T> route;

  @override
  State<_SearchableDropdownMenu<T>> createState() =>
      _SearchableDropdownMenuState<T>();
}

class _SearchableDropdownMenuState<T>
    extends State<_SearchableDropdownMenu<T>> {
  static const _itemExtent = kMinInteractiveDimension;
  static const _listPadding = 8.0;
  static const _anchorGap = 4.0;
  static const _screenMargin = 8.0;

  final _searchController = TextEditingController();
  ScrollController? _scrollController;

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController?.dispose();
    super.dispose();
  }

  List<DropdownMenuItem<T>> get _filteredItems {
    final query = _searchController.text;
    final route = widget.route;
    return route.items.where((item) {
      final value = item.value;
      if (value == null) return query.trim().isEmpty;
      return matchesSearchQuery(query, [route.searchText(value)]);
    }).toList();
  }

  void _onQueryChanged(String _) {
    setState(() {});
    final controller = _scrollController;
    if (controller != null && controller.hasClients) {
      controller.jumpTo(0);
    }
  }

  ScrollController _scrollControllerFor(double maxListHeight) {
    return _scrollController ??= ScrollController(
      initialScrollOffset: _initialScrollOffset(maxListHeight),
    );
  }

  double _initialScrollOffset(double maxListHeight) {
    final route = widget.route;
    final index = route.items.indexWhere(
      (item) => item.value == route.selectedValue,
    );
    if (route.selectedValue == null || index < 0) return 0;
    final contentHeight = route.items.length * _itemExtent + _listPadding * 2;
    final viewport = math.min(maxListHeight, contentHeight);
    final centered =
        _listPadding + index * _itemExtent - (viewport - _itemExtent) / 2;
    return centered.clamp(0.0, math.max(0.0, contentHeight - viewport));
  }

  void _select(DropdownMenuItem<T> item) {
    item.onTap?.call();
    Navigator.of(context).pop(_DropdownSelection<T>(item.value as T));
  }

  @override
  Widget build(BuildContext context) {
    final route = widget.route;
    final media = MediaQuery.of(context);
    final screenHeight = media.size.height;
    final anchor = route.anchor;

    final topLimit = media.padding.top + _screenMargin;
    final bottomLimit =
        screenHeight -
        math.max(media.padding.bottom, media.viewInsets.bottom) -
        _screenMargin;
    final spaceBelow = bottomLimit - anchor.bottom - _anchorGap;
    final spaceAbove = anchor.top - _anchorGap - topLimit;
    final openBelow =
        spaceBelow >= math.min(route.menuMaxHeight, 220) ||
        spaceBelow >= spaceAbove;
    final maxHeight = math.max(
      0.0,
      math.min(route.menuMaxHeight, openBelow ? spaceBelow : spaceAbove),
    );

    final filteredItems = _filteredItems;

    return Stack(
      children: [
        Positioned(
          left: anchor.left,
          width: anchor.width,
          top: openBelow ? anchor.bottom + _anchorGap : null,
          bottom: openBelow ? null : screenHeight - anchor.top + _anchorGap,
          child: Material(
            color: AppColors.white,
            elevation: 16,
            borderRadius: BorderRadius.circular(GlassTheme.borderRadiusSmall),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: AppSearchField(
                      controller: _searchController,
                      hintText: route.searchHint,
                      onChanged: _onQueryChanged,
                    ),
                  ),
                  const Divider(height: 1, color: Color(0xFFEEF0F3)),
                  Flexible(
                    child: filteredItems.isEmpty
                        ? const SingleChildScrollView(
                            child: AppSearchNoResults(),
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) => ListView.builder(
                              controller: _scrollControllerFor(
                                constraints.maxHeight,
                              ),
                              shrinkWrap: true,
                              padding: const EdgeInsets.symmetric(
                                vertical: _listPadding,
                              ),
                              itemExtent: _itemExtent,
                              itemCount: filteredItems.length,
                              itemBuilder: (context, index) {
                                final item = filteredItems[index];
                                final canSelect =
                                    item.enabled && item.value != null;
                                return InkWell(
                                  onTap: canSelect ? () => _select(item) : null,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    child: DefaultTextStyle(
                                      style: AppStyles.normalText,
                                      child: item,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
