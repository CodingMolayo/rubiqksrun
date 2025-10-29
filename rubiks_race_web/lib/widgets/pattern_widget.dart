//===lib/widgets/pattern_widget.dart

import 'package:flutter/material.dart';

class PatternWidget extends StatelessWidget {
  final List<List<Color?>> pattern;
  final double size; // 크기 조절 파라미터 추가

  const PatternWidget({
    super.key,
    this.pattern = const [
      [Colors.red, Colors.green, Colors.blue],
      [Colors.yellow, Colors.white, Colors.orange],
      [Colors.blue, Colors.red, Colors.green],
    ],
    this.size = 180, // 기본 크기
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.028), // 크기에 비례한 패딩
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(6),
      ),
      child: GridView.count(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final row in pattern)
            for (final color in row)
              Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                ),
              )
        ],
      ),
    );
  }
}