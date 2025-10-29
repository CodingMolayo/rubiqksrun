// === lib/models/matchmaking_service.dart ===

import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart'; // Color, material.dart 임포트
import '../models/board_model.dart'; // BoardModel을 임포트합니다.

class MatchmakingService {
  static const int MAX_PLAYERS = 5; // 5인 플레이로 고정

  /// 현재 사용자를 익명으로 인증하고 UID를 반환합니다.
  static Future<String> authenticateUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) return user.uid;

    final credential = await FirebaseAuth.instance.signInAnonymously();
    return credential.user!.uid;
  }

  // 닉네임 생성 시 AI 여부 반영
  static String _generateNickname({bool isAI = false}) {
    final List<String> moods = [
      '불타는', '신나는', '졸린', '수줍은', '배고픈', '손 흔드는', '수영하는', '귀여운',
      '용감한', '똑똑한', '재빠른', '느긋한', '활기찬', '차분한', '장난꾸러기', '다정한'
    ];
    final List<String> animals = [
      '고양이', '강아지', '사자', '호랑이', '토끼', '팬더', '여우', '늑대',
      '알파카', '코알라', '햄스터', '다람쥐', '북극곰', '독수리', '돌고래', '코끼리'
    ];
    final random = Random();
    final String prefix = isAI ? '🤖 ' : ''; // 이모지로 더 직관적으로
    return '$prefix${moods[random.nextInt(moods.length)]} ${animals[random.nextInt(animals.length)]}';
  }

  /// 플레이어가 대기 중인 방에 참여하거나 새 방을 생성합니다.
  static Future<String> joinOrCreateRoom(String playerId) async {
    final rooms = FirebaseFirestore.instance.collection('rooms');
    // ✅ 플레이어의 닉네임을 여기서 생성
    final String nickname = _generateNickname();

    // 1. 플레이어가 이미 대기 중인 방에 있는지 확인합니다.
    final existingRoomsQuery = await rooms
        .where('status', isEqualTo: 'waiting')
        .where('players', arrayContains: playerId)
        .limit(1)
        .get();
    if (existingRoomsQuery.docs.isNotEmpty) {
      if (kDebugMode) print('Player $playerId already in room: ${existingRoomsQuery.docs.first.id}');
      return existingRoomsQuery.docs.first.id;
    }

    // 2. 대기 중인 방을 찾습니다 (빈 슬롯이 있는 방).
    final querySnapshot = await rooms
        .where('status', isEqualTo: 'waiting')
        .where('playerCount', isLessThan: MAX_PLAYERS) // playerCount가 5 미만인 방
        .orderBy('playerCount', descending: true)     // 4/5, 3/5... 순으로 사람 많은 방부터 입장        .limit(1)
        .get();

    if (querySnapshot.docs.isNotEmpty) {
      final roomDoc = querySnapshot.docs.first;
      final roomId = roomDoc.id;
      final data = roomDoc.data();
      List<String> players = List<String>.from(data['players'] ?? []);

      if (players.length < MAX_PLAYERS) {
        players.add(playerId);
        await roomDoc.reference.update({
          'players': players,
          'playerCount': players.length, // 카운트 필드 업데이트
          'playerNicknames.$playerId': nickname, // 닉네임 필드 추가
        });
        if (kDebugMode) print('Player $playerId joined existing room: $roomId');
        return roomId;
      }
    }

    // 3. 적합한 방이 없으면 새 방을 생성합니다.
    final newRoomRef = await rooms.add({
      'hostId': playerId,
      'players': [playerId],
      'playerCount': 1,
      'status': 'waiting',
      'createdAt': FieldValue.serverTimestamp(),
      'playerNicknames': {playerId: nickname}, // 닉네임 필드 추가
      'gameData': {}, // 각 플레이어의 게임 데이터를 저장할 맵
      'winnerId': null,
      'targetPattern': null, // 게임 시작 시 생성
    });
    if (kDebugMode) print('Player $playerId created new room: ${newRoomRef.id}');
    return newRoomRef.id;
  }

  /// 방에 AI 플레이어를 채웁니다. 방장만 호출해야 합니다.
  static Future<void> fillAISlotsIfNeeded(String roomId) async {
    final roomRef = FirebaseFirestore.instance.collection('rooms').doc(roomId);
    final snapshot = await roomRef.get();
    if (!snapshot.exists) {
      if (kDebugMode) print('Room $roomId does not exist for AI filling.');
      return;
    }

    final data = snapshot.data();
    if (data == null) return;

    final players = List<String>.from(data['players'] ?? []);
    final status = data['status'] as String?;
    final hostId = data['hostId'] as String?;

    // 이미 게임이 시작되었거나 대기 상태가 아니거나, 현재 플레이어가 방장이 아니면 AI 채우기 스킵
    if (status != 'waiting' || players.length >= MAX_PLAYERS) {
      if (kDebugMode) print('Room $roomId is not in waiting status or already full, skipping AI fill.');
      return;
    }

    List<String> updatedPlayers = List.from(players);
    List<String> currentAIPlayerIds = List<String>.from(data['aiPlayers'] ?? []); // 기존 AI 플레이어 ID 목록 가져오기

    int aiCount = 0;
    while (updatedPlayers.length < MAX_PLAYERS) {
      final newAiId = 'ai_player_${roomId.substring(0,4)}_${aiCount++}_${DateTime.now().millisecondsSinceEpoch}';
      updatedPlayers.add(newAiId);
      currentAIPlayerIds.add(newAiId); // 새 AI ID를 AI 목록에 추가
    }

    await roomRef.update({
      'players': updatedPlayers,
      'playerCount': updatedPlayers.length,
      'aiPlayers': currentAIPlayerIds, // AI 플레이어 ID 목록 업데이트
      // 'status': 'ready' 또는 'started'로 변경은 startGame에서만 이루어져야 합니다.
    });
    if (kDebugMode) print('Room $roomId filled with AI players. New players: $updatedPlayers');
  }

    /// ✅ 새로운 static 메서드: 방에 AI 플레이어를 하나 추가합니다.
    /// 이 함수는 10초 타이머 내부에서 호출될 때 사용될 것입니다.

  static Future<void> addAIToRoom(String roomId, String hostId) async {
    final roomRef = FirebaseFirestore.instance.collection('rooms').doc(roomId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      DocumentSnapshot roomSnapshot = await transaction.get(roomRef);
      if (!roomSnapshot.exists) return;

      Map<String, dynamic> data = roomSnapshot.data() as Map<String, dynamic>;
      List<String> currentPlayers = List<String>.from(data['players'] ?? []);
      List<String> currentAIPlayers = List<String>.from(data['aiPlayers'] ?? []);

      // 아직 빈 슬롯이 있는지 확인
      if (currentPlayers.length < MAX_PLAYERS) {
        String aiPlayerId = 'ai_player_${roomRef.id}_${currentAIPlayers.length}_${DateTime.now().millisecondsSinceEpoch}';
        currentPlayers.add(aiPlayerId);
        currentAIPlayers.add(aiPlayerId);

        transaction.update(roomRef, {
          'players': currentPlayers,
          'aiPlayers': currentAIPlayers,
          'playerCount': currentPlayers.length,
        });
        if (kDebugMode) print('AI player $aiPlayerId added to room $roomId. Total players: ${currentPlayers.length}');
      } else {
        if (kDebugMode) print('Room $roomId is already full, cannot add more AI.');
      }
    });
  }

  /// 게임을 시작하고 Firestore에 상태를 업데이트합니다. 방장만 호출해야 합니다.
  static Future<void> startGame(String roomId, List<int?> initialTargetPattern) async {
    final roomRef = FirebaseFirestore.instance.collection('rooms').doc(roomId);
    await roomRef.update({
      'status': 'started', // 'playing' -> 'started'로 변경 (일관성 유지)
      'targetPattern': initialTargetPattern,
      'startedAt': FieldValue.serverTimestamp(),
    });
    if (kDebugMode) print('Game started in room $roomId with target pattern.');
  }

  /// 플레이어의 보드 상태를 Firestore에 업데이트합니다.
  static Future<void> updatePlayerBoard(String roomId, String playerId, List<List<Color?>> currentBoardTiles, int row, int col) async {
    final roomRef = FirebaseFirestore.instance.collection('rooms').doc(roomId);

    final List<int?> flattenedBoardTiles = BoardModel.flattenBoardColors(currentBoardTiles);

    await roomRef.update({
      'gameData.$playerId': {
        'currentBoard': flattenedBoardTiles, // 평탄화된 보드 상태 저장
        'lastMoveRow': row,
        'lastMoveCol': col,
        'timestamp': FieldValue.serverTimestamp(),
      }
    });
    if (kDebugMode) print('Player $playerId move updated in room $roomId.');
  }

  /// 게임 결과(승자)를 Firestore에 업데이트합니다.
  static Future<void> updateGameResult(String roomId, String winnerId) async {
    final roomRef = FirebaseFirestore.instance.collection('rooms').doc(roomId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      DocumentSnapshot currentRoomSnapshot = await transaction.get(roomRef);
      final data = currentRoomSnapshot.data() as Map<String, dynamic>?;

      if (data != null && data['winnerId'] == null) {
        transaction.update(roomRef, {
          'winnerId': winnerId,
          'status': 'finished', // 게임 상태를 'finished'로 변경
          'finishedAt': FieldValue.serverTimestamp(),
        });
        if (kDebugMode) print('Winner $winnerId recorded for room $roomId. Game finished.');
      } else {
        if (kDebugMode) print('Winner already recorded or room data is null for room $roomId.');
      }
    }).catchError((error) {
      if (kDebugMode) print('Failed to update game result in transaction: $error');
    });
  }

  // 방 삭제 (선택 사항, 호스트가 방을 나갈 때 등)
  static Future<void> deleteRoom(String roomId) async {
    final roomRef = FirebaseFirestore.instance.collection('rooms').doc(roomId);
    await roomRef.delete();
    if (kDebugMode) print('Room $roomId deleted.');
  }
}