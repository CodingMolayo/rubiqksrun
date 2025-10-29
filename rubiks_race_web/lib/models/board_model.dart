// === lib/models/board_model.dart ===

import 'package:flutter/material.dart';
import 'dart:math';

class BoardModel {
  final int size;
  late List<List<Color?>> _board;
  late List<int> _empty; // [row, col]

  // ✅ 게임에서 사용할 6가지 색상 정의 (static const로 추가)
  static const List<Color> _gameColors = [
    Colors.red,
    Colors.green,
    Colors.blue,
    Colors.yellow,
    Colors.orange,
    Colors.white,
  ];

  List<List<Color?>> get board => _board;
  List<int> get empty => _empty;

  BoardModel({this.size = 5}) {
    _initBoard();
  }

  void _initBoard() {
    // ✅ _gameColors 사용하도록 수정
    List<Color?> tiles = [];
    for (int i = 0; i < size * size - 1; i++) {
      tiles.add(_gameColors[i % _gameColors.length]);
    }
    tiles.shuffle(Random());
    tiles.add(null); // 마지막 빈칸

    _board = List.generate(size, (i) {
      return List.generate(size, (j) {
        int index = i * size + j;
        return tiles[index];
      });
    });

    _empty = [size - 1, size - 1];
  }

  bool canMove(int row, int col) {
    final dr = (row - _empty[0]).abs();
    final dc = (col - _empty[1]).abs();
    return (dr == 1 && dc == 0) || (dr == 0 && dc == 1);
  }

  void moveTile(int row, int col) {
    if (canMove(row, col)) {
      _board[_empty[0]][_empty[1]] = _board[row][col];
      _board[row][col] = null;
      _empty = [row, col];
    }
  }

  // 보드의 중심 3x3 패턴을 반환하는 메서드
  List<List<Color?>> getCenterPattern() {
    return getCenterPatternFromSpecificBoard(_board);
  }

  // ✅ 누락된 generateTargetPattern 정적 메서드 추가 (static const _gameColors 사용)
  // ✅ 수정된 generateTargetPattern 정적 메서드
  static List<List<Color?>> generateTargetPattern() {
    final random = Random();

    // 1. 실제 보드와 동일한 타일 주머니를 만듭니다. (6색 * 4개 = 24개 타일)
    List<Color> tileBag = [];
    for (final color in _gameColors) {
      for (int i = 0; i < 4; i++) {
        tileBag.add(color);
      }
    }

    // 2. 타일 주머니를 무작위로 섞습니다.
    tileBag.shuffle(random);

    // 3. 섞인 주머니에서 9개의 타일을 순서대로 꺼내 3x3 패턴을 만듭니다.
    List<List<Color?>> pattern = List.generate(3, (_) => List.generate(3, (_) => null));
    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        pattern[r][c] = tileBag[r * 3 + c];
      }
    }
    return pattern;
  }

    // 보드의 현재 상태를 받아 BoardModel을 초기화하는 메서드 (OnlineGameState에서 사용)
  void setBoard(List<List<Color?>> newBoard) {
    if (newBoard.length != size || newBoard[0].length != size) {
      throw ArgumentError("New board dimensions do not match current board size.");
    }
    _board = newBoard;
    // 새로운 빈칸 위치 찾기
    for (int r = 0; r < size; r++) {
      for (int c = 0; c < size; c++) {
        if (_board[r][c] == null) {
          _empty = [r, c];
          return;
        }
      }
    }
    debugPrint('Warning: Board set without an empty tile.');
  }

  // Firestore 저장을 위한 Color -> int 변환
  static List<int?> flattenBoardColors(List<List<Color?>> board) {
    final List<int?> flattened = [];
    for (final row in board) {
      for (final color in row) {
        flattened.add(color?.toARGB32()); // ✅ color?.toARGB32() -> color?.value로 수정 
      }
    }
    return flattened;
  }

  // static 메서드 추가: Firestore에서 읽어온 List<int?>를 List<List<Color?>>로 복원
  static List<List<Color?>> expandFlattenedColors(List<dynamic>? flattened, int size) {
    if (flattened == null) {
      return List.generate(size, (_) => List.generate(size, (_) => null));
    }
    final List<List<Color?>> expanded = List.generate(size, (_) => List.filled(size, null));
    int index = 0;
    for (int r = 0; r < size; r++) {
      for (int c = 0; c < size; c++) {
        if (index < flattened.length) {
          expanded[r][c] = flattened[index] != null ? Color(flattened[index] as int) : null;
          index++;
        }
      }
    }
    return expanded;
  }

  /// ✅ 추가된 메서드: 현재 보드의 빈칸을 기준으로 이동 가능한 위치를 반환합니다.
  List<List<int>> getValidMoves() {
    final moves = <List<int>>[];
    final emptyRow = _empty[0];
    final emptyCol = _empty[1];
    if (emptyRow > 0) moves.add([emptyRow - 1, emptyCol]); // 위
    if (emptyRow < size - 1) moves.add([emptyRow + 1, emptyCol]); // 아래
    if (emptyCol > 0) moves.add([emptyRow, emptyCol - 1]); // 왼쪽
    if (emptyCol < size - 1) moves.add([emptyRow, emptyCol + 1]); // 오른쪽
    return moves;
  }

  /// ✅ 추가된 메서드: 특정 보드에서 중심 3x3 패턴을 추출하여 반환합니다.
  List<List<Color?>> getCenterPatternFromSpecificBoard(List<List<Color?>> boardToAnalyze) {
    final int centerRow = boardToAnalyze.length ~/ 2;
    final int centerCol = boardToAnalyze[0].length ~/ 2;
    
    final List<List<Color?>> pattern = [];
    for (int r = -1; r <= 1; r++) {
      final List<Color?> row = [];
      for (int c = -1; c <= 1; c++) {
        row.add(boardToAnalyze[centerRow + r][centerCol + c]);
      }
      pattern.add(row);
    }
    return pattern;
  }

  
  List<List<int>> getValidMovesFrom(List<int> emptyPos) {
    final r = emptyPos[0]; final c = emptyPos[1];
    final directions = [[r - 1, c],[r + 1, c],[r, c - 1],[r, c + 1]];
    return directions.where((pos) => pos[0] >= 0 && pos[0] < size && pos[1] >= 0 && pos[1] < size).toList();
  }

  // BoardModel은 이 앱에서 ChangeNotifier로 작동하지 않으므로 setState는 더미로 남겨둡니다.
  void setState(VoidCallback fn) {
    fn();
  }
}