// === lib/models/puzzle_state.dart

import 'package:flutter/material.dart';
// dart:math 패키지 import 제거 (사용하지 않음)

class PuzzleState {
  final List<List<Color?>> board;
  final List<int> empty;
  final List<String> moves; // e.g., ['up', 'left']

  PuzzleState({
    required this.board,
    required this.empty,
    this.moves = const [],
  });

  PuzzleState copyWithMove(int newRow, int newCol) {
    final newBoard = board.map((row) => [...row]).toList();
    final newEmpty = [newRow, newCol];
    final Color? movedColor = newBoard[newRow][newCol];
    newBoard[empty[0]][empty[1]] = movedColor;
    newBoard[newRow][newCol] = null;
    final newMoves = [...moves, '${newRow - empty[0]},${newCol - empty[1]}'];
    return PuzzleState(board: newBoard, empty: newEmpty, moves: newMoves);
  }

  int getHeuristic(List<List<Color?>> targetPattern) {
    int score = 0;
    const centerStart = 1;

    // 전략 기반 가중치 정의
    final tileWeight = [
      [2, 10, 2],
      [10, 52, 10],
      [2, 10, 2],
    ];

    for (int i = 0; i < 3; i++) {
      for (int j = 0; j < 3; j++) {
        final targetColor = targetPattern[i][j];
        final currentColor = board[i + centerStart][j + centerStart];
        if (currentColor != targetColor) {
          score += tileWeight[i][j];
        }
      }
    }

   // 맨해튼 거리 계산 추가
    for (int i = 0; i < 5; i++) {
      for (int j = 0; j < 5; j++) {
        if (board[i][j] != null) {
          // 목표 패턴에서 해당 색상의 위치 찾기
          for (int ti = 0; ti < 3; ti++) {
            for (int tj = 0; tj < 3; tj++) {
              if (board[i][j] == targetPattern[ti][tj]) {
                // 맨해튼 거리 계산 - abs() 대신 삼항 연산자 사용
                int rowDiff = i - (ti + centerStart);
                int colDiff = j - (tj + centerStart);
                
                // 절대값 계산을 위한 삼항 연산자
                rowDiff = rowDiff < 0 ? -rowDiff : rowDiff;
                colDiff = colDiff < 0 ? -colDiff : colDiff;
                
                int distance = rowDiff + colDiff;
                score += distance * 2;
                break;
             }
            }
          }
        }
      }
    }    

    return score;
  }

  String get key {
  // 현재 구현은 Color.value를 16진수로 변환하는데, 
  // 고유 식별자를 더 간단하게 만들 수 있습니다
    return '${board.map((row) => 
      row.map((c) => c?.toARGB32().toRadixString(16) ?? 'X').join('')
    ).join('')}|${empty[0]}${empty[1]}';
  }

}