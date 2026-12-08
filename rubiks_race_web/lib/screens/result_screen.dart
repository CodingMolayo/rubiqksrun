//====lib/screens/result_screen.dart

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart'; // ✅ URL 런처 추가
import 'package:flutter/foundation.dart'; // ✅ 디버그 로그용
import 'start_screen.dart';
import 'difficulty_screen.dart';

class ResultScreen extends StatelessWidget {
  final String winner;
  final int winnerIndex; // -1: 플레이어, 0-3: AI 인덱스
  final String difficulty;
  final double elapsedSeconds;

  const ResultScreen({
    super.key, 
    required this.winner,
    this.winnerIndex = -1,
    required this.difficulty,
    required this.elapsedSeconds,
  });

  // ✅ 후원하기 기능 추가
  Future<void> _openDonateLink(BuildContext context) async {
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
        print('⚠️ [ResultScreen] 후원 링크 열기 실패: $e');
      }
      if (context.mounted) {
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
  Widget build(BuildContext context) {
    final isPlayerWin = winner == 'player';
    
    String winnerText;
    String winnerEmoji;
    
    if (isPlayerWin) {
      winnerText = '당신이 이겼습니다!';
      winnerEmoji = '🎉';
    } else {
      winnerText = 'AI ${winnerIndex + 1}번이 이겼습니다!';
      winnerEmoji = '🤖';
    }
    
    return Scaffold(
      appBar: AppBar(title: const Text('게임 결과')),
      body: SingleChildScrollView(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              Text(
                '$winnerEmoji $winnerText',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              // 플레이타임과 난이도를 항상 표시
              Text(
                '플레이 타임: ${elapsedSeconds.toStringAsFixed(1)}초',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 4),
              Text(
                '플레이 난이도: $difficulty',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 20),

              // 순위 표시 (추후 확장 가능)
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.symmetric(horizontal: 40),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isPlayerWin ? Icons.emoji_events : Icons.psychology,
                      color: isPlayerWin ? Colors.amber : Colors.blue,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isPlayerWin ? '1등: 플레이어' : '1등: AI ${winnerIndex + 1}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const DifficultyScreen()),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
                child: const Text(
                  '다시 시작',
                  style: TextStyle(fontSize: 18),
                ),
              ),
              const SizedBox(height: 20),
              
              // 공유 버튼
              ElevatedButton.icon(
                onPressed: () {
                  if (isPlayerWin) {
                    SharePlus.instance.share(
                      ShareParams(text: '나 Qubik RUN에서 제일 빨랐다! 🎉\n'
                        '난이도: $difficulty / 시간: ${elapsedSeconds.toStringAsFixed(1)}초\n'
                        '#QubikRun\n'
                        '플레이해보기 👉 https://qubik-run.web.app')
                    );
                  } else {
                    SharePlus.instance.share(
                      ShareParams(text: 'AI ${winnerIndex + 1}번이 루빅스레이스를 이겼어요 🤖\n'
                        '다음엔 꼭 이기겠어요!\n'
                        '난이도: $difficulty / 시간: ${elapsedSeconds.toStringAsFixed(1)}초\n'
                        '#QubikRun'
                        '\n플레이해보기 👉 https://qubik-run.web.app')
                      );
                  }
                },
                icon: const Icon(Icons.share),
                label: const Text('결과 공유'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
              
              const SizedBox(height: 16),
              
              TextButton(
                onPressed: () => Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const StartScreen()),
                  (route) => false,
                ),
                child: const Text(
                  '처음으로',
                  style: TextStyle(fontSize: 16),
                ),
              ),

              const SizedBox(height: 40),

              // ✅ 후원 버튼 - 유저 경험을 해치지 않게 가장 아래 작고 조용하게
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Column(
                  children: [
                    Divider(
                      color: Colors.grey.shade300,
                      thickness: 1,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '게임이 즐거웠다면',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: 180,
                      height: 36,
                      child: TextButton.icon(
                        onPressed: () => _openDonateLink(context),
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

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}