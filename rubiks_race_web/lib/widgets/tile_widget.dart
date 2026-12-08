//===lib/widgets/tile_widget.dart

import 'package:flutter/material.dart';

class TileWidget extends StatelessWidget {
  final Color? color;
  final bool isEmpty;
  final bool isSmall;
  final VoidCallback? onTap;

  const TileWidget({
    super.key,
    this.color,
    this.isEmpty = false,
    this.isSmall = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isEmpty) {
      return Container(); // 빈 타일
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color ?? Colors.grey,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(
            color: Colors.white,
            width: isSmall ? 0.5 : 1,
          ),
        ),
        child: isSmall ? null : Center(
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha:0.3),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
  }
}