import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';

class ResponsivePageBody extends StatelessWidget {
  final double maxWidth;
  final AlignmentGeometry alignment;
  final Widget? child;
  final Widget Function(
    BuildContext context,
    BoxConstraints constraints,
    double hPad,
  )? builder;
  final bool compactMidPadding;

  const ResponsivePageBody({
    super.key,
    this.maxWidth = 640,
    this.alignment = Alignment.topCenter,
    this.child,
    this.builder,
    this.compactMidPadding = true,
  }) : assert(child != null || builder != null);

  static double horizontalPadding(double maxWidth, {bool compactMid = true}) {
    if (maxWidth < 310) return 12.0;
    if (compactMid && maxWidth < 470) return AppDimensions.space16;
    return 20.0;
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: builder != null
            ? LayoutBuilder(
                builder: (context, constraints) => builder!(
                  context,
                  constraints,
                  horizontalPadding(
                    constraints.maxWidth,
                    compactMid: compactMidPadding,
                  ),
                ),
              )
            : child,
      ),
    );
  }
}
