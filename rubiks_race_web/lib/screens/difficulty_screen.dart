// === lib/screens/difficulty_screen.dart ===
// 난이도에 따른 이모티콘 표시 추가
import 'package:flutter/material.dart';
import 'countdown_screen.dart';

class DifficultyScreen extends StatefulWidget {
  const DifficultyScreen({super.key});

  @override
  State<DifficultyScreen> createState() => _DifficultyScreenState();
}

class _DifficultyScreenState extends State<DifficultyScreen> with TickerProviderStateMixin {
  String _difficulty = 'normal';
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotationAnimation;

  // 난이도별 이모티콘과 설명 매핑
  final Map<String, Map<String, String>> _difficultyData = {
    'easy': {
      'emoji': '😊',
      'description': 'Qubik RUN이 처음이라면',
      'subtitle': '천천히 맞춰가도 충분해요'
    },
    'normal': {
      'emoji': '🙂',
      'description': 'Qubik RUN을 알겠다면!',
      'subtitle': '눈과 손이 협력할 시간이예요'
    },
    'hard': {
      'emoji': '🔥',
      'description': 'Qubik RUN에 익숙하다면!',
      'subtitle': '한 번이라도 실수하면 안될걸요? '
    },
    'extreme': {
      'emoji': '🔥🔥',
      'description': '이제 진짜 Qubik RUN!',
      'subtitle': '손이 눈보다 빨라야 한다'
    },
  };

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));
    
    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    // 초기 애니메이션 시작
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onDifficultyChanged(String newDifficulty) {
    if (_difficulty != newDifficulty) {
      setState(() => _difficulty = newDifficulty);
      // 난이도가 바뀔 때마다 애니메이션 재시작
      _animationController.reset();
      _animationController.forward();
    }
  }

  void _startGame() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CountdownScreen(difficulty: _difficulty),
      ),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return Colors.green;
      case 'normal':
        return Colors.blue;
      case 'hard':
        return Colors.orange;
      case 'extreme':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentData = _difficultyData[_difficulty]!;
    final screenHeight = MediaQuery.of(context).size.height;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('난이도 선택'),
        backgroundColor: _getDifficultyColor(_difficulty).withValues(alpha: 0.1),
        foregroundColor: _getDifficultyColor(_difficulty),
      ),
      body: Column(
        children: [
          // 상단 여백
          SizedBox(height: screenHeight * 0.08),
          
          // 이모티콘과 설명 영역
          Expanded(
            flex: 3,
            child: Center(
              child: AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _scaleAnimation.value,
                    child: Transform.rotate(
                      angle: _rotationAnimation.value * 0.1, // 미묘한 회전 효과
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // 큰 이모티콘
                          Text(
                            currentData['emoji']!,
                            style: const TextStyle(fontSize: 120),
                          ),
                          const SizedBox(height: 20),
                          
                          // 난이도 설명
                          Text(
                            currentData['description']!,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: _getDifficultyColor(_difficulty),
                            ),
                          ),
                          const SizedBox(height: 10),
                          
                          // 부제목
                          Text(
                            currentData['subtitle']!,
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          
          // 난이도 선택 버튼들
          Expanded(
            flex: 1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Wrap(
                  spacing: 8,
                  alignment: WrapAlignment.center,
                  children: ['easy', 'normal', 'hard', 'extreme'].map((diff) {
                    final isSelected = _difficulty == diff;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      child: ChoiceChip(
                        label: Text(
                          diff.toUpperCase(),
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            fontSize: isSelected ? 16 : 14,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: _getDifficultyColor(diff).withValues(alpha: 0.3),
                        backgroundColor: Colors.grey[200],
                        onSelected: (_) => _onDifficultyChanged(diff),
                        elevation: isSelected ? 4 : 1,
                        pressElevation: 8,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          
          // 시작 버튼
          Expanded(
            flex: 1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 200,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(25),
                    gradient: LinearGradient(
                      colors: [
                        _getDifficultyColor(_difficulty),
                        _getDifficultyColor(_difficulty).withValues(alpha: 0.7),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _getDifficultyColor(_difficulty).withValues(alpha: 0.3),
                        spreadRadius: 2,
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _startGame,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          currentData['emoji']!,
                          style: const TextStyle(fontSize: 13),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Race START',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // 하단 여백
          SizedBox(height: screenHeight * 0.05),
        ],
      ),
    );
  }
}