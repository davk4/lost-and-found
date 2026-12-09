import 'package:flutter/widgets.dart';

/// Дэлгэцийн хэмжээний ангилал (Material 3 window size classes)
enum ScreenSize { compact, medium, expanded }

class Breakpoints {
  static const double medium = 600;
  static const double expanded = 1024;

  /// Агуулгын хамгийн их өргөн (том дэлгэц дээр голлуулна)
  static const double maxContent = 1280;

  static ScreenSize of(BuildContext context) =>
      fromWidth(MediaQuery.sizeOf(context).width);

  static ScreenSize fromWidth(double w) => w >= expanded
      ? ScreenSize.expanded
      : w >= medium
          ? ScreenSize.medium
          : ScreenSize.compact;
}

extension ScreenSizeX on ScreenSize {
  bool get isCompact => this == ScreenSize.compact;
  bool get isMedium => this == ScreenSize.medium;
  bool get isExpanded => this == ScreenSize.expanded;

  /// Хажуугийн зай
  double get gutter => switch (this) {
        ScreenSize.compact => 16,
        ScreenSize.medium => 24,
        ScreenSize.expanded => 32,
      };
}

/// Хүүхдийг [maxWidth]-ээр хязгаарлаж голлуулна
class MaxWidth extends StatelessWidget {
  const MaxWidth(
      {super.key, required this.child, this.maxWidth = Breakpoints.maxContent});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}
