// === lib/services/online_opponent_controller.dart ===

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/board_model.dart';
import '../models/online_game_state.dart';
import '../models/matchmaking_service.dart';
import 'online_ai_controller.dart';

/// 온라인 환경에서 상대방(사람 또는 AI)의 행동을 관리하는 컨트롤러
class OnlineOpponentController {
  final OnlineGameState _gameState;
  final String _myPlayerId;
  final String _roomId;
  final String _hostId;

  // ✅ 현재 플레이어가 방장인지 확인하는 변수
  late final bool _isHost;

  final Map<String, OnlineAIController> _aiControllers = {};

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _roomSubscription;

  OnlineOpponentController({
    required OnlineGameState gameState,
    required String myPlayerId,
    required String roomId,
    required String hostId,
  })  : _gameState = gameState,
        _myPlayerId = myPlayerId,
        _roomId = roomId,
        _hostId = hostId {
    // ✅ 생성 시점에 방장 여부를 확인합니다.
    _isHost = (_myPlayerId == _hostId);

    _listenToRoomDataChanges();
    debugPrint('🟢 [OnlineOpponentController] 초기화됨. Room: $_roomId, Player: $_myPlayerId, IsHost: $_isHost');
  }

  /// Firestore의 방 문서 전체 변화를 리스닝
  void _listenToRoomDataChanges() {
    _roomSubscription = FirebaseFirestore.instance
        .collection('rooms')
        .doc(_roomId)
        .snapshots()
        .listen((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        debugPrint('❌ [OnlineOpponentController] Room does not exist.');
        return;
      }

      final data = snapshot.data()!;
      final List<String> aiPlayersInRoom = List<String>.from(data['aiPlayers'] ?? []);
      final targetPatternData = data['targetPattern'] as List<dynamic>?;
      
      // ✅ 오직 방장만 AI 컨트롤러를 관리하고 목표 패턴을 설정합니다.
      if (_isHost) {
        if (targetPatternData != null) {
          final newTargetPattern = BoardModel.expandFlattenedColors(targetPatternData.cast<int?>(), 3);
          _aiControllers.forEach((id, controller) {
            controller.setTargetPattern(newTargetPattern);
          });
        }
        _manageAIControllers(aiPlayersInRoom);
      }
      
      // 상대방 보드 업데이트는 모든 플레이어가 수행해야 합니다.
      final gameData = data['gameData'] as Map<String, dynamic>?;
      if (gameData != null) {
        _updateOpponentBoards(gameData);
      }

    }, onError: (error) {
      debugPrint('❌ [OnlineOpponentController] Room data stream error: $error');
    });
  }

  /// 상대방 보드 정보를 게임 상태에 업데이트하는 로직
  void _updateOpponentBoards(Map<String, dynamic> gameData) {
    gameData.forEach((opponentId, value) {
      if (opponentId == _myPlayerId) return; // 자신의 데이터는 건너뜀

      final boardData = value as Map<String, dynamic>;
      if (boardData.containsKey('currentBoard')) {
        final flattenedBoard = List<int?>.from(boardData['currentBoard']);
        final updatedBoard = BoardModel.expandFlattenedColors(flattenedBoard, _gameState.playerBoard.size);
        _gameState.updateOpponentBoard(opponentId, updatedBoard);
      }
    });
  }

  /// AI 컨트롤러 생성 및 중지 관리 (오직 방장만 실행)
  void _manageAIControllers(List<String> aiPlayerIdsInRoom) {
    Set<String> activeAIIds = aiPlayerIdsInRoom.toSet();
    Set<String> currentlyManagedAIIds = _aiControllers.keys.toSet();

    // 새로 추가된 AI 플레이어 시작
    for (final aiId in activeAIIds) {
      if (!currentlyManagedAIIds.contains(aiId)) {
        debugPrint('🤖 [Host-Side] 새로운 AI $aiId 시작.');
        final aiController = OnlineAIController(
          roomId: _roomId,
          aiPlayerId: aiId,
          gameState: _gameState,
          matchmakingService: MatchmakingService(),
          hostId: _hostId,
        );
        _aiControllers[aiId] = aiController;
        aiController.start();
      }
    }

    // 사라진 AI 플레이어 중지
    for (final managedAiId in currentlyManagedAIIds) {
      if (!activeAIIds.contains(managedAiId)) {
        debugPrint('🚫 [Host-Side] AI $managedAiId 중지 및 제거.');
        _aiControllers[managedAiId]?.stop();
        _aiControllers.remove(managedAiId);
      }
    }
  }

  void dispose() {
    _roomSubscription?.cancel();
    // 모든 AI 컨트롤러 중지
    _aiControllers.forEach((id, controller) {
      controller.stop();
    });
    _aiControllers.clear();
    debugPrint('🚫 [OnlineOpponentController] dispose 호출됨. 구독 및 AI 컨트롤러 중지.');
  }
}