import 'package:flutter/material.dart';

import '../theme.dart';

/// ШУТИС-ийн лого цагаан дугуй булантай дэвсгэр дээр.
/// Зураг олдохгүй бол улбар шар icon харуулна.
class ShutisLogo extends StatelessWidget {
  const ShutisLogo({super.key, this.height = 96, this.shadow = true});

  /// Логоны зургийн өндөр
  final double height;

  /// Улбар шар зөөлөн сүүдэр
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final pad = height * 0.12;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: pad * 1.4, vertical: pad),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(height * 0.22),
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: AppTheme.orange.withValues(alpha: 0.25),
                  blurRadius: height * 0.2,
                  offset: Offset(0, height * 0.06),
                ),
              ]
            : null,
      ),
      child: Image.asset(
        'assets/images/shutis_logo.png',
        height: height,
        filterQuality: FilterQuality.medium,
        semanticLabel: 'ШУТИС-ийн лого',
        errorBuilder: (_, __, ___) => SizedBox(
          width: height * 0.8,
          height: height,
          child: Icon(Icons.travel_explore_rounded,
              color: AppTheme.orangeDark, size: height * 0.6),
        ),
      ),
    );
  }
}
