import 'dart:async';
import 'package:flutter/material.dart';
import 'online_countdown_screen.dart';
import 'online_game_screen.dart';

class OnlineGameContainer extends StatefulWidget {
  final String roomId;
  final String playerId;

  const OnlineGameContainer({
    super.key,
    required this.roomId,
    required this.playerId,
  });

  @override
  State<OnlineGameContainer> createState() => _OnlineGameContainerState();
}

class _OnlineGameContainerState extends State<OnlineGameContainer> {
  bool _isCountdownFinished = false;

  @override
  void initState() {
    super.initState();
    // 3초 후 게임 화면으로 전환
    Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _isCountdownFinished = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // _isCountdownFinished 상태에 따라 화면을 전환
    if (_isCountdownFinished) {
      return OnlineGameScreen(
        roomId: widget.roomId,
        playerId: widget.playerId,
      );
    } else {
      // 이제 CountdownScreen은 화면 전환 로직이 필요 없습니다.
      return OnlineCountdownScreen(
        roomId: widget.roomId,
        playerId: widget.playerId,
      );
    }
  }
}