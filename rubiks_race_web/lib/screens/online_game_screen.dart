// === lib/screens/online_game_screen.dart ===

import 'dart:async'; // ✅ Timer 사용을 위해 추가
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/online_game_state.dart';
import '../services/online_opponent_controller.dart';
import '../widgets/board_widget.dart';
import '../widgets/pattern_widget.dart';
import 'online_result_screen.dart';
import '../services/bgm_service.dart';

class OnlineGameScreen extends StatefulWidget {
  final String roomId;
  final String playerId;
  
  const OnlineGameScreen({
    super.key,
    required this.roomId,
    required this.playerId,
  });
  
  @override
  State<OnlineGameScreen> createState() => _OnlineGameScreenState();
}

class _OnlineGameScreenState extends State<OnlineGameScreen>
    with TickerProviderStateMixin { // ✅ 애니메이션을 위해 추가
  OnlineOpponentController? _opponentController;
  
  // ✅ UX 개선을 위한 상태 변수들
  bool _showGameOverAnimation = false;
  Timer? _resultNavigationTimer;
  int _countdownSeconds = 5;
  AnimationController? _gameOverAnimationController;
  Animation<double>? _scaleAnimation;

  @override
  void initState() {
    super.initState();

    //bgm 자동 재생
    QubikBGMService.instance.initialize();
    QubikBGMService.instance.play(); // 자동 재생
    
    // ✅ 애니메이션 컨트롤러 초기화
    _gameOverAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _gameOverAnimationController!,
      curve: Curves.elasticOut,
    ));
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final gameState = Provider.of<OnlineGameState>(context, listen: false);
      
      gameState.addListener(_onGameStateChanged);

      _opponentController = OnlineOpponentController(
        gameState: gameState,
        myPlayerId: widget.playerId,
        roomId: widget.roomId,
        hostId: gameState.hostId,
      );
    });
  }

  void _onGameStateChanged() {
    if (!mounted) return;
    final gameState = Provider.of<OnlineGameState>(context, listen: false);
    
    // ✅ 게임이 끝났을 때 UX 개선된 처리
    if (gameState.gameOver && gameState.winnerId != null && !_showGameOverAnimation) {
      _startGameOverSequence(gameState);
    }
  }

  // ✅ 게임 종료 시퀀스 시작
  void _startGameOverSequence(OnlineGameState gameState) {
    setState(() {
      _showGameOverAnimation = true;
    });
    
    // 애니메이션 시작
    _gameOverAnimationController?.forward();

    // 카운트다운 시작
    _startCountdown(gameState);
  }

  // ✅ 카운트다운 타이머
  void _startCountdown(OnlineGameState gameState) {
    _resultNavigationTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        setState(() {
          _countdownSeconds--;
        });

    
        if (_countdownSeconds <= 0) {
          timer.cancel();
          _navigateToResultScreen(gameState);
        }
      },
    );
  }

  // ✅ 결과 화면으로 이동 (Safari 호환성 개선)
  void _navigateToResultScreen(OnlineGameState gameState) {
    if (!mounted) return;
    
    try {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OnlineResultScreen(
            winnerId: gameState.winnerId!,
            winnerNickname: gameState.playerNames[gameState.winnerId!] ?? '알 수 없음',
            currentPlayerId: widget.playerId, // ✅ 생성자에서 직접 전달
          ),
      
        ),
      );
    } catch (e) {
      debugPrint('❌ [OnlineGameScreen] 결과 화면 이동 실패: $e');
      
      // 에러 발생시에도 기본 방식으로 이동 시도
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OnlineResultScreen(
            winnerId: gameState.winnerId!,
            winnerNickname: gameState.playerNames[gameState.winnerId!] ?? '알 수 없음',
          ),
          settings: RouteSettings(arguments: widget.playerId),
       
        ),
      );
    }
  }

  // ✅ 즉시 결과 화면으로 이동 (사용자가 버튼 클릭시)
  void _skipToResult() {
    _resultNavigationTimer?.cancel();
    final gameState = Provider.of<OnlineGameState>(context, listen: false);
    _navigateToResultScreen(gameState);
  }

  @override
  void dispose() {
    _resultNavigationTimer?.cancel(); // ✅ 타이머 정리
    _gameOverAnimationController?.dispose(); // ✅ 애니메이션 컨트롤러 정리
    _opponentController?.dispose();
    
    try {
      final gameState = Provider.of<OnlineGameState>(context, listen: false);
      gameState.removeListener(_onGameStateChanged);
    } catch (e) {
      debugPrint("Error removing listener: $e");
    }
    //bgm 종료
    QubikBGMService.instance.stop();
    
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gameState = Provider.of<OnlineGameState>(context);
    final screenSize = MediaQuery.of(context).size;
    
    final double opponentBoardSize = screenSize.height * 0.10;
    final double patternWidgetSize = screenSize.height * 0.15;
    final double playerBoardSize = screenSize.height * 0.40;

    return Scaffold(
      appBar: AppBar(
        title: const Text("온라인 대전"),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Stack( // ✅ Stack으로 변경하여 게임 오버 오버레이 추가
          children: [
            // ✅ 기본 게임 화면
        
            Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 10),
    
                    const Text(
                      '👥 상대 보드들',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
             
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: gameState.opponentBoards.entries.map((entry) {
                        
                        final board = entry.value;
                        final name = gameState.playerNames[entry.key] ?? "???";
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            children: [
             
                              Text(name, style: const TextStyle(fontSize: 12)),
                              SizedBox(
                                width: opponentBoardSize,
                
                                height: opponentBoardSize,
                                child: BoardWidget(
                                  boardData: board.board,
               
                                  emptyPosition: board.empty,
                                  onTileTap: (r, c) {},
                                  isAI: entry.key.startsWith('ai_player_'),
        
                                ),
                              ),
                            ],
                  
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      '💡 목표 패턴',
             
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: patternWidgetSize,
  
                      height: patternWidgetSize,
                      child: PatternWidget(pattern: gameState.targetPattern),
                    ),
                    const SizedBox(height: 20),
             
                    Text(
                      '🎮 ${gameState.playerNames[gameState.playerId] ?? '당신'}의 보드',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    
                    const SizedBox(height: 10),
                    SizedBox(
                      width: playerBoardSize,
                      height: playerBoardSize,
                      child: Stack(
                        // ✅ [수정] Stack의 자식들을 중앙 정렬합니다.
                        alignment: Alignment.center,
                        children: [
                          BoardWidget(
                            boardData: gameState.playerBoard.board,
                            emptyPosition: gameState.playerBoard.empty,
                            onTileTap: gameState.gameOver ? (r, c) {} : (r, c) {
                              gameState.movePlayerTile(r, c);
                            },
                            isAI: false,
                          ),
                          // 가운데 3x3 영역 강조 오버레이
              
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Container(
                            
                                margin: const EdgeInsets.all(5),
                                child: CustomPaint(
                                  painter: CenterHighlightPainter(),
                          
                                ),
                              ),
                            ),
                          ),
          
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
    
                ),
              ),
            ),
            
            // ✅ 게임 종료 오버레이 (UX 개선)
            if (_showGameOverAnimation && gameState.gameOver)
              Container(
   
                width: double.infinity,
                height: double.infinity,
                color: Colors.black.withValues(alpha : 0.8), // 반투명 배경
                child: Center(
                  child: ScaleTransition(
            
                    scale: _scaleAnimation!,
                    child: Container(
                      margin: const EdgeInsets.all(40),
                      padding: const EdgeInsets.all(30),
                      
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                        
                          BoxShadow(
                            color: Colors.black.withValues(alpha : 0.3),
                            blurRadius: 10,
                            spreadRadius: 5,
          
                          ),
                        ],
                      ),
                      child: Column(
               
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 승리자 표시
                          Icon(
           
                            gameState.winnerId == widget.playerId 
                                ? Icons.emoji_events 
                                : Icons.celebration,
                            size: 64,
                            color: gameState.winnerId == widget.playerId 
     
                                ? Colors.amber 
                                : Colors.orange,
                          ),
                          const SizedBox(height: 20),
            
                          Text(
                            gameState.winnerId == widget.playerId
                              
                                ? '🎉 축하합니다! 1등입니다! 🎉'
                                : '🏁 게임 종료!',
                            style: const TextStyle(
                             
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
        
                            textAlign: TextAlign.center,
                          ),
                          
                          const 
                          SizedBox(height: 10),
                          
                          Text(
                            gameState.winnerId != widget.playerId
                 
                                ? '${gameState.playerNames[gameState.winnerId!] ?? "누군가"}님이 1등을 차지했습니다!'
                                : '정말 대단해요!',
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.black54,
   
                            ),
                            textAlign: TextAlign.center,
                          ),
                    
                          const SizedBox(height: 30),
                          
                          // 카운트다운 표시
            
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                         
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
      
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
               
                            child: Text(
                              '$_countdownSeconds초 후 결과 화면으로 이동합니다',
                              style: TextStyle(
                     
                                fontSize: 16,
                                color: Colors.blue.shade700,
                                fontWeight: FontWeight.w500,
                      
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
       
                          const SizedBox(height: 20),
                          
                          // 즉시 이동 버튼
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
              
                              onPressed: _skipToResult,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                   
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                  
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                     
                              child: const Text(
                                '결과 확인하기',
                                style: TextStyle(
                       
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                     
                              ),
                            ),
                          ),
                        ],
             
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
     
      ),
    );
  }
}

// 가운데 3x3 영역을 강조하는 CustomPainter
class CenterHighlightPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 테두리 강조 효과를 위한 페인트 설정
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0; // 강조 선의 두께

    // BoardWidget의 타일 간격 (BoardWidget 내부의 tileSpacing과 동일해야 함)
    const double tileSpacing = 2.0;

    // 5x5 그리드의 한 타일 실제 크기 계산
    // 전체 보드 크기에서 (간격 * 4)를 빼고 5로 나누면 한 타일의 가로/세로 길이
    final double actualTileSize = (size.width - (tileSpacing * 4)) / 5;

    // 강조할 3x3 영역의 시작 타일 인덱스: (1, 1)
    // 시작 타일의 좌상단 좌표 계산
    final double startX = tileSpacing + actualTileSize; // 1번째 타일 시작 X
    final double startY = tileSpacing + actualTileSize; // 1번째 타일 시작 Y

    // 강조할 3x3 영역의 전체 너비와 높이 계산
    // (타일 3개 크기 + 타일 사이 간격 2개)
    final double regionWidth = (actualTileSize * 3) + (tileSpacing * 2);
    final double regionHeight = (actualTileSize * 3) + (tileSpacing * 2);

    // 강조할 사각형의 정확한 위치와 크기 정의
    final Rect centerRect = Rect.fromLTWH(
      startX, // 1번째 타일의 좌상단 X
      startY, // 1번째 타일의 좌상단 Y
      regionWidth,
      regionHeight,
    );

    // 여러 겹으로 그려서 부드러운 빛나는 효과 구현
    for (int i = 0; i < 3; i++) {
      final double currentOpacity = 0.8 - (i * 0.2); // 점점 흐려지도록
      final double currentStrokeWidth = paint.strokeWidth + (i * 1.0); // 점점 두꺼워지도록

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          // 사각형을 약간 확장하여 바깥쪽으로 퍼지는 효과
          Rect.fromLTWH(
            centerRect.left - (i * 0.5),
            centerRect.top - (i * 0.5),
            centerRect.width + (i * 1.0),
            centerRect.height + (i * 1.0),
          ),
          const Radius.circular(8), // 모서리 둥글게
        ),
        paint
          ..color = Colors.blue.withOpacity(currentOpacity)
          ..strokeWidth = currentStrokeWidth,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
