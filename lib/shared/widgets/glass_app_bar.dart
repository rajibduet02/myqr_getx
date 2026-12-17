import 'package:flutter/material.dart';

import 'app_top_bar.dart';

class GlassAppBar {
  GlassAppBar._();

  static PreferredSizeWidget build({
    required Widget title,
    PreferredSizeWidget? bottom,
    List<Widget>? actions,
    Widget? leading,
    bool automaticallyImplyLeading = true,
    bool showBackLabel = false,
    bool centerTitle = false,
  }) {
    return AppTopBar(
      title: title,
      bottom: bottom,
      actions: actions,
      leading: leading,
      automaticallyImplyLeading: automaticallyImplyLeading,
      showBackLabel: showBackLabel,
      centerTitle: centerTitle,
    );
  }
}
