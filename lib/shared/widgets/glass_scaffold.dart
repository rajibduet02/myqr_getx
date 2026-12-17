import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'glass_background.dart';

class GlassScaffold extends StatelessWidget {
  const GlassScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.floatingActionButton,
    this.primary = true,
    this.extendBodyBehindAppBar = false,
    this.bottomNavigationBar,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;
  final bool primary;
  final bool extendBodyBehindAppBar;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const GlassBackground(),
        Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: extendBodyBehindAppBar && appBar != null,
          appBar: appBar,
          primary: primary,
          body: body,
          floatingActionButton: floatingActionButton,
          bottomNavigationBar: bottomNavigationBar,
          resizeToAvoidBottomInset: true,
        ),
      ],
    );
  }
}

/// Alias for the redesigned scaffold API.
typedef AppScaffold = GlassScaffold;

class AppScreenPadding extends StatelessWidget {
  const AppScreenPadding({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(padding: padding, child: child);
  }
}

Color get appScaffoldFallback => AppColors.background;
