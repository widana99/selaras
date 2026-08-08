import 'package:flutter/material.dart';
import '../../core/theme/app_spacing.dart';

/// Screen size breakpoints
class ResponsiveBreakpoints {
  static const double mobileMax = 600;
  static const double tabletMax = 1024;
}

/// Extension on BuildContext for quick responsive checks
extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.of(this).size.width;
  double get screenHeight => MediaQuery.of(this).size.height;
  bool get isMobile => screenWidth < ResponsiveBreakpoints.mobileMax;
  bool get isTablet =>
      screenWidth >= ResponsiveBreakpoints.mobileMax &&
      screenWidth < ResponsiveBreakpoints.tabletMax;
  bool get isDesktop => screenWidth >= ResponsiveBreakpoints.tabletMax;
}

/// Container that constrains width and centers content on wide screens (Tablet/Desktop)
class ResponsiveContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = 840,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final defaultPadding = EdgeInsets.symmetric(
      horizontal: context.isMobile ? AppSpacing.screenPadding : 24,
      vertical: AppSpacing.screenPadding,
    );

    return Center(
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        padding: padding ?? defaultPadding,
        child: child,
      ),
    );
  }
}

/// Responsive Grid layout helper that adapts crossAxisCount dynamically
class ResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final double crossAxisSpacing;
  final double mainAxisSpacing;
  final double itemMinWidth;
  final double childAspectRatio;

  const ResponsiveGrid({
    super.key,
    required this.children,
    this.crossAxisSpacing = 12,
    this.mainAxisSpacing = 12,
    this.itemMinWidth = 260,
    this.childAspectRatio = 1.4,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / itemMinWidth).floor().clamp(1, 4);

        if (count == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(height: mainAxisSpacing),
                children[i],
              ],
            ],
          );
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: count,
            crossAxisSpacing: crossAxisSpacing,
            mainAxisSpacing: mainAxisSpacing,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: children.length,
          itemBuilder: (context, index) => children[index],
        );
      },
    );
  }
}
