import 'package:flutter/material.dart';
import 'package:school_system/config/theme.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerLoader extends StatelessWidget {
  final double width;
  final double height;
  final BorderRadius borderRadius;

  const ShimmerLoader({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
  });

  @override
  Widget build(BuildContext context) {
    final shimmerColors = Theme.of(context).extension<ShimmerColors>()!;

    return Shimmer.fromColors(
      baseColor: shimmerColors.baseColor,
      highlightColor: shimmerColors.highlightColor,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: shimmerColors.baseColor,
          borderRadius: borderRadius,
        ),
      ),
    );
  }
}
