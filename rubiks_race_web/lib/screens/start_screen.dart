// === lib/screens/start_screen.dart ===
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'difficulty_screen.dart';
import 'online_waiting_screen.dart';
import 'timeattack_countdown_screen.dart';
//import '../models/matchmaking_service.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  // Notion 랜딩페이지를 새 탭에서 열기
  Future<void> _openLandingPage() async {
    final Uri url = Uri.parse('https://tri-ptnrs-investment.notion.site');
    
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(
          url,
          mode: LaunchMode.externalApplication, // 외부 브라우저에서 열기
        );
      } else {
        debugPrint('랜딩페이지를 열 수 없습니다: $url');
      }
    } catch (e) {
      debugPrint('URL 열기 중 오류 발생: $e');
    }
  }

  // 온라인 플레이 로직을 별도 메서드로 분리
  Future<void> _handleOnlinePlay(BuildContext context) async {
    try {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const OnlineWaitingScreen(),
        ),
      );
    } catch (e) {
      _showErrorDialog(context, '온라인 연결에 실패했습니다.\n다시 시도해 주세요.');
      debugPrint('온라인 플레이 오류: $e');
    }
  }

  // Time Attack 난이도 선택 다이얼로그
  // ✅ [수정] Time Attack 버튼을 누르면 난이도 선택 없이 바로 카운트다운으로 이동
  void _startTimeAttack(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        // difficulty 인자 제거
        builder: (_) => const TimeAttackCountdownScreen(),
      ),
    );
  }

  // 에러 다이얼로그 표시
  void _showErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('오류'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('확인'),
          ),
        ],
      ),
    );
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
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 게임 로고/타이틀
                  _buildGameTitle(),
                  
                  const SizedBox(height: 30),
                  
                  // 랜딩페이지 버튼
                  _buildInfoButton(
                    context: context,
                    text: '📋 How to Play',
                    subtitle: 'Qubik RUN이 처음이라면',
                    onPressed: _openLandingPage,
                  ),
                  
                  const SizedBox(height: 30),
                  
                  // 구분선
                  _buildDivider(),
                  
                  const SizedBox(height: 30),
                  
                  // Time Attack 버튼 (새로 추가)
                  _buildGameButton(
                    context: context,
                    text: '⚡ Time Attack',
                    subtitle: '혼자서 도전하기',
                    onPressed: () => _startTimeAttack(context), // Dialog 호출 대신 직접 이동
                    isPrimary: true,
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF6B6B), Color(0xFFFFE66D)],
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // 오프라인 플레이 버튼
                  _buildGameButton(
                    context: context,
                    text: '🎮 VS AI',
                    subtitle: '컴퓨터와 대결',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DifficultyScreen()),
                      );
                    },
                    isPrimary: false,
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // 온라인 플레이 버튼
                  _buildGameButton(
                    context: context,
                    text: '🌐 온라인 대전',
                    subtitle: '실시간 5인 대전',
                    onPressed: () => _handleOnlinePlay(context),
                    isPrimary: false,
                  ),
                  
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 게임 타이틀 위젯
  Widget _buildGameTitle() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha : 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha : 0.3),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha : 0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: const Text(
        'Qubik RUN',
        style: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          letterSpacing: 2,
        ),
      ),
    );
  }

  // 구분선 위젯
  Widget _buildDivider() {
    return Container(
      width: 200,
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha : 0.5),
            Colors.transparent,
          ],
        ),
      ),
    );
  }

  Widget _buildGameButton({
    required BuildContext context,
    required String text,
    String? subtitle,
    required VoidCallback? onPressed,
    required bool isPrimary,
    LinearGradient? gradient,
  }) {
    return SizedBox(
      width: 280,
      height: subtitle != null ? 72 : 56,
      child: Container(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isPrimary ? [
            BoxShadow(
              color: Colors.black.withValues(alpha : 0.2),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ] : null,
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: gradient != null 
                ? Colors.transparent
                : isPrimary 
                    ? Colors.white 
                    : Colors.white.withValues(alpha : 0.2),
            foregroundColor: gradient != null
                ? Colors.white
                : isPrimary 
                    ? const Color(0xFF667eea) 
                    : Colors.white70,
            elevation: gradient != null ? 0 : isPrimary ? 8 : 0,
            shadowColor: gradient != null ? Colors.transparent : Colors.black26,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: Colors.white.withValues(alpha : 0.3),
                width: 1,
              ),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                text,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: isPrimary ? FontWeight.bold : FontWeight.w500,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: gradient != null
                        ? Colors.white.withValues(alpha : 0.8)
                        : isPrimary
                            ? const Color(0xFF667eea).withValues(alpha : 0.7)
                            : Colors.white.withValues(alpha : 0.6),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoButton({
    required BuildContext context,
    required String text,
    required String subtitle,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: 280,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(16),
          side: BorderSide(
            color: Colors.white.withValues(alpha : 0.5),
            width: 2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: Colors.white.withValues(alpha : 0.1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withValues(alpha : 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}