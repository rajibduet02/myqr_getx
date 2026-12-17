import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/constants/attoqr_assets.dart';
import '../../core/theme/app_spacing.dart';

enum AttoQrIconTone { orange, navy, white }

class AttoQrIcon extends StatelessWidget {
  const AttoQrIcon(
    this.name, {
    super.key,
    this.tone = AttoQrIconTone.orange,
    this.size = AppSpacing.iconSize,
    this.color,
    this.semanticLabel,
  });

  final String name;
  final AttoQrIconTone tone;
  final double size;
  final Color? color;
  final String? semanticLabel;

  String get _asset {
    switch (tone) {
      case AttoQrIconTone.orange:
        return AttoQrAssets.orange(name);
      case AttoQrIconTone.navy:
        return AttoQrAssets.navy(name);
      case AttoQrIconTone.white:
        return AttoQrAssets.white(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final picture = SvgPicture.asset(
      _asset,
      width: size,
      height: size,
      semanticsLabel: semanticLabel ?? name,
      colorFilter: color == null
          ? null
          : ColorFilter.mode(color!, BlendMode.srcIn),
    );

    return SizedBox(
      width: size,
      height: size,
      child: picture,
    );
  }
}
