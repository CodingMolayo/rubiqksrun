// === lib/models/online_game_state.dart ===

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/board_model.dart';
import '../models/matchmaking_service.dart'; // MatchmakingService 임포트

class OnlineGameState extends ChangeNotifier {
  final String roomId;
  final String playerId;
  final String hostId; // 방장 ID 추가
  final MatchmakingService _matchmakingService;

  late BoardModel playerBoard;
  late List<List<Color?>> targetPattern;

  final Map<String, BoardModel> opponentBoards = {};
  final Map<String, String> playerNames = {}; // playerId -> 닉네임
  final Set<String> aiPlayerIds = {}; // ✅ AI 플레이어 ID 목록

  String? winnerId;
  bool gameOver = false;
  Timer? _gameStartTimer; // ✅ 10초 자동 시작 타이머
  Timer? _endTimer;
 
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _roomSubscription;

  String? _currentErrorMessage;
  String? get currentErrorMessage => _currentErrorMessage;

  OnlineGameState({
    required this.roomId,
    required this.playerId,
    required this.hostId, // 생성자로 방장 ID 받기
    required MatchmakingService matchmakingService,
  }) : _matchmakingService = matchmakingService {
    playerBoard = BoardModel();
    targetPattern = List.generate(3, (_) => List.generate(3, (_) => null)); // 초기화 유지

    _listenToRoomChanges(); // Firestore 변화 리스닝 시작
    initializePlayerName(); // 플레이어 닉네임 초기화
    debugPrint('🔴 [OnlineGameState] 초기화됨. Room: $roomId, Player: $playerId, Host: $hostId');
  }

  // 방 상태 변화 리스너
  void _listenToRoomChanges() {
    _roomSubscription = FirebaseFirestore.instance
        .collection('rooms')
        .doc(roomId)
        .snapshots()
        .listen((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        debugPrint('❌ [OnlineGameState] Room does not exist or data is null.');
        // 게임이 종료되었거나 방이 삭제된 경우 처리
        // 필요에 따라 게임 종료 처리 또는 이전 화면으로 이동
        gameOver = true;
        notifyListeners();
        return;
      }

      final data = snapshot.data()!;
      final status = data['status'] as String?;
      final newPlayers = List<String>.from(data['players'] ?? []);
      // ✅ Firestore에서 닉네임 맵을 가져옵니다.
      final nicknamesFromFirestore = data['playerNicknames'] as Map<String, dynamic>? ?? {};

      final newAiPlayerIds = List<String>.from(data['aiPlayers'] ?? []); // AI 플레이어 ID 가져오기
      final winner = data['winnerId'] as String?;
      final targetPatternData = data['targetPattern'] as List<dynamic>?;
      final gameData = data['gameData'] as Map<String, dynamic>?;

      // 게임 상태 업데이트
      if (status == 'started' || status == 'playing') {
        gameOver = false;
        winnerId = null;
      } else if (status == 'finished') {
        gameOver = true;
        winnerId = winner;
      }

      // 목표 패턴 업데이트
      if (targetPatternData != null) {
        targetPattern = BoardModel.expandFlattenedColors(targetPatternData.cast<int?>(), 3);
        debugPrint('🎯 [OnlineGameState] 목표 패턴 업데이트됨.');
      }

      // AI 플레이어 목록 업데이트
      aiPlayerIds.clear();
      aiPlayerIds.addAll(newAiPlayerIds);
      debugPrint('🤖 [OnlineGameState] AI 플레이어 ID 목록 업데이트: $aiPlayerIds');

      // 플레이어 목록 및 상대방 보드 업데이트
      Set<String> activePlayers = newPlayers.toSet();
      Set<String> currentOpponents = opponentBoards.keys.toSet();

      // 새로운 플레이어/AI 추가 및 이름 업데이트
      for (final pId in activePlayers) {
        if (pId == playerId) continue; // 자신은 제외

        // if (!playerNames.containsKey(pId)) {
    //   final isAI = aiPlayerIds.contains(pId);
    //   playerNames[pId] = _generateNickname(isAI: isAI);
    // }

    // ✅ [수정 후] Firestore에서 가져온 닉네임을 사용합니다.
    if (nicknamesFromFirestore.containsKey(pId)) {
        playerNames[pId] = nicknamesFromFirestore[pId] as String;
    } else if (aiPlayerIds.contains(pId) && !playerNames.containsKey(pId)) {
        // AI 닉네임은 여전히 로컬에서 생성 (AI는 닉네임을 직접 저장하지 않으므로)
        playerNames[pId] = _generateNickname(isAI: true);
    }

        // 게임 데이터 업데이트 (상대방 보드)
      final opponentGameData = gameData?[pId] as Map<String, dynamic>?;
      if (opponentGameData != null && opponentGameData.containsKey('currentBoard')) {
        final flattenedBoard = List<int?>.from(opponentGameData['currentBoard']);
        final updatedOpponentBoardColors = BoardModel.expandFlattenedColors(flattenedBoard, playerBoard.size);

        // ✅ [수정] BoardModel 생성자 수정 - size 매개변수 사용
        if (opponentBoards.containsKey(pId)) {
          opponentBoards[pId]!.setBoard(updatedOpponentBoardColors);
        } else {
          opponentBoards[pId] = BoardModel(size: playerBoard.size);
          opponentBoards[pId]!.setBoard(updatedOpponentBoardColors);
        }
      } else if (!opponentBoards.containsKey(pId)) {
        opponentBoards[pId] = BoardModel(size: playerBoard.size);
      }
    }

      // 나간 플레이어 제거
      for (final oppId in currentOpponents) {
        if (!activePlayers.contains(oppId)) {
          opponentBoards.remove(oppId);
          playerNames.remove(oppId);
          debugPrint('👋 [OnlineGameState] 상대방 떠남: $oppId');
        }
      }
      
      notifyListeners();
    }, onError: (error) {
      _currentErrorMessage = '게임 상태 업데이트 오류: $error';
      debugPrint('❌ [OnlineGameState] Room subscription error: $error');
      notifyListeners();
      _clearErrorMessage();
    });
  }

  // 플레이어의 타일 이동 및 Firestore 업데이트 요청
  void movePlayerTile(int row, int col) {
    if (gameOver) {
      _currentErrorMessage = "게임이 종료되었습니다.";
      notifyListeners();
      _clearErrorMessage();
      return;
    }

    if (playerBoard.canMove(row, col)) {
      playerBoard.moveTile(row, col);
      notifyListeners();
      debugPrint('➡️ [OnlineGameState] 내 보드 타일 이동: ($row, $col)');

      // Firestore에 보드 상태 업데이트 요청
      MatchmakingService.updatePlayerBoard(
        roomId,
        playerId,
        playerBoard.board,
        row,
        col,
      );

      // 승리 조건 체크
      if (_checkWinCondition(playerBoard.board, targetPattern)) {
        if (!gameOver) { // 중복 승리 보고 방지
          gameOver = true;
          winnerId = playerId;
          notifyListeners();
          debugPrint('🏆 [OnlineGameState] 플레이어 $playerId 승리! Room $roomId');
          MatchmakingService.updateGameResult(roomId, playerId);
        }
      }
    } else {
      _currentErrorMessage = "유효하지 않은 이동입니다.";
      notifyListeners();
      _clearErrorMessage();
    }
  }

  // 상대방 보드 업데이트 (OnlineOpponentController에서 호출)
  void updateOpponentBoard(String opponentId, List<List<Color?>> newBoard) {
    opponentBoards[opponentId]?.setBoard(newBoard);
    notifyListeners();
      // debugPrint('👥 [OnlineGameState] 상대방 $opponentId 보드 업데이트.');
      // 상대방의 승리도 여기서 체크할 수 있지만, Firestore의 winnerId로 최종 결정하는 것이 더 안정적입니다.
  }


  // 승리 조건 체크
  bool _checkWinCondition(List<List<Color?>> currentBoard, List<List<Color?>> targetPattern) {
    final playerCenterPattern = playerBoard.getCenterPattern();
    final isWin = listEquals(playerCenterPattern, targetPattern);
    if (isWin) {
      debugPrint('✅ [OnlineGameState] 승리 조건 달성 감지!');
    }
    return isWin;
  }

  void initializePlayerName() {
    if (!playerNames.containsKey(playerId)) {
      playerNames[playerId] = _generateNickname(isAI: false); // 본인은 AI가 아님
      notifyListeners();
      debugPrint('👤 [OnlineGameState] 플레이어 닉네임 초기화: $playerId -> ${playerNames[playerId]}');
    }
  }

  // 닉네임 생성 시 AI 여부 반영
  String _generateNickname({bool isAI = false}) {
    final List<String> moods = ['불타는', '신나는', '졸린', '수줍은', '배고픈', '손 흔드는', '수영하는', '귀여운'];
    final List<String> animals = ['고양이', '강아지', '사자', '호랑이', '토끼', '팬더', '여우', '늑대'];
    final random = Random();
    final String prefix = isAI ? 'AI ' : ''; // AI인 경우 접두사 추가
    return '$prefix${moods[random.nextInt(moods.length)]} ${animals[random.nextInt(animals.length)]}';
  }

  void _clearErrorMessage() {
    Timer(const Duration(seconds: 3), () {
      _currentErrorMessage = null;
      notifyListeners();
    });
  }

  // List<List<Color?>> 비교를 위한 헬퍼 함수
  bool listEquals(List<List<Color?>>? a, List<List<Color?>>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].length != b[i].length) return false;
      for (int j = 0; j < a[i].length; j++) {
        if (a[i][j]?.toARGB32() != b[i][j]?.toARGB32()) return false;
      }
    }
    return true;
  }

  @override
  void dispose() {
    _roomSubscription?.cancel();
    debugPrint('🚫 [OnlineGameState] dispose 호출됨. 구독 해제.');
    super.dispose();
  }
}