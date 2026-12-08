// === lib/screens/countdown_screen.dart ===
import 'package:flutter/material.dart';
import 'dart:async';
import 'game_screen.dart';
import '../models/board_model.dart'; // 목표 패턴 생성을 위해 추가
import '../services/bgm_service.dart';

class CountdownScreen extends StatefulWidget {
  final String difficulty;
  const CountdownScreen({super.key, required this.difficulty});

  @override
  State<CountdownScreen> createState() => _CountdownScreenState();
}

class _CountdownScreenState extends State<CountdownScreen> {
  int _count = 3;

  // 스크램블 효과를 위한 변수들
  Timer? _scrambleTimer;
  List<List<Color?>> _scramblePattern = List.generate(3, (_) => List.generate(3, (_) => Colors.grey[800]));

  @override
  void initState() {
    super.initState();
    _startScrambleEffect(); // 스크램블 효과 시작
    QubikSFXService.playCountdownBeep(); // 띠-
    Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_count == 1) {
        timer.cancel();
        _scrambleTimer?.cancel(); // 게임 시작 전 스크램블 효과 중지
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => GameScreen(difficulty: widget.difficulty),
          ),
        );
        QubikSFXService.playCountdownFinal(); // 띠-! (시작 소리)
      } else {
        setState(() => _count--);
        QubikSFXService.playCountdownBeep(); // 띠-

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
    super.dispose();
  }

  // 스크램블 효과를 보여주는 3x3 그리드 위젯
  Widget _buildScrambleGrid() {
    return Center(
      child: Container(
        width: 120,
        height: 120,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha : 0.5),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // 화면 상단: 숫자 카운트다운
          Expanded(
            flex: 2,
            child: Center(
              child: Text(
                '$_count',
                style: const TextStyle(fontSize: 80, fontWeight: FontWeight.bold),
              ),
            ),
          ),
    
          // 화면 중간: 스크램블 3x3 그리드
          Expanded(
            flex: 2,
            child: _buildScrambleGrid(),
          ),

          // 화면 하단: 안내 문구
          Expanded(
            flex: 1,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha : 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  '화면을 흔들어 큐브를 섞으세요',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


