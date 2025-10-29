// === lib/screens/online_waiting_screen.dart ===

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../models/matchmaking_service.dart';
import '../models/online_game_state.dart';
import '../models/board_model.dart';
import 'online_game_container.dart';
import 'countdown_screen.dart'; // ✅ 오프라인 게임 전환을 위해 추가
import 'package:qr_flutter/qr_flutter.dart';


class OnlineWaitingScreen extends StatefulWidget {
  final String? roomId;
  final String? playerId;

  const OnlineWaitingScreen({
    super.key,
    this.roomId,
    this.playerId,
  });

  @override
  State<OnlineWaitingScreen> createState() => _OnlineWaitingScreenState();
}

class _OnlineWaitingScreenState extends State<OnlineWaitingScreen> {
  String? roomId;
  String? playerId;
  bool isReady = false;
  int currentPlayers = 0;
  List<String> playerList = [];
  Timer? _hostStartGameTimer;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? roomSubscription;
  String? _hostId;
  
  bool _isInitialized = false;
  bool _isNavigating = false;
  Timer? _timeoutTimer; // ✅ [추가] 매칭 실패 감지를 위한 안전장치 타이머

  @override
  void initState() {
    super.initState();
    roomId = widget.roomId;
    playerId = widget.playerId;
    _initMatchmaking();
  }

  @override
  void dispose() {
    _hostStartGameTimer?.cancel();
    _timeoutTimer?.cancel(); // ✅ 안전장치 타이머도 반드시 취소
    roomSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initMatchmaking() async {
    try {
      playerId ??= await MatchmakingService.authenticateUser();
      roomId ??= await MatchmakingService.joinOrCreateRoom(playerId!);

      if (roomId != null && mounted) {
        setState(() {
          _isInitialized = true;
        });
        _listenToRoomChanges(roomId!);
        _startTimeoutTimer(); // ✅ 초기화 성공 시 안전장치 타이머 시작
      } else {
        if (mounted) Navigator.of(context).pop();
      }
    } catch (e) {
      debugPrint('❌ [OnlineWaitingScreen] 초기화 오류: $e');
      if (mounted) {
        _showErrorDialog('매칭 초기화에 실패했습니다.\n다시 시도해 주세요.');
      }
    }
  }
  
  /// ✅ [추가] 11초 후에도 게임이 시작되지 않으면 오프라인 모드로 전환하는 안전장치
  void _startTimeoutTimer() {
    _timeoutTimer = Timer(const Duration(seconds: 11), () {
      if (!_isNavigating && mounted) {
        debugPrint('⏰ [Timeout] 온라인 게임 시작 실패. 오프라인 모드로 전환합니다.');
        _navigateToOfflineGame();
      }
    });
  }

  void _listenToRoomChanges(String currentRoomId) {
    roomSubscription = FirebaseFirestore.instance.collection('rooms').doc(currentRoomId).snapshots().listen((snapshot) async {
      if (!snapshot.exists || snapshot.data() == null) {
        if (mounted) Navigator.of(context).pop();
        return;
      }

      final data = snapshot.data()!;
      final status = data['status'] as String;
      final players = List<String>.from(data['players'] ?? []);
      final hostIdFromFirestore = data['hostId'] as String?;

      if (mounted) {
        setState(() {
          currentPlayers = players.length;
          playerList = players;
          _hostId = hostIdFromFirestore;
          isReady = players.length >= MatchmakingService.MAX_PLAYERS;
        });
      }

      _handleRoomUpdate(status, hostIdFromFirestore ?? '', players);

    });
  }

  void _handleRoomUpdate(String status, String hostId, List<String> players) async {
    final bool isCurrentPlayerHost = hostId == playerId;

    if (status == 'started' || status == 'playing' || status == 'countdown') {
      _hostStartGameTimer?.cancel();
      _navigateToOnlineGame();
    } else if (status == 'waiting' && isCurrentPlayerHost) {
      if (players.length >= MatchmakingService.MAX_PLAYERS) {
        _hostStartGameTimer?.cancel();
        await MatchmakingService.startGame(
          roomId!,
          BoardModel.flattenBoardColors(BoardModel.generateTargetPattern()),
        );
      } else {
        if (_hostStartGameTimer == null || !_hostStartGameTimer!.isActive) {
          _startHostGameTimer(roomId!);
        }
      }
    }
  }

  void _startHostGameTimer(String roomId) {
    _hostStartGameTimer = Timer(const Duration(seconds: 10), () async {
      if (mounted) {
        await MatchmakingService.fillAISlotsIfNeeded(roomId);
        await MatchmakingService.startGame(
          roomId,
          BoardModel.flattenBoardColors(BoardModel.generateTargetPattern()),
        );
      }
    });
  }

  void _navigateToOnlineGame() {
    if (_isNavigating || !mounted) return;
    _isNavigating = true;
    _timeoutTimer?.cancel(); // ✅ 온라인 게임이 정상 시작되므로 안전장치 타이머 취소

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => ChangeNotifierProvider<OnlineGameState>(
          create: (context) => OnlineGameState(
            roomId: roomId!,
            playerId: playerId!,
            hostId: _hostId!,
            matchmakingService: MatchmakingService(),
          ),
          child: OnlineGameContainer(
            roomId: roomId!,
            playerId: playerId!,
          ),
        ),
      ),
    );
  }
  
  /// ✅ [추가] 오프라인 게임으로 전환하는 함수
  void _navigateToOfflineGame() {
    if (_isNavigating || !mounted) return;
    _isNavigating = true;
    
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => const CountdownScreen(difficulty: 'normal'),
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('오류'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerList() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: MatchmakingService.MAX_PLAYERS,
      itemBuilder: (context, index) {
        if (index < playerList.length) {
          final pId = playerList[index];
          final isMe = pId == playerId;
          final isHost = pId == _hostId;

          return Card(
            // ✅ '나'의 슬롯을 시각적으로 강조
            color: isMe ? Colors.blue.shade50 : null,
            shape: isMe
                ? RoundedRectangleBorder(
                    side: BorderSide(color: Colors.blue.shade300, width: 2),
                    borderRadius: BorderRadius.circular(8),
                  )
                : null,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: ListTile(
              leading: Icon(Icons.person, color: Colors.blue.shade400),
              // ✅ 플레이어 ID 대신 일반 텍스트 표시
              title: Text('Player ${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isMe)
                    const Text('(나)', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                  if (isHost)
                    Padding(
                      padding: EdgeInsets.only(left: isMe ? 8.0 : 0),
                      child: const Text('(방장)'),
                    ),
                ],
              ),
            ),
          );
        } else {
          // 빈 슬롯 표시
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            color: Colors.grey.shade100,
            child: const ListTile(
              leading: Icon(Icons.person_add, color: Colors.grey),
              title: Text('Waiting Players...'),
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('온라인 매칭 대기 중'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: !_isInitialized
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 20),
                    Text('매칭 초기화 중...', style: TextStyle(fontSize: 18)),
                  ],
                ),
              )
            : Column(
                children: [
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: isReady ? Colors.blue.shade50 : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isReady ? Colors.blue.shade200 : Colors.grey.shade300,
                      ),
                    ),
                    child: Column(
                      children: [
                        if (isReady)
                          Icon(
                            Icons.check_circle_outline,
                            size: 48,
                            color: Colors.blue,
                          )
                        else
                          QrImageView(
                            data: 'http://qubik-run.web.app',
                            version: QrVersions.auto,
                            size: 85.0,
                          ),
                        const SizedBox(height: 8),
                        Text(
                          isReady ? '매칭 완료' : '플레이어 대기 중',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isReady
                              ? '잠시 후 게임이 시작됩니다!'
                              : '$currentPlayers/${MatchmakingService.MAX_PLAYERS}명 참여',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  Expanded(
                    child: SingleChildScrollView(
                      child: _buildPlayerList(),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
