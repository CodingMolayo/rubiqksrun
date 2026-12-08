//====lib/screens/online_result_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'start_screen.dart';
import 'online_waiting_screen.dart';

class OnlineResultScreen extends StatefulWidget {
  final String winnerId;
  final String winnerNickname;
  final String? currentPlayerId; // ✅ 생성자에서 직접 받기

  const OnlineResultScreen({
    super.key,
    required this.winnerId,
    required this.winnerNickname,
    this.currentPlayerId, // ✅ 선택적 매개변수로 추가
  });

  @override
  State<OnlineResultScreen> createState() => _OnlineResultScreenState();
}

class _OnlineResultScreenState extends State<OnlineResultScreen> {
  String? _currentPlayerId;
  bool _isLoading = true; // ✅ 초기값을 true로 변경 (Safari 안전 처리)
  Timer? _timeoutTimer; // ✅ 타임아웃 타이머 추가

  @override
  void initState() {
    super.initState();
    // ✅ 위젯에서 직접 받은 currentPlayerId 우선 사용
    _currentPlayerId = widget.currentPlayerId;
    
    if (kDebugMode) {
      print('🔍 [OnlineResultScreen-init] Widget에서 받은 Player ID: ${widget.currentPlayerId}');
    }
    
    // ✅ Safari 대응: 여러 방법으로 Player ID 추출 시도
    _initializePlayerData();
    
    // ✅ 안전장치: 1초 후에도 로딩 중이면 강제로 화면 표시
    _timeoutTimer = Timer(const Duration(seconds: 1), () {
      if (mounted && _isLoading) {
        if (kDebugMode) {
          print('⏰ [OnlineResultScreen] 타임아웃으로 강제 로딩 해제');
        }
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    super.dispose();
  }

  // ✅ 통합된 Player ID 초기화 로직
  Future<void> _initializePlayerData() async {
    try {
      // 방법 1: 위젯에서 이미 받았다면 바로 사용
      if (_currentPlayerId != null && _currentPlayerId!.isNotEmpty) {
        if (kDebugMode) {
          print('✅ [OnlineResultScreen] Player ID 이미 확보: $_currentPlayerId');
        }
        _finishLoading();
        return;
      }

      // 방법 2: ModalRoute arguments에서 추출 (Safari 지연 대응)
      await _tryExtractFromModalRoute();
      
      if (_currentPlayerId != null && _currentPlayerId!.isNotEmpty) {
        _finishLoading();
        return;
      }

      // 방법 3: SharedPreferences나 다른 저장소에서 추출 (필요시 구현)
      // await _tryExtractFromStorage();

      // ✅ 모든 방법 실패 시에도 화면은 표시 (UX 우선)
      if (kDebugMode) {
        print('⚠️ [OnlineResultScreen] Player ID 추출 실패, 화면은 표시');
      }
      _finishLoading();

    } catch (e) {
      if (kDebugMode) {
        print('❌ [OnlineResultScreen] 초기화 오류: $e');
      }
      _finishLoading();
    }
  }

  // ✅ Safari에서 지연될 수 있는 ModalRoute 처리
  Future<void> _tryExtractFromModalRoute() async {
    for (int attempt = 0; attempt < 10; attempt++) {
      try {
        if (!mounted) break;
        
        final route = ModalRoute.of(context);
        if (route?.settings.arguments != null) {
          final args = route!.settings.arguments;
          if (args is String && args.isNotEmpty) {
            _currentPlayerId = args;
            if (kDebugMode) {
              print('✅ [OnlineResultScreen] ModalRoute에서 Player ID 추출: $_currentPlayerId (시도: ${attempt + 1})');
            }
            return;
          }
        }
        
        // Safari에서 지연될 수 있으므로 잠시 대기 후 재시도
        await Future.delayed(const Duration(milliseconds: 100));
        
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ [OnlineResultScreen] ModalRoute 추출 시도 $attempt 실패: $e');
        }
      }
    }
  }

  // ✅ 로딩 완료 처리
  void _finishLoading() {
    if (!mounted) return;
    
    _timeoutTimer?.cancel(); // 타임아웃 타이머 해제
    
    setState(() {
      _isLoading = false;
    });

    if (kDebugMode) {
      print('🎯 [OnlineResultScreen] 최종 Player ID: $_currentPlayerId');
      print('🏆 [OnlineResultScreen] Winner ID: ${widget.winnerId}');
      print('👑 [OnlineResultScreen] Winner Nickname: ${widget.winnerNickname}');
      print('🎪 [OnlineResultScreen] 승리 여부: $_isWinner');
    }
  }

  // ✅ 승리 여부 판단 로직 개선 (더 관대한 검증)
  bool get _isWinner {
    if (widget.winnerId.isEmpty) return false;
    
    // currentPlayerId가 없어도 winnerId와 비교 가능한 다른 방법 시도
    if (_currentPlayerId == null || _currentPlayerId!.isEmpty) {
      // 추후 필요시 다른 식별 방법 추가 가능
      return false;
    }
    
    final result = _currentPlayerId == widget.winnerId;
    if (kDebugMode) {
      print('🎯 [OnlineResultScreen] 승리 여부 계산: $_currentPlayerId == ${widget.winnerId} = $result');
    }
    return result;
  }

  // ✅ 공유 기능 (Safari 호환성 개선)
  Future<void> _shareResult() async {
    try {
      final shareText = '🔥 Qubik RUN 온라인 대전에서 ${widget.winnerNickname}가 1등을 차지했습니다!\n'
          '지금 바로 도전해보세요!\n'
          'https://qubik-run.web.app';      
      await Share.share(shareText);
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ [OnlineResultScreen] 공유 실패: $e');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('공유 기능을 사용할 수 없습니다.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  // ✅ 홈으로 이동 (안전한 네비게이션)
  void _navigateToHome() {
    try {
      if (kDebugMode) {
        print('🏠 [OnlineResultScreen] 홈으로 이동 시도');
      }
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const StartScreen()),
        (_) => false,
      );
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ [OnlineResultScreen] 네비게이션 오류: $e');
      }
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  // ✅ 다시 플레이 - 온라인 대기실로 이동
  void _navigateToWaitingScreen() {
    try {
      if (kDebugMode) {
        print('🎮 [OnlineResultScreen] 다시 플레이 - 대기실로 이동');
      }
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const OnlineWaitingScreen()),
        (route) => false,
      );
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ [OnlineResultScreen] 대기실 이동 오류: $e');
      }
      _navigateToHome();
    }
  }

  // ✅ 후원하기 기능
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
  Widget build(BuildContext context) {
    // ✅ 로딩 중일 때 개선된 로딩 화면 (Safari 회색화면 방지)
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const Text('🏁 온라인 게임 결과'),
          automaticallyImplyLeading: false,
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          elevation: 2,
        ),
        body: Container(
          width: double.infinity,
          height: double.infinity,
          color: Colors.white,
          child: const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                ),
                SizedBox(height: 20),
                Text(
                  '결과를 불러오는 중...',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // ✅ 필수 데이터 검증 - 더 관대한 검증 로직
    if (widget.winnerId.isEmpty || widget.winnerNickname.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const Text('🏁 온라인 게임 결과'),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.orange),
              const SizedBox(height: 20),
              const Text(
                '결과 정보를 불러올 수 없습니다.',
                style: TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _navigateToHome,
                child: const Text('처음으로 돌아가기'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('🏁 온라인 게임 결과'),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: Colors.white,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ✅ 결과 타이틀
                const Text(
                  '🎉 최종 결과 🎉',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 30),
              
                // ✅ 승리자 표시 (개선된 로직)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _isWinner ? Colors.blue.shade50 : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _isWinner ? Colors.blue.shade300 : Colors.orange.shade300,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _isWinner ? Icons.emoji_events : Icons.celebration,
                        size: 48,
                        color: _isWinner ? Colors.blue : Colors.orange,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _isWinner ? '당신이 1등입니다!' : '${widget.winnerNickname}님이 1등입니다!',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _isWinner ? Colors.blue.shade700 : Colors.deepOrange.shade700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (!_isWinner && _currentPlayerId != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            '다음에 더 좋은 결과로 만나요!',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade700,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                    ],
                  ),
                ),
              
                const SizedBox(height: 40),
              
                // ✅ 액션 버튼들
                Column(
                  children: [
                    SizedBox(
                      width: 220,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _navigateToWaitingScreen,
                        icon: const Icon(Icons.refresh, color: Colors.white),
                        label: const Text(
                          '다시 플레이',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    SizedBox(
                      width: 220,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _shareResult,
                        icon: const Icon(Icons.share, color: Colors.white),
                        label: const Text(
                          '결과 공유',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    SizedBox(
                      width: 220,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _navigateToHome,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey.shade600,
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          '처음으로',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              
                const SizedBox(height: 30),

                // ✅ 후원 버튼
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
                          color: Colors.grey.shade600,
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
              
                const SizedBox(height: 20),
              
                // ✅ 디버그 정보
                if (kDebugMode)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '디버그 정보:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text('Winner ID: ${widget.winnerId}'),
                        Text('Current Player ID: $_currentPlayerId'),
                        Text('Widget Player ID: ${widget.currentPlayerId}'),
                        Text('Is Winner: $_isWinner'),
                        Text('Loading: $_isLoading'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    
  }
}