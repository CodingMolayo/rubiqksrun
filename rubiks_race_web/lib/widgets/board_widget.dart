// ==== lib/widgets/board_widget.dart
import 'package:flutter/material.dart';
import 'tile_widget.dart';

class BoardWidget extends StatelessWidget {
  final List<List<Color?>> boardData;
  final int boardSize;
  final Function(int row, int col)? onTileTap;
  final List<int> emptyPosition;
  final bool isAI; // AI 보드인지 구분
  //final bool isPlayerBoard; // ✅ '내 보드'인지 구분하는 속성 추가

  const BoardWidget({
    super.key,
    required this.boardData,
    required this.emptyPosition,
    this.boardSize = 5,
    this.onTileTap,
    this.isAI = false, // 기본값은 플레이어 보드
    //this.isPlayerBoard = false, // ✅ 기본값은 false

  });

  // 가운데 3x3 영역인지 확인하는 메서드
  bool _isInCenterRegion(int row, int col) {
    return row >= 1 && row <= 3 && col >= 1 && col <= 3;
  }

  @override
  Widget build(BuildContext context) {
    // AI 보드는 크기가 작으므로 조건부 크기 설정
    double containerSize = isAI ? 100 : 300;
    
    return Container(
      width: containerSize,
      height: containerSize,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(6),
      ),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: boardSize,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2,
        ),
        itemCount: boardSize * boardSize,
        itemBuilder: (context, index) {
          int row = index ~/ boardSize;
          int col = index % boardSize;
          bool isEmpty = emptyPosition[0] == row && emptyPosition[1] == col;
          Color? tileColor = boardData[row][col];

          return TileWidget(
            color: tileColor,
            isEmpty: isEmpty,
            isSmall: isAI, // AI 보드는 작은 타일 사용
            onTap: () {
              if (onTileTap != null && !isAI) { // AI 보드는 클릭 불가
                onTileTap!(row, col);
              }
            },
          );
        },
      ),
    );
  }
}