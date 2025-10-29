// === lib/screens/timeattack_game_screen.dart ===
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../models/game_state.dart';
import '../widgets/board_widget.dart';
import '../widgets/pattern_widget.dart';
import 'timeattack_result_screen.dart';
import '../services/bgm_service.dart';

class TimeAttackGameScreen extends StatefulWidget {
  const TimeAttackGameScreen({super.key});

  @override
  State<TimeAttackGameScreen> createState() => _TimeAttackGameScreenState();
}


class _TimeAttackGameScreenState extends State<TimeAttackGameScreen> with TickerProviderStateMixin {
  late GameState gameState;
  bool _navigated = false;
  bool _showingEndSequence = false;

  late Stopwatch _stopwatch;
  late Timer _timer;
  double _elapsedSeconds = 0.0;

  late AnimationController _celebrationController;
  late Animation<double> _celebrationAnimation;
  bool _showCelebration = false;

  @override
  void initState() {
    super.initState();
    gameState = GameState('normal');
    _startTimer();
    _initializeAnimations();

    //bgm 자동 재생
    QubikBGMService.instance.initialize();
    QubikBGMService.instance.play(); // 자동 재생
  }

  void _initializeAnimations() {
    _celebrationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _celebrationAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _celebrationController,
      curve: Curves.elasticOut,
    ));
  }

  void _startTimer() {
    _stopwatch = Stopwatch()..start();
    _timer = Timer.periodic(const Duration(milliseconds: 10), (_) {
      if (mounted && !_navigated) {
        setState(() {
          _elapsedSeconds = _stopwatch.elapsedMilliseconds / 1000.0;
        });
      }
    });
  }

  void _stopTimer() {
    _stopwatch.stop();
    _timer.cancel();
  }

  void _handleGameEnd(GameState state) {
    if (state.gameOver && !_navigated && !_showingEndSequence) {
      _showingEndSequence = true;
      _stopTimer();
      
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _playEndSequence();
        }
      });
    }
  }

  void _playEndSequence() async {
    setState(() {
      _showCelebration = true;
    });
    
    _celebrationController.forward();
    
    await Future.delayed(const Duration(milliseconds: 2000));
    
    if (mounted) {
      _navigated = true;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => 
              TimeAttackResultScreen(
                elapsedSeconds: _elapsedSeconds,
              ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: animation.drive(
                  Tween(begin: const Offset(0.0, 0.3), end: Offset.zero).chain(
                    CurveTween(curve: Curves.easeOutCubic),
                  ),
                ),
                child: child,
              ),
            );
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    }
  }

  @override
  void dispose() {
    _stopTimer();
    _celebrationController.dispose();
    
    //bgm 종료
    QubikBGMService.instance.stop();

    super.dispose();
  }

  String _formatTime(double seconds) {
    final minutes = (seconds / 60).floor();
    final remainingSeconds = (seconds % 60);
    
    if (minutes > 0) {
      return '$minutes:${remainingSeconds.toStringAsFixed(2).padLeft(5, '0')}';
    } else {
      return '${remainingSeconds.toStringAsFixed(2)}s';
    }
  }

  Widget _buildTimer(double screenHeight) {
    final double titleFontSize = screenHeight * 0.022;
    final double timeFontSize = screenHeight * 0.045;
    final double iconSize = screenHeight * 0.03;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.blue.shade600,
            Colors.blue.shade800,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.timer, color: Colors.white, size: iconSize),
              const SizedBox(width: 8),
              Text(
                '⚡ Time Attack',
                style: TextStyle(
                  fontSize: titleFontSize,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _formatTime(_elapsedSeconds),
            style: TextStyle(
              fontSize: timeFontSize,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetPattern(GameState state, double size) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.flag, color: Colors.orange, size: 24),
              SizedBox(width: 8),
              Text('목표 패턴', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: size * 0.6,
            height: size * 0.6,
            child: PatternWidget(
              pattern: state.targetPattern,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerBoard(GameState state, double size) {
    final progress = state.getPlayerProgress();
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: progress == 1.0 ? Colors.green : Colors.blue,
          width: progress == 1.0 ? 3 : 2,
        ),
        boxShadow: [
      
          BoxShadow(
            color: (progress == 1.0 ? Colors.green : Colors.blue).withValues(alpha : 0.2),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center, // ✅ 세로 중앙 정렬
     
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.person, color: Colors.blue, size: 24),
              SizedBox(width: 8),
              Text('나의 보드', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
    
            ],
          ),
          const SizedBox(height: 12),
          
          // 진행률 바
          Container(
            width: double.infinity,
            height: 8,
            
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.green.shade400, Colors.green.shade600],
                  ),
                  borderRadius: BorderRadius.circular(4),
    
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 8),
          
          Text(
          
            '진행률: ${(progress * 100).toStringAsFixed(1)}%',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          
     
          const SizedBox(height: 16),
          
          // 실제 보드
          SizedBox(
            width: size,
            height: size,
            child: Stack(
              // ✅ [수정] Stack의 자식들을 중앙 정렬합니다.
              alignment: Alignment.center,
              children: [
       
                BoardWidget(
                  boardData: state.playerBoard.board,
                  emptyPosition: state.playerBoard.empty,
                  onTileTap: (r, c) {
                    if (!state.gameOver) {
          
                      state.movePlayerTile(r, c);
                    }
                  },
                  isAI: false,
                ),
                // 가운데 3x3 영역 강조 오버레이
                Positioned.fill(
          
                  child: IgnorePointer(
                    child: Container(
                      margin: const EdgeInsets.all(5), // BoardWidget의 padding과 맞춤
                      child: CustomPaint(
                   
                        painter: CenterHighlightPainter(),
                      ),
                    ),
                  ),
                ),
              ],
    
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCelebrationOverlay() {
    if (!_showCelebration) return const SizedBox.shrink();
    
    return AnimatedBuilder(
      animation: _celebrationAnimation,
      builder: (context, child) {
        return Container(
          color: Colors.black.withValues(alpha: 0.4 * _celebrationAnimation.value),
          child: Center(
            child: Transform.scale(
              scale: _celebrationAnimation.value,
              child: Container(
                margin: const EdgeInsets.all(40),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '🎉',
                      style: TextStyle(fontSize: 60),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '완성!',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${_formatTime(_elapsedSeconds)}에 완성했습니다!',
                      style: const TextStyle(
                        fontSize: 18,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '잠시 후 결과 화면으로 이동합니다...',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.green,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final patternWidgetSize = screenSize.height * 0.15;
    final playerBoardSize = screenSize.height * 0.40;

    return ChangeNotifierProvider<GameState>.value(
      value: gameState,
      child: Consumer<GameState>(
        builder: (context, state, _) {
          _handleGameEnd(state);

          return Scaffold(
            appBar: AppBar(
              title: const Text('⚡ Time Attack'),
              backgroundColor: Colors.blue.shade100,
              elevation: 0,
            ),
            body: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.blue.shade50,
                        Colors.white,
                      ],
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          // 타이머
                          _buildTimer(screenSize.height),
                          
                          const SizedBox(height: 20),
                          
                          // 목표 패턴
                          _buildTargetPattern(state, patternWidgetSize),
                          
                          const SizedBox(height: 20),
                          
                          // 플레이어 보드
                          _buildPlayerBoard(state, playerBoardSize),
                          
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
                
                // 승리 축하 오버레이
                _buildCelebrationOverlay(),
              ],
            ),
          );
        },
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
          ..color = Colors.blue.withValues(alpha : currentOpacity)
          ..strokeWidth = currentStrokeWidth,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
