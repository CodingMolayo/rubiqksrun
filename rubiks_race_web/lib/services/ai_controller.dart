//===lib/services/ai_controller.dart

import 'dart:async';
import 'dart:math';
//import 'dart:collection';
import 'package:flutter/foundation.dart';
import '../models/game_state.dart';
import '../models/puzzle_state.dart';
import '../models/board_model.dart';
import 'opponent_controller.dart';

// 이동 전략 타입
enum MoveStrategy { 
  exploration,    // 초기 탐색
  hillClimbing,   // 언덕 오르기
  simulatedAnnealing, // 담금질 기법
  aStar,          // A* 알고리즘
  emergency       // 긴급 랜덤
}

/// 개선된 AI 컨트롤러 클래스
class AIController implements OpponentController {
  final GameState gameState;
  final int aiIndex; // 어떤 AI 보드를 제어할지
  Timer? _timer;
  final Random _random = Random();
  
  // 전략 상태 관리
  int _moveCount = 0;
  int _stagnationCount = 0;
  int _lastScore = -1;
  double _temperature = 100.0;
  MoveStrategy _currentStrategy = MoveStrategy.exploration;
  
  // 설정 가능한 파라미터들
  static const int _explorationMoves = 5;
  static const int _stagnationThreshold = 8;
  static const int _emergencyThreshold = 15;
  static const double _coolingRate = 0.95;
  static const double _minTemperature = 1.0;
  
  // 메모이제이션용 캐시 (LRU 방식으로 개선)
  final _LRUCache<int, int> _heuristicCache = _LRUCache<int, int>(500);
  
  // 퍼즐 크기
  late final int _boardSize;
  late final int _centerRow;
  late final int _centerCol;

  AIController(this.gameState, this.aiIndex) {
    _boardSize = 5; // BoardModel이 5x5 보드라고 가정
    _centerRow = _boardSize ~/ 2;
    _centerCol = _boardSize ~/ 2;
  }

  // AI 보드 접근을 위한 getter
  BoardModel get aiBoard => gameState.aiBoards[aiIndex];

  @override
  void start(String difficulty) {
    try {
      final interval = _getInterval(difficulty);
      _resetState();

      debugPrint('[AI$aiIndex] 시작 - 간격: ${interval}ms');
      
      _timer = Timer.periodic(Duration(milliseconds: interval), (_) {
        if (gameState.gameOver) {
          debugPrint('[AI$aiIndex] 게임 종료로 타이머 정지');
          stop();
          return;
        }

        try {
          _executeMove();

          // UI 업데이트를 위한 게임 상태 알림
          gameState.notifyListeners();

        } catch (e) {
          debugPrint('[AI$aiIndex] 이동 중 오류: $e');
        }
        
        _executeMove();
      });
    } catch (e) {
      debugPrint('[AI$aiIndex] 시작 실패: $e');
    }
  }

  /// 상태 초기화
  void _resetState() {
    _moveCount = 0;
    _stagnationCount = 0;
    _lastScore = -1;
    _temperature = 100.0;
    _currentStrategy = MoveStrategy.exploration;
    _heuristicCache.clear();
  }

  /// 메인 이동 실행 로직
  void _executeMove() {
    try {
      final currentScore = _getCurrentScore();
      _updateStrategy(currentScore);
      
      bool moveExecuted = false;
      
      switch (_currentStrategy) {
        case MoveStrategy.exploration:
          moveExecuted = _executeExploration();
          break;
        case MoveStrategy.hillClimbing:
          moveExecuted = _executeHillClimbing();
          break;
        case MoveStrategy.simulatedAnnealing:
          moveExecuted = _executeSimulatedAnnealing();
          break;
        case MoveStrategy.aStar:
          moveExecuted = _executeAStar();
          break;
        case MoveStrategy.emergency:
          moveExecuted = _executeEmergencyMove();
          break;
      }
      
      if (!moveExecuted) {
        _executeEmergencyMove();
      }

      if (moveExecuted) {
      // 직접 승리 조건 확인
      final pattern = aiBoard.getCenterPattern();
      bool isComplete = true;
      for (int i = 0; i < 3; i++) {
        for (int j = 0; j < 3; j++) {
          if (pattern[i][j] != gameState.targetPattern[i][j]) {
            isComplete = false;
            break;
          }
        }
        if (!isComplete) break;
      }
      
      if (isComplete) {
        gameState.gameOver = true;
        gameState.winner = 'computer';
        gameState.winnerIndex = aiIndex;
        gameState.notifyListeners();
        stop(); // 이 AI 정지
      }
    }
      
      _updateState(currentScore);
    } catch (e) {
      debugPrint('[AI$aiIndex] 이동 실행 오류: $e');
      _executeEmergencyMove();
    }
  }

  /// 현재 점수 계산 (캐싱 적용)
  int _getCurrentScore() {
    final stateHash = _getStateHash();
    
    final cachedScore = _heuristicCache.get(stateHash);
    if (cachedScore != null) {
      return cachedScore;
    }
    
    final current = PuzzleState(
      board: aiBoard.board.map((row) => [...row]).toList(),
      empty: [...aiBoard.empty],
    );
    final score = current.getHeuristic(gameState.targetPattern);
    
    _heuristicCache.put(stateHash, score);
    return score;
  }

  /// 상태 해시 계산 (개선된 해시 함수) - 타입 에러 수정
  int _getStateHash() {
    int hash = 0;
    final board = aiBoard.board;
    
    for (int r = 0; r < _boardSize; r++) {
      for (int c = 0; c < _boardSize; c++) {
        final colorIndex = board[r][c]?.toARGB32() ?? 0;
        // num 타입 에러 수정: 명시적으로 int로 변환
        hash = ((hash * 31 + colorIndex + r * _boardSize + c).toInt()) & 0x7FFFFFFF;
      }
    }
    
    final emptyHash = aiBoard.empty[0] * _boardSize + aiBoard.empty[1];
    hash = ((hash * 31 + emptyHash).toInt()) & 0x7FFFFFFF;
    return hash;
  }

  /// 전략 업데이트 로직
  void _updateStrategy(int currentScore) {
    if (_moveCount < _explorationMoves) {
      _currentStrategy = MoveStrategy.exploration;
    } else if (_stagnationCount >= _emergencyThreshold) {
      _currentStrategy = MoveStrategy.emergency;
    } else if (currentScore >= 20) {
      _currentStrategy = MoveStrategy.aStar;
    } else if (_stagnationCount >= _stagnationThreshold) {
      _currentStrategy = MoveStrategy.simulatedAnnealing;
    } else {
      _currentStrategy = MoveStrategy.hillClimbing;
    }
    
    if (kDebugMode) {
      debugPrint('[AI$aiIndex] 전략: $_currentStrategy, 점수: $currentScore, 정체: $_stagnationCount');
    }
  }

  /// 탐색 단계 실행
  bool _executeExploration() {
    final validMoves = _getValidMoves(aiBoard.empty);
    
    if (validMoves.isNotEmpty) {
      validMoves.shuffle(_random);
      final move = validMoves.first;
      return _executeMoveIfValid(move[0], move[1], '탐색');
    }
    return false;
  }

  /// Hill Climbing 실행
  bool _executeHillClimbing() {
    final current = _createCurrentState();
    final currentScore = current.getHeuristic(gameState.targetPattern);
    final validMoves = _getValidMoves(current.empty);
    
    List<int>? bestMove;
    int bestScore = currentScore;
    
    for (final move in validMoves) {
      final neighbor = current.copyWithMove(move[0], move[1]);
      final score = neighbor.getHeuristic(gameState.targetPattern);
      
      if (score < bestScore) {
        bestMove = move;
        bestScore = score;
      }
    }
    
    if (bestMove != null) {
      return _executeMoveIfValid(bestMove[0], bestMove[1], 'Hill Climb');
    }
    
    return false;
  }

  /// Simulated Annealing 실행
  bool _executeSimulatedAnnealing() {
    final current = _createCurrentState();
    final currentScore = current.getHeuristic(gameState.targetPattern);
    final validMoves = _getValidMoves(current.empty);
    
    if (validMoves.isEmpty) return false;
    
    validMoves.shuffle(_random);
    final move = validMoves.first;
    final neighbor = current.copyWithMove(move[0], move[1]);
    final newScore = neighbor.getHeuristic(gameState.targetPattern);
    
    // 받아들일 확률 계산
    final delta = newScore - currentScore;
    final probability = delta <= 0 ? 1.0 : exp(-delta / _temperature);
    
    if (_random.nextDouble() < probability) {
      // 온도 감소
      _temperature = max(_minTemperature, _temperature * _coolingRate);
      return _executeMoveIfValid(move[0], move[1], 'SA');
    }
    
    return false;
  }

  /// 경량화된 A* 실행
  bool _executeAStar() {
    if (kDebugMode) {
      debugPrint('[AI$aiIndex] A* 탐색 시작');
    }
    
    final stopwatch = Stopwatch()..start();
    final initial = _createCurrentState();
    final target = gameState.targetPattern;
    
    // 간단한 우선순위 큐 구현 (HeapPriorityQueue 대신)
    final queue = <_AStarNode>[];
    final visited = <int>{};
    
    queue.add(_AStarNode(initial, 0, initial.getHeuristic(target)));
    
    int exploredNodes = 0;
    const maxExploredNodes = 1000; // 제한 축소
    const maxTimeMs = 500; // 시간 제한 축소
    
    _AStarNode? bestNode;
    int bestHeuristic = initial.getHeuristic(target);
    
    while (queue.isNotEmpty && exploredNodes < maxExploredNodes) {
      exploredNodes++;
      
      if (stopwatch.elapsedMilliseconds > maxTimeMs) {
        break;
      }
      
      // 수동으로 최소값 찾기 (간단한 우선순위 큐)
      queue.sort((a, b) => a.f.compareTo(b.f));
      final current = queue.removeAt(0);
      
      final stateHash = _getStateHashForState(current.state);
      
      if (visited.contains(stateHash)) continue;
      visited.add(stateHash);
      
      if (current.h < bestHeuristic) {
        bestNode = current;
        bestHeuristic = current.h;
      }
      
      if (current.h == 0) {
        bestNode = current;
        break;
      }
      
      // 이웃 상태 확장 (최대 4개로 제한)
      final validMoves = _getValidMoves(current.state.empty);
      for (final move in validMoves.take(4)) {
        final neighbor = current.state.copyWithMove(move[0], move[1]);
        final neighborHash = _getStateHashForState(neighbor);
        
        if (!visited.contains(neighborHash)) {
          final h = neighbor.getHeuristic(target);
          queue.add(_AStarNode(neighbor, current.g + 1, h));
        }
      }
    }
    
    stopwatch.stop();
    
    if (bestNode != null && bestNode.state.moves.isNotEmpty) {
      final firstMove = bestNode.state.moves.first;
      final parts = firstMove.split(',').map(int.parse).toList();
      final targetRow = aiBoard.empty[0] + parts[0];
      final targetCol = aiBoard.empty[1] + parts[1];
      
      return _executeMoveIfValid(targetRow, targetCol, 'A*');
    }
    
    return false;
  }

  /// 긴급 랜덤 이동
  bool _executeEmergencyMove() {
    final validMoves = _getValidMoves(aiBoard.empty);
    
    if (validMoves.isNotEmpty) {
      validMoves.shuffle(_random);
      final move = validMoves.first;
      
      // 정체 카운터 리셋
      _stagnationCount = 0;
      return _executeMoveIfValid(move[0], move[1], '긴급');
    }
    return false;
  }

  /// 안전한 이동 실행 - BoardModel의 moveTile 메서드 사용
  bool _executeMoveIfValid(int row, int col, String moveType) {
    try {
      if (_isValidPosition(row, col)) {
        aiBoard.moveTile(row, col);
        if (kDebugMode) {
          debugPrint('[AI$aiIndex] $moveType 이동: ($row, $col)');
        }
        return true;
      }
    } catch (e) {
      debugPrint('[AI$aiIndex] 이동 실패 ($moveType): $e');
    }
    return false;
  }

  /// 위치 유효성 검사
  bool _isValidPosition(int row, int col) {
    return row >= 0 && row < _boardSize && col >= 0 && col < _boardSize;
  }

  /// 상태 업데이트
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

  /// 현재 상태 생성
  PuzzleState _createCurrentState() {
    return PuzzleState(
      board: aiBoard.board.map((row) => [...row]).toList(),
      empty: [...aiBoard.empty],
    );
  }

  /// 특정 상태에 대한 해시 계산 - 타입 에러 수정
  int _getStateHashForState(PuzzleState state) {
    int hash = 0;
    
    for (int r = 0; r < _boardSize; r++) {
      for (int c = 0; c < _boardSize; c++) {
        final colorIndex = state.board[r][c]?.toARGB32() ?? 0;
        // num 타입 에러 수정: 명시적으로 int로 변환
        hash = ((hash * 31 + colorIndex + r * _boardSize + c).toInt()) & 0x7FFFFFFF;
      }
    }
    
    final emptyHash = state.empty[0] * _boardSize + state.empty[1];
    hash = ((hash * 31 + emptyHash).toInt()) & 0x7FFFFFFF;
    return hash;
  }

  /// 유효한 이동 반환
  List<List<int>> _getValidMoves(List<int> emptyPos) {
    final r = emptyPos[0];
    final c = emptyPos[1];
    
    final directions = [
      [r - 1, c], // 위
      [r + 1, c], // 아래
      [r, c - 1], // 왼쪽
      [r, c + 1], // 오른쪽
    ];
    
    return directions.where((pos) {
      final nr = pos[0];
      final nc = pos[1];
      return nr >= 0 && nr < _boardSize && nc >= 0 && nc < _boardSize;
    }).toList();
  }

  /// 난이도별 간격 설정
  int _getInterval(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return 1200;
      case 'normal':
        return 800;
      case 'hard':
        return 500;
      case 'extreme':
        return 300;
      default:
        return 800;
    }
  }

  @override
  void stop() {
    _timer?.cancel();
    _heuristicCache.clear();
  }

  @override
  void onPlayerMove(int r, int c) {
    // 플레이어 이동에 대한 반응 - 필요시 구현
  }
}

/// LRU 캐시 구현
class _LRUCache<K, V> {
  final int _maxSize;
  final Map<K, _CacheNode<K, V>> _cache = {};
  _CacheNode<K, V>? _head;
  _CacheNode<K, V>? _tail;

  _LRUCache(this._maxSize);

  V? get(K key) {
    final node = _cache[key];
    if (node != null) {
      _moveToHead(node);
      return node.value;
    }
    return null;
  }

  void put(K key, V value) {
    final existing = _cache[key];
    if (existing != null) {
      existing.value = value;
      _moveToHead(existing);
      return;
    }

    final newNode = _CacheNode(key, value);
    _cache[key] = newNode;

    if (_head == null) {
      _head = _tail = newNode;
    } else {
      newNode.next = _head;
      _head!.prev = newNode;
      _head = newNode;
    }

    if (_cache.length > _maxSize) {
      _removeLast();
    }
  }

  void _moveToHead(_CacheNode<K, V> node) {
    if (node == _head) return;

    // Remove from current position
    if (node.prev != null) {
      node.prev!.next = node.next;
    }
    if (node.next != null) {
      node.next!.prev = node.prev;
    }
    if (node == _tail) {
      _tail = node.prev;
    }

    // Move to head
    node.prev = null;
    node.next = _head;
    _head!.prev = node;
    _head = node;
  }

  void _removeLast() {
    if (_tail != null) {
      _cache.remove(_tail!.key);
      if (_tail!.prev != null) {
        _tail!.prev!.next = null;
        _tail = _tail!.prev;
      } else {
        _head = _tail = null;
      }
    }
  }

  void clear() {
    _cache.clear();
    _head = _tail = null;
  }
}

/// LRU 캐시 노드
class _CacheNode<K, V> {
  final K key;
  V value;
  _CacheNode<K, V>? prev;
  _CacheNode<K, V>? next;

  _CacheNode(this.key, this.value);
}

/// A* 알고리즘용 노드 클래스
class _AStarNode {
  final PuzzleState state;
  final int g; // 시작점부터의 비용
  final int h; // 휴리스틱 값
  int get f => g + h; // 총 비용

  _AStarNode(this.state, this.g, this.h);
}