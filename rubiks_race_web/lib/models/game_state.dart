// === lib/models/game_state.dart ===
//오프라인 플레이 관리

import 'package:flutter/material.dart';
import 'board_model.dart';

class GameState extends ChangeNotifier {
  final String difficulty;
  late BoardModel playerBoard;
  late List<BoardModel> aiBoards; // 4개의 AI 보드
  late List<List<Color?>> targetPattern;

  bool gameOver = false;
  String winner = '';
  int winnerIndex = -1; // 어떤 AI가 이겼는지 (-1: 플레이어, 0-3: AI 인덱스)

  GameState(this.difficulty) {
    _initGame();
  }

  void _initGame() {
    playerBoard = BoardModel();
    
    // 4개의 AI 보드 초기화
    aiBoards = List.generate(4, (index) => BoardModel());
    
    BoardModel patternSource = BoardModel();
    targetPattern = patternSource.getCenterPattern();
  }

  void movePlayerTile(int row, int col) {
    if (gameOver) return;
    
    playerBoard.moveTile(row, col);
    if (_checkVictory(playerBoard)) {
      gameOver = true;
      winner = 'player';
      winnerIndex = -1;
    }
    notifyListeners();
  }

  // AI 보드들을 자동으로 움직이는 메서드
  void moveAllAITiles() {
    if (gameOver) return;

    for (int i = 0; i < aiBoards.length; i++) {
      _moveAITile(i);
      if (gameOver) break; // 게임이 끝났으면 중단
    }
  }

  void _moveAITile(int aiIndex) {
    if (gameOver || aiIndex >= aiBoards.length) return;

    final aiBoard = aiBoards[aiIndex];
    final empty = aiBoard.empty;
    
    // 난이도에 따른 AI 속도 조절
    final moveChance = _getAIMoveChance();
    if (DateTime.now().millisecondsSinceEpoch % 100 > moveChance) {
      return; // 이번 턴은 스킵
    }

    final moves = [
      [empty[0] - 1, empty[1]],
      [empty[0] + 1, empty[1]],
      [empty[0], empty[1] - 1],
      [empty[0], empty[1] + 1],
    ]..shuffle();

    for (final move in moves) {
      final r = move[0];
      final c = move[1];
      if (r >= 0 && r < 5 && c >= 0 && c < 5) {
        aiBoard.moveTile(r, c);
        break;
      }
    }

    if (_checkVictory(aiBoard)) {
      gameOver = true;
      winner = 'computer';
      winnerIndex = aiIndex;
      notifyListeners();
    }
  }

  int _getAIMoveChance() {
    // 난이도별 AI 속도 (낮을수록 빠름)
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return 80;
      case 'medium':
        return 60;
      case 'hard':
        return 40;
      default:
        return 60;
    }
  }

  bool _checkVictory(BoardModel board) {
    final pattern = board.getCenterPattern();
    for (int i = 0; i < 3; i++) {
      for (int j = 0; j < 3; j++) {
        if (pattern[i][j] != targetPattern[i][j]) return false;
      }
    }
    return true;
  }

  bool checkAIVictory(int aiIndex) {
  if (gameOver || aiIndex >= aiBoards.length) return false;
  
  final aiBoard = aiBoards[aiIndex];
  if (_checkVictory(aiBoard)) {
    gameOver = true;
    winner = 'computer';
    winnerIndex = aiIndex;
    notifyListeners();
    return true;
  }
  return false;
}


  // 게임 진행률 계산 (옵션)
  double getPlayerProgress() {
    return _calculateProgress(playerBoard);
  }

  List<double> getAIProgresses() {
    return aiBoards.map((board) => _calculateProgress(board)).toList();
  }

  double _calculateProgress(BoardModel board) {
    final pattern = board.getCenterPattern();
    int correct = 0;
    for (int i = 0; i < 3; i++) {
      for (int j = 0; j < 3; j++) {
        if (pattern[i][j] == targetPattern[i][j]) correct++;
      }
    }
    return correct / 9.0;
  }
}