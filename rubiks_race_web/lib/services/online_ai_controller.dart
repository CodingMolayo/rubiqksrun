// === lib/services/online_ai_controller.dart ===
//A*를 추가하면 firestore database의 write가 너무 과도함. Hill climb만 사용하는걸로...

import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/online_game_state.dart';
import '../models/board_model.dart';
import '../models/matchmaking_service.dart';

// AI의 이동 전략 타입
enum MoveStrategy { 
  exploration,    // 초기 탐색
  hillClimbing,   // 언덕 오르기
  emergency       // 긴급 랜덤
}

/// 온라인 게임의 AI 플레이어 컨트롤러 (개선된 버전)
class OnlineAIController {
  final String roomId;
  final String aiPlayerId;
  final OnlineGameState _gameState;
  final String _hostId;

  Timer? _moveTimer;
  Timer? _initTimer; // 초기화 대기용 타이머
  final Random _random = Random();
  List<List<Color?>>? _targetPattern;

  // AI 전략 상태 관리
  int _moveCount = 0;
  int _stagnationCount = 0;
  int _lastScore = -1;
  MoveStrategy _currentStrategy = MoveStrategy.exploration;
  bool _isInitialized = false;

  // 설정값들
  static const int _explorationMoves = 8;
  static const int _stagnationThreshold = 12;
  static const int _emergencyThreshold = 20;
  static const int _maxInitWaitTime = 30; // 최대 30초 대기

  OnlineAIController({
    required this.roomId,
    required this.aiPlayerId,
    required OnlineGameState gameState,
    required MatchmakingService matchmakingService, // 사용하지 않지만 호환성을 위해 유지
    required String hostId,
  }) : _gameState = gameState,
       _hostId = hostId;

  // AI를 시작합니다.
  void start() {
    debugPrint('🤖 [OnlineAIController] AI $aiPlayerId 시작 요청됨.');
    _resetState();
    _startInitialization();
  }

  // 초기화 프로세스 시작
  void _startInitialization() {
    int waitCount = 0;
    
    _initTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      waitCount++;
      
      if (_checkInitializationComplete()) {
        debugPrint('✅ [OnlineAIController] AI $aiPlayerId 초기화 완료!');
        timer.cancel();
        _startMainLoop();
      } else if (waitCount >= _maxInitWaitTime * 2) { // 30초 * 2 (500ms 간격)
        debugPrint('⚠️ [OnlineAIController] AI $aiPlayerId 초기화 타임아웃. 강제 시작.');
        timer.cancel();
        _forceInitialization();
        _startMainLoop();
      } else {
        debugPrint('⏳ [OnlineAIController] AI $aiPlayerId 초기화 대기 중... ($waitCount/${_maxInitWaitTime * 2})');
      }
    });
  }

  // 초기화 완료 확인
  bool _checkInitializationComplete() {
    // 1. AI 보드가 존재하는지 확인
    final aiBoard = _gameState.opponentBoards[aiPlayerId];
    if (aiBoard == null) {
      debugPrint('❌ [Init Check] AI 보드 없음');
      return false;
    }

    // 2. 목표 패턴이 설정되었는지 확인
    if (_targetPattern == null) {
      debugPrint('❌ [Init Check] 목표 패턴 없음');
      return false;
    }

    // 3. 게임이 아직 진행 중인지 확인
    if (_gameState.gameOver) {
      debugPrint('❌ [Init Check] 게임이 이미 종료됨');
      return false;
    }

    debugPrint('✅ [Init Check] 모든 조건 충족');
    return true;
  }

  // 강제 초기화 (타임아웃 시)
  void _forceInitialization() {
    // AI 보드가 없으면 기본 보드로 초기화 시도
    if (_gameState.opponentBoards[aiPlayerId] == null) {
      debugPrint('🔧 [Force Init] AI 보드 강제 생성');
      final newBoard = BoardModel();
      _gameState.updateOpponentBoard(aiPlayerId, newBoard.board);
    }

    // 목표 패턴이 없으면 기본 패턴 생성
    if (_targetPattern == null) {
      debugPrint('🔧 [Force Init] 기본 목표 패턴 생성');
      _targetPattern = _generateDefaultPattern();
    }
  }

  // 기본 목표 패턴 생성
  List<List<Color?>> _generateDefaultPattern() {
    final colors = [Colors.red, Colors.blue, Colors.green, Colors.yellow, Colors.orange, Colors.purple];
    final pattern = <List<Color?>>[];
    
    for (int i = 0; i < 3; i++) {
      final row = <Color?>[];
      for (int j = 0; j < 3; j++) {
        row.add(colors[_random.nextInt(colors.length)]);
      }
      pattern.add(row);
    }
    return pattern;
  }

  // 메인 루프 시작
  void _startMainLoop() {
    _isInitialized = true;
    // 탐색간격 400ms
    _moveTimer = Timer.periodic(const Duration(milliseconds: 400), (timer) {
      if (_gameState.gameOver) {
        debugPrint('🏁 [OnlineAIController] 게임 종료로 AI $aiPlayerId 정지');
        stop();
        return;
      }
      _makeMove();
    });
    debugPrint('🚀 [OnlineAIController] AI $aiPlayerId 메인 루프 시작!');
  }

  // AI를 중지합니다.
  void stop() {
    _initTimer?.cancel();
    _initTimer = null;
    _moveTimer?.cancel();
    _moveTimer = null;
    _isInitialized = false;
    debugPrint('🚫 [OnlineAIController] AI $aiPlayerId 중지됨.');
  }

  // AI가 목표 패턴을 알 수 있도록 설정
  void setTargetPattern(List<List<Color?>> newTargetPattern) {
    _targetPattern = newTargetPattern;
    debugPrint('🎯 [OnlineAIController] AI $aiPlayerId 목표 패턴 업데이트됨.');
  }

  // 상태 초기화
  void _resetState() {
    _moveCount = 0;
    _stagnationCount = 0;
    _lastScore = -1;
    _currentStrategy = MoveStrategy.exploration;
    _isInitialized = false;
  }

  // AI가 움직임을 만듭니다. (개선된 로직)
  void _makeMove() async {
    if (!_isInitialized) {
      debugPrint('⚠️ [OnlineAIController] AI $aiPlayerId 아직 초기화되지 않음');
      return;
    }

    // AI 보드 가져오기
    BoardModel? aiBoard = _gameState.opponentBoards[aiPlayerId];
    if (aiBoard == null) {
      debugPrint('❌ [OnlineAIController] AI $aiPlayerId의 보드를 찾을 수 없습니다.');
      return;
    }

    if (_targetPattern == null) {
      debugPrint('❌ [OnlineAIController] AI $aiPlayerId의 목표 패턴이 없습니다.');
      return;
    }

    // 승리 조건 체크
    if (_checkWinCondition(aiBoard)) {
      return;
    }

    // 현재 점수 계산 및 전략 업데이트
    final currentScore = _calculateHeuristic(aiBoard);
    _updateStrategy(currentScore);

    // 전략별 이동 실행
    bool moveExecuted = false;
    
    switch (_currentStrategy) {
      case MoveStrategy.exploration:
        moveExecuted = await _executeExploration(aiBoard);
        break;
      case MoveStrategy.hillClimbing:
        moveExecuted = await _executeHillClimbing(aiBoard);
        break;
      case MoveStrategy.emergency:
        moveExecuted = await _executeEmergencyMove(aiBoard);
        break;
    }

    if (!moveExecuted) {
      await _executeEmergencyMove(aiBoard);
    }

    // 상태 업데이트
    _updateState(currentScore);
  }

  // 승리 조건 확인
  bool _checkWinCondition(BoardModel aiBoard) {
    if (_gameState.listEquals(aiBoard.getCenterPattern(), _targetPattern!)) {
      debugPrint('🏆 [OnlineAIController] AI $aiPlayerId 패턴 완성!');
      if (!_gameState.gameOver) {
        MatchmakingService.updateGameResult(roomId, aiPlayerId);
      }
      stop();
      return true;
    }
    return false;
  }

  // 휴리스틱 계산 (오프라인 AI와 유사한 로직)
  int _calculateHeuristic(BoardModel aiBoard) {
    int score = 0;
    final centerPattern = aiBoard.getCenterPattern();
    
    for (int i = 0; i < 3; i++) {
      for (int j = 0; j < 3; j++) {
        if (centerPattern[i][j] != _targetPattern![i][j]) {
          score += 1;
          
          // 추가 페널티: 중앙에서 멀수록 더 큰 페널티
          final distFromCenter = (i - 1).abs() + (j - 1).abs();
          score += distFromCenter;
        }
      }
    }
    return score;
  }

  // 전략 업데이트
  void _updateStrategy(int currentScore) {
    if (_moveCount < _explorationMoves) {
      _currentStrategy = MoveStrategy.exploration;
    } else if (_stagnationCount >= _emergencyThreshold) {
      _currentStrategy = MoveStrategy.emergency;
    } else if (_stagnationCount >= _stagnationThreshold) {
      _currentStrategy = MoveStrategy.emergency;
    } else {
      _currentStrategy = MoveStrategy.hillClimbing;
    }

    if (kDebugMode) {
      debugPrint('[AI$aiPlayerId] 전략: $_currentStrategy, 점수: $currentScore, 정체: $_stagnationCount');
    }
  }

  // 탐색 단계 실행
  Future<bool> _executeExploration(BoardModel aiBoard) async {
    final possibleMoves = aiBoard.getValidMoves();
    
    if (possibleMoves.isNotEmpty) {
      possibleMoves.shuffle(_random);
      final move = possibleMoves.first;
      return await _executeMoveIfValid(aiBoard, move[0], move[1], '탐색');
    }
    return false;
  }

  // Hill Climbing 실행
  Future<bool> _executeHillClimbing(BoardModel aiBoard) async {
    final currentScore = _calculateHeuristic(aiBoard);
    final possibleMoves = aiBoard.getValidMoves();
    
    List<int>? bestMove;
    int bestScore = currentScore;
    
    // 각 이동을 시뮬레이션하여 최선의 이동 찾기
    for (final move in possibleMoves) {
      // 임시 보드 복사 (setBoard 메서드 사용)
      final tempBoard = BoardModel();
      final copiedBoard = aiBoard.board.map((row) => [...row]).toList();
      tempBoard.setBoard(copiedBoard);
      
      // 임시 이동
      tempBoard.moveTile(move[0], move[1]);
      
      // 점수 계산
      final score = _calculateHeuristic(tempBoard);
      
      if (score < bestScore) {
        bestMove = move;
        bestScore = score;
      }
    }
    
    if (bestMove != null) {
      return await _executeMoveIfValid(aiBoard, bestMove[0], bestMove[1], 'Hill Climb');
    }
    
    // 개선이 없으면 랜덤 이동
    if (possibleMoves.isNotEmpty) {
      possibleMoves.shuffle(_random);
      final move = possibleMoves.first;
      return await _executeMoveIfValid(aiBoard, move[0], move[1], 'Random');
    }
    
    return false;
  }

  // 긴급 랜덤 이동
  Future<bool> _executeEmergencyMove(BoardModel aiBoard) async {
    final possibleMoves = aiBoard.getValidMoves();
    
    if (possibleMoves.isNotEmpty) {
      possibleMoves.shuffle(_random);
      final move = possibleMoves.first;
      
      // 정체 카운터 리셋
      _stagnationCount = 0;
      return await _executeMoveIfValid(aiBoard, move[0], move[1], '긴급');
    }
    return false;
  }

  // 안전한 이동 실행
  Future<bool> _executeMoveIfValid(BoardModel aiBoard, int targetRow, int targetCol, String moveType) async {
    try {
      // 로컬 보드 업데이트
      aiBoard.moveTile(targetRow, targetCol);

      // Firestore에 업데이트
      await MatchmakingService.updatePlayerBoard(
        roomId,
        aiPlayerId,
        aiBoard.board,
        targetRow,
        targetCol,
      );

      if (kDebugMode) {
        debugPrint('🤖 [OnlineAIController] AI $aiPlayerId $moveType 이동: ($targetRow, $targetCol)');
      }
      
      return true;
    } catch (e) {
      debugPrint('❌ [OnlineAIController] AI $aiPlayerId 이동 실패 ($moveType): $e');
      return false;
    }
  }

  // 상태 업데이트
  void _updateState(int currentScore) {
    _moveCount++;
    
    if (_lastScore != -1) {
      if (currentScore >= _lastScore) {
        _stagnationCount++;
      } else {
        _stagnationCount = 0;
      }
    }
    
    _lastScore = currentScore;
  }

  // dispose
  void dispose() {
    stop();
  }
}