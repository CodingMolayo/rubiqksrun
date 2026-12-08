// === lib/screens/timeattack_countdown_screen.dart ===

import 'package:flutter/material.dart';
import 'dart:async';
import 'timeattack_game_screen.dart';
import '../models/board_model.dart'; // ✅ 목표 패턴 생성을 위해 추가
import '../services/bgm_service.dart';

class TimeAttackCountdownScreen extends StatefulWidget {
  // ✅ [삭제] difficulty 인자 제거
  const TimeAttackCountdownScreen({super.key});

  @override
  State<TimeAttackCountdownScreen> createState() => _TimeAttackCountdownScreenState();
}

class _TimeAttackCountdownScreenState extends State<TimeAttackCountdownScreen> with TickerProviderStateMixin {
  int _count = 3;
  late AnimationController _countdownController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  // ✅ [추가] 스크램블 효과를 위한 변수
  Timer? _scrambleTimer;
  List<List<Color?>> _scramblePattern = List.generate(3, (_) => List.generate(3, (_) => Colors.grey[800]));

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startScrambleEffect(); // ✅ 스크램블 효과 시작
    _startCountdown();
    
  }

  void _initializeAnimations() {
    _countdownController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.2).animate(
      CurvedAnimation(parent: _countdownController, curve: Curves.elasticOut),
    );
    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _countdownController, curve: Curves.easeIn),
    );
  }

  // ✅ [추가] 3x3 그리드 색상을 빠르게 변경하는 스크램블 효과
  void _startScrambleEffect() {
    _scrambleTimer = Timer.periodic(const Duration(milliseconds: 70), (timer) {
      if (mounted) {
        setState(() {
          // BoardModel의 목표 패턴 생성 로직을 재활용하여 무작위 패턴 생성
          _scramblePattern = BoardModel.generateTargetPattern();
        });
      }
    });
  }

  void _startCountdown() {
    _countdownController.forward(from: 0.0);
    QubikSFXService.playCountdownBeep(); // 띠-
    //await Future.delayed(const Duration(seconds: 1));

    Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_count == 1) {
        timer.cancel();
        //_scrambleTimer?.cancel(); // ✅ 게임 시작 전 스크램블 효과 중지
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                // ✅ [수정] difficulty 인자 제거
                pageBuilder: (context, animation, secondaryAnimation) => const TimeAttackGameScreen(),
                transitionsBuilder: (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
                transitionDuration: const Duration(milliseconds: 600),
              ),
            );
          }
        });
        QubikSFXService.playCountdownFinal(); // 띠-! (시작 소리)
      } else {
        setState(() => _count--);
        _countdownController.forward(from: 0.0);
        QubikSFXService.playCountdownBeep(); // 띠-
      }

      
    });
  }

  @override
  void dispose() {
    _countdownController.dispose();
    _scrambleTimer?.cancel(); // ✅ dispose 시 타이머 반드시 취소
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A202C), // 어두운 배경색
      body: SafeArea(
        child: Column(
          children: [
            // ✅ 1. 화면 상단: 숫자 카운트다운
            Expanded(
              flex: 2,
              child: Center(child: _buildCountdownNumber()),
            ),
            
            // ✅ 2. 화면 중간: 스크램블 3x3 그리드
            Expanded(
              flex: 3,
              child: _buildScrambleGrid(),
            ),

            // ✅ 3. 화면 하단: 안내 문구
            Expanded(
              flex: 1,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha : 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '화면을 흔들어 큐브를 섞으세요',
                    style: TextStyle(fontSize: 16, color: Colors.white70),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountdownNumber() {
    final countColors = [
      const Color(0xFFE53E3E), // 3 - 빨강
      const Color(0xFFD69E2E), // 2 - 노랑  
      const Color(0xFF38A169), // 1 - 초록
    ];
    
    final color = countColors[_count - 1];
    
    return AnimatedBuilder(
      animation: _countdownController,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Opacity(
            opacity: _opacityAnimation.value,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.2),
                border: Border.all(
                  color: color,
                  width: 4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  '$_count',
                  style: TextStyle(
                    fontSize: 60,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ✅ [추가] 스크램블 효과를 보여주는 3x3 그리드 위젯
  Widget _buildScrambleGrid() {
    return Center(
      child: Container(
        width: 150,
        height: 150,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha : 0.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 4,
            mainAxisSpacing: 4,
          ),
          itemCount: 9,
          itemBuilder: (context, index) {
            int row = index ~/ 3;
            int col = index % 3;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 50),
              decoration: BoxDecoration(
                color: _scramblePattern[row][col],
                borderRadius: BorderRadius.circular(4),
              ),
            );
          },
        ),
      ),
    );
  }
}