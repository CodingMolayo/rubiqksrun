// === lib/screens/online_countdown_screen.dart ===

import 'package:flutter/material.dart';
import 'dart:async';
//import 'package:provider/provider.dart';
//import '../models/online_game_state.dart';
//import 'online_game_screen.dart';
import '../models/board_model.dart'; // 목표 패턴 생성을 위해 추가
import '../services/bgm_service.dart';

class OnlineCountdownScreen extends StatefulWidget {
  final String roomId;
  final String playerId;

  const OnlineCountdownScreen({
    super.key,
    required this.roomId,
    required this.playerId,
  });

  @override
  State<OnlineCountdownScreen> createState() => _OnlineCountdownScreenState();
}

class _OnlineCountdownScreenState extends State<OnlineCountdownScreen>
    with TickerProviderStateMixin {
  int _count = 3;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  // 스크램블 효과를 위한 변수들
  Timer? _scrambleTimer;
  List<List<Color?>> _scramblePattern = List.generate(3, (_) => List.generate(3, (_) => Colors.grey[800]));

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startScrambleEffect(); // 스크램블 효과 시작
    _startCountdownAnimation();

    _startCountdown();
  }
  
  void _startCountdown() async {
    for (int i = 3; i > 0; i--) {
      setState(() => _count = i);
      QubikSFXService.playCountdownBeep(); // 띠-
      await Future.delayed(const Duration(seconds: 1));
    }
    
    QubikSFXService.playCountdownFinal(); // 띠-! (시작 소리)
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.2).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
  }

  void _startCountdownAnimation() {
    _animationController.forward(from: 0.0); // 애니메이션 시작
    _animationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (_count > 1) {
          setState(() {
            _count--;
          });
          _animationController.forward(from: 0.0); // 다음 숫자 애니메이션 반복
        }
      }
    });
  }

  // 3x3 그리드 색상을 빠르게 변경하는 스크램블 효과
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

  @override
  void dispose() {
    _scrambleTimer?.cancel(); // dispose 시 타이머 반드시 취소
    _animationController.dispose(); // 애니메이션 컨트롤러도 dispose
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A202C),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildCountdownNumber(), // 카운트다운 숫자 위젯
            const SizedBox(height: 30),
            _buildScrambleGrid(), // 스크램블 그리드 추가
            const SizedBox(height: 30),
            const Text('화면을 흔들어 큐브를 섞으세요', style: TextStyle(fontSize: 24, color: Colors.white70)),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.blue.shade600,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('1 vs 4 온라인 대전', style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountdownNumber() {
    Color countColor = [const Color.fromARGB(255, 255, 255, 255), const Color.fromARGB(255, 255, 255, 255), const Color.fromARGB(255, 255, 255, 255)][_count - 1];
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) => Transform.scale(
        scale: _scaleAnimation.value,
        child: Opacity(
          opacity: _opacityAnimation.value,
          child: SizedBox(
            width: 50,
            height: 50,
            child: Center(
              child: Text('$_count', style: TextStyle(fontSize: 40, color: countColor, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      ),
    );
  }

  // 스크램블 효과를 보여주는 3x3 그리드 위젯
  Widget _buildScrambleGrid() {
    return Center(
      child: Container(
        width: 120,
        height: 120,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha : 0.3),
          borderRadius: BorderRadius.circular(8),
        ),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 3,
            mainAxisSpacing: 3,
          ),
          itemCount: 9,
          itemBuilder: (context, index) {
            int row = index ~/ 3;
            int col = index % 3;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 50),
              decoration: BoxDecoration(
                color: _scramblePattern[row][col],
                borderRadius: BorderRadius.circular(3),
              ),
            );
          },
        ),
      ),
    );
  }
}