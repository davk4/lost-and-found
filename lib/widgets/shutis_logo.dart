import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme.dart';

/// ШУТИС-ийн лого (тунгалаг дэвсгэртэй, цагаан хайрцаггүй).
/// Зураг олдохгүй бол улбар шар icon харуулна.
class ShutisLogo extends StatelessWidget {
  const ShutisLogo({super.key, this.height = 96, this.shadow = true});

  /// Логоны зургийн өндөр
  final double height;

  /// Логоны хэлбэрийг дагасан зөөлөн сүүдэр
  final bool shadow;

  static const _path = 'assets/images/shutis_logo.png';

  Widget _fallback() => SizedBox(
        width: height * 0.8,
        height: height,
        child: Icon(Icons.travel_explore_rounded,
            color: AppTheme.orangeDark, size: height * 0.6),
      );

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      _path,
      height: height,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'ШУТИС-ийн лого',
      errorBuilder: (_, __, ___) => _fallback(),
    );
    if (!shadow) return image;
    final blur = height * 0.05;
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Transform.translate(
          offset: Offset(0, height * 0.04),
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: Image.asset(
              _path,
              height: height,
              color: Colors.black.withValues(alpha: 0.35),
              colorBlendMode: BlendMode.srcIn,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
        image,
      ],
    );
  }
}
