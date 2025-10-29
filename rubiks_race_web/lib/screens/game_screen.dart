// === lib/screens/game_screen.dart ===
// 오프라인 플레이 전용 (플레이어 1명 vs AI 4명)
// 온라인 플레이는 별도 online_game_screen.dart에서 구현 예정

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../models/game_state.dart';
import '../widgets/board_widget.dart';
import '../widgets/pattern_widget.dart';
import '../services/ai_controller.dart';
import 'result_screen.dart';
import '../services/bgm_service.dart';

class GameScreen extends StatefulWidget {
  final String difficulty;
  const GameScreen({super.key, required this.difficulty});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late GameState gameState;
  late List<AIController> aiControllers;
  bool _navigated = false;
  bool _showingEndSequence = false;
  bool _showWinnerHighlight = false;  // 추가: 승리자 강조 표시 상태

  late Stopwatch _stopwatch;
  late Timer _timer;
  double _elapsedSeconds = 0.0;

  // 게임 종료 애니메이션 관련
  late AnimationController _celebrationController;
  late Animation<double> _celebrationAnimation;
  bool _showCelebration = false;
  String _celebrationMessage = '';

  @override
  void initState() {
    super.initState();
    gameState = GameState(widget.difficulty);
    _initializeAIControllers();
    _startTimer();
    _initializeAnimations();

    //bgm 자동 재생
    QubikBGMService.instance.initialize();
    QubikBGMService.instance.play(); // 자동 재생
  }

  void _initializeAnimations() {
    _celebrationController = AnimationController(
      duration: const Duration(milliseconds: 800),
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
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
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

  void _initializeAIControllers() {
    // 오프라인 모드: 항상 4개의 AI 컨트롤러 생성
    aiControllers = List.generate(4, (index) {
      final controller = AIController(gameState, index);
      controller.start(widget.difficulty);
      return controller;
    });
    
    debugPrint('AI Controllers initialized: ${aiControllers.length}');
  }

  @override
  void dispose() {
    // 모든 AI 컨트롤러 정리
    for (final controller in aiControllers) {
      controller.stop();
    }
    _stopTimer();
    _celebrationController.dispose();

    //bgm 종료
    QubikBGMService.instance.stop();
    
    super.dispose();
  }

  // 게임 종료 처리 - 단계적 시각적 피드백
  void _handleGameEnd(GameState state) {
    if (state.gameOver && !_navigated && !_showingEndSequence) {
      _showingEndSequence = true;
      _stopTimer();
      
      // AI 컨트롤러들 정지
      for (final controller in aiControllers) {
        controller.stop();
      }
      
      // build가 완료된 후 실행되도록 스케줄링
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _playEndSequence(state);
        }
      });
    }
  }

  void _playEndSequence(GameState state) async {
    // 1단계: 승리자 확인 및 메시지 설정
    if (state.winner == 'player') {
      _celebrationMessage = '🎉 축하합니다!\n당신이 승리했습니다!';
    } else {
      _celebrationMessage = '🤖 AI ${state.winnerIndex + 1}이 승리했습니다!';
    }
    
    // 2단계: 승리자 보드 강조 표시 (새로 추가)
    if (mounted) {
      setState(() {
        _showWinnerHighlight = true;
      });
    }
    
    // 3단계: 1초 후 승리 축하 오버레이 표시 (기존 코드 수정)
    await Future.delayed(const Duration(milliseconds: 1000));
    
    if (mounted) {
      setState(() {
        _showCelebration = true;
      });
      
      _celebrationController.forward();
    }
    
    // 4단계: 1.5초 후 결과 화면으로 전환
    await Future.delayed(const Duration(milliseconds: 1500));
    
    if (mounted) {
      _navigated = true;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => ResultScreen(
            winner: state.winner,
            winnerIndex: state.winnerIndex,
            difficulty: widget.difficulty,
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

  // 승리 축하 오버레이 위젯
  Widget _buildCelebrationOverlay() {
    if (!_showCelebration) return const SizedBox.shrink();
    
    return AnimatedBuilder(
      animation: _celebrationAnimation,
      builder: (context, child) {
        return Container(
          color: Colors.black.withValues(alpha : 0.3 * _celebrationAnimation.value),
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
                      color: Colors.black.withValues(alpha : 0.2),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '🏁',
                      style: TextStyle(fontSize: 60),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Race Done!',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _celebrationMessage,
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
                        color: Colors.blue.withValues(alpha : 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '잠시 후 결과 화면으로 이동합니다...',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blue,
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

  // AI 보드들 위젯
   Widget _buildAISection(GameState state) {
    return Column(
      children: [
        const Text(
          '🤖 AI 플레이어들',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 120,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(4, (index) {
              final progress = state.getAIProgresses()[index];
              final isWinner = state.winner == 'computer' && state.winnerIndex == index;
              
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: Column(
                    children: [
                      Text(
                        'AI ${index + 1}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: isWinner ? Colors.red : Colors.grey,
                              width: isWinner ? 3 : 1,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: isWinner && _showWinnerHighlight ? [  // 수정: _showingEndSequence → _showWinnerHighlight
                              BoxShadow(
                                color: Colors.red.withValues(alpha: 0.5),  // 더 강한 강조 효과
                                blurRadius: 12,
                                spreadRadius: 4,
                              ),
                            ] : null,
                          ),
                          child: BoardWidget(
                            boardData: state.aiBoards[index].board,
                            emptyPosition: state.aiBoards[index].empty,
                            onTileTap: (r, c) {}, // AI 보드는 클릭 불가
                            isAI: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      // AI 진행률 바
                      Container(
                        width: double.infinity,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: progress,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.blue,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  // 목표 패턴 위젯
  Widget _buildTargetPattern(GameState state) {
    return Column(
      children: [
        const Text(
          '🎯 목표 패턴',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Transform.scale(
          scale: 0.5,
          child: PatternWidget(
            pattern: state.targetPattern.map(
              (row) => row.map((color) => color ?? Colors.transparent).toList(),
            ).toList(),
          ),
        ),
      ],
    );
  }

  // 플레이어 보드 위젯
  Widget _buildPlayerBoard(GameState state) {
    final isPlayerWinner = state.winner == 'player';
    
    return Column(
      children: [
        const Text(
          '👤 당신의 보드',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            border: Border.all(
              color: isPlayerWinner ? Colors.green : Colors.blue,
              width: isPlayerWinner ? 3 : 2,
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: isPlayerWinner && _showWinnerHighlight ? [  // 수정: _showingEndSequence → _showWinnerHighlight
              BoxShadow(
                color: Colors.green.withValues(alpha: 0.5),  // 더 강한 강조 효과
                blurRadius: 15,
                spreadRadius: 5,
              ),
            ] : null,
          ),
          padding: const EdgeInsets.all(8),
          child: Stack(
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
    );
  }

  // 플레이어 진행률 위젯
  Widget _buildPlayerProgress(GameState state) {
    return Container(
      width: double.infinity,
      height: 8,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: state.getPlayerProgress(),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.green,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<GameState>.value(
      value: gameState,
      child: Consumer<GameState>(
        builder: (context, state, _) {
          // 게임 종료 시 단계적 종료 처리
          _handleGameEnd(state);

          return Scaffold(
            appBar: AppBar(
              title: const Text('가장 빠를 수 있을까?'),
              backgroundColor: Colors.blue[100],
            ),
            body: Stack(
              children: [
                // 메인 게임 화면
                SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        // AI 보드들
                        _buildAISection(state),
                        
                        const SizedBox(height: 10),
                        
                        // 목표 패턴
                        _buildTargetPattern(state),
                        
                        const SizedBox(height: 10),
                        
                        // 플레이어 보드
                        _buildPlayerBoard(state),
                        
                        const SizedBox(height: 10),
                        
                        // 플레이어 진행률
                        _buildPlayerProgress(state),
                        
                        const SizedBox(height: 40),
                      ],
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
    final paint = Paint()
      ..color = Colors.blue.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;

    // 5x5 그리드에서 가운데 3x3 영역 계산
    const double spacing = 2.0;
    double tileSize = (size.width - (spacing * 4)) / 5; // 5x5 그리드
    
    // 가운데 3x3 영역 시작 위치 (1,1부터 시작)
    double startX = (tileSize + spacing) * 1;
    double startY = (tileSize + spacing) * 1;
    
    // 3x3 영역 크기
    double regionWidth = (tileSize * 3) + (spacing * 2);
    double regionHeight = (tileSize * 3) + (spacing * 2);
    
    // 강조 사각형 그리기
    Rect centerRect = Rect.fromLTWH(
      startX - 2, 
      startY - 2, 
      regionWidth + 4, 
      regionHeight + 4
    );
    
    // 여러 겹으로 그려서 부드러운 효과
    for (int i = 0; i < 3; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            centerRect.left + (i * 0.5), 
            centerRect.top + (i * 0.5), 
            centerRect.width - (i * 1.0), 
            centerRect.height - (i * 1.0)
          ), 
          const Radius.circular(8)
        ),
        paint..color = Colors.blue.withValues(alpha: 0.6 - (i * 0.1)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}