// === lib/screens/timeattack_result_screen.dart ===
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';
import 'start_screen.dart';
import 'timeattack_countdown_screen.dart';
import 'package:url_launcher/url_launcher.dart'; // ✅ URL 런처 추가

class TimeAttackResultScreen extends StatefulWidget {
  final double elapsedSeconds;

  const TimeAttackResultScreen({
    super.key,
    required this.elapsedSeconds,
  });

  @override
  State<TimeAttackResultScreen> createState() => _TimeAttackResultScreenState();
}


class _TimeAttackResultScreenState extends State<TimeAttackResultScreen> with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  double _percentile = 0.0;
  String _rankTitle = '';
  Color _rankColor = Colors.green;
  IconData _rankIcon = Icons.flag;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _calculateRanking();
    _startAnimations();
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );
  }

  void _startAnimations() {
    Future.delayed(const Duration(milliseconds: 100), () {
      _fadeController.forward();
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      _scaleController.forward();
    });
  }

  void _calculateRanking() {
    final time = widget.elapsedSeconds;

    if (time <= 20.0) { // 상위 5%
      _percentile = 95.0;
      _rankTitle = '전설급 스피드러너';
      _rankColor = Colors.amber;
      _rankIcon = Icons.emoji_events;
    } else if (time <= 35.0) { // 상위 20%
      _percentile = 80.0;
      _rankTitle = '마스터급 플레이어';
      _rankColor = Colors.grey.shade400;
      _rankIcon = Icons.workspace_premium;
    } else if (time <= 45.0) { // 상위 50%
      _percentile = 50.0;
      _rankTitle = '숙련된 플레이어';
      _rankColor = Colors.brown;
      _rankIcon = Icons.military_tech;
    } else if (time <= 50.0) { // 상위 80%
      _percentile = 20.0;
      _rankTitle = '성장하는 플레이어';
      _rankColor = Colors.blue;
      _rankIcon = Icons.trending_up;
    } else { // 그 외
      _percentile = 10.0; // 임의의 하위 값
      _rankTitle = '도전하는 플레이어';
      _rankColor = Colors.green;
      _rankIcon = Icons.flag;
    }
  }

  String _formatTime(double seconds) {
    final minutes = (seconds / 60).floor();
    final remainingSeconds = (seconds % 60);
    
    if (minutes > 0) {
      return '$minutes분 ${remainingSeconds.toStringAsFixed(2)}초';
    } else {
      return '${remainingSeconds.toStringAsFixed(2)}초';
    }
  }

  void _shareResult() {
    final timeString = _formatTime(widget.elapsedSeconds);
    final message = '''🎉 Qubik RUN Time Attack 완료!

⚡ 기록: $timeString
🏆 등급: $_rankTitle
📊 상위 ${(100 - _percentile).toStringAsFixed(1)}%

나도 도전해보자! 👉 https://qubik-run.web.app
#QubikRun #TimeAttack #퍼즐게임''';
    Share.share(message);
  }

  // ✅ 후원하기 기능 추가
  Future<void> _openDonateLink() async {
    const url = 'https://link.kakaopay.com/__/61rqDjY';
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        throw 'Could not launch $url';
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ [OnlineResultScreen] 후원 링크 열기 실패: $e');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('후원 링크를 열 수 없습니다.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF667eea),
              Color(0xFF764ba2),
            ],
          ),
        ),
        child: SafeArea(
          child: AnimatedBuilder(
            animation: _fadeAnimation,
            builder: (context, child) {
              return Opacity(
                opacity: _fadeAnimation.value,
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.of(context).size.height - MediaQuery.of(context).padding.top,
                    ),
                    child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      children: [
                        const SizedBox(height: 20),
                        
                        // 제목
                        const Text(
                          '⚡ Time Attack 완료!',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        
                        const SizedBox(height: 30),
                        
                        // 메인 결과 카드
                        AnimatedBuilder(
                          animation: _scaleAnimation,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _scaleAnimation.value,
                              child: Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.1),
                                      blurRadius: 20,
                                      spreadRadius: 5,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    // 랭킹 아이콘과 제목
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: _rankColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: _rankColor,
                                          width: 2,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _rankIcon,
                                            color: _rankColor,
                                            size: 24,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            _rankTitle,
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: _rankColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    
                                    const SizedBox(height: 20),
                                    
                                    // 완료 시간
                                    Text(
                                      _formatTime(widget.elapsedSeconds),
                                      style: const TextStyle(
                                        fontSize: 36,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF2D3748),
                                      ),
                                    ),
                                    
                                    const SizedBox(height: 8),
                                    
                                                                      
                                    const SizedBox(height: 20),
                                    
                                    // 상위 퍼센트 표시
                                    Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade50,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Column(
                                        children: [
                                          Text(
                                            '상위 ${(100 - _percentile).toStringAsFixed(1)}%',
                                            style: const TextStyle(
                                              fontSize: 24,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF2B6CB0),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '다른 플레이어들보다 빠른 기록입니다!',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                    
                        const SizedBox(height: 30),
                        
                        // 버튼들
                        Column(
                          children: [
                            // 다시 도전
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton.icon(
                                onPressed: () => Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(builder: (_) => const TimeAttackCountdownScreen()),
                                ),
                                icon: const Icon(Icons.refresh, size: 24),
                                label: const Text(
                                  '다시 도전하기',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: const Color(0xFF667eea),
                                  elevation: 8,
                                  shadowColor: Colors.black26,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                            ),
                            
                            const SizedBox(height: 16),
                            
                            // 공유하기
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton.icon(
                                onPressed: _shareResult,
                                icon: const Icon(Icons.share, size: 24),
                                label: const Text(
                                  '결과 공유하기',
                                  style: TextStyle(fontSize: 18),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green.shade600,
                                  foregroundColor: Colors.white,
                                  elevation: 4,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                            ),
                            
                            const SizedBox(height: 24),
                            
                            // 처음으로
                            TextButton(
                              onPressed: () => Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(builder: (_) => const StartScreen()),
                                (route) => false,
                              ),
                              child: const Text(
                                '처음으로 돌아가기',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white70,
                                ),
                              ),
                            ),

                            // ✅ 후원 버튼 - 유저 경험을 해치지 않게 가장 아래 작고 조용하게
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: Column(
                                children: [
                                  Divider(
                                    color: Colors.grey.shade300,
                                    thickness: 1,
                                    indent: 40,
                                    endIndent: 40,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    '게임이 즐거웠다면',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.white70,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: 180,
                                    height: 36,
                                    child: TextButton.icon(
                                      onPressed: _openDonateLink,
                                      icon: Icon(
                                        Icons.favorite,
                                        size: 16,
                                        color: Colors.pink.shade300,
                                      ),
                                      label: Text(
                                        '서버 비용 후원하기',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                      style: TextButton.styleFrom(
                                        backgroundColor: Colors.grey.shade50,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(18),
                                          side: BorderSide(color: Colors.grey.shade300),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],)
                    ),
                  ),
                )),
              );
            
            },
          ),
        ),
      ),
    );
  }
}