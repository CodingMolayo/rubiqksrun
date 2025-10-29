// === lib/widgets/qubik_bgm_control.dart ===

import 'package:flutter/material.dart';
import '../services/bgm_service.dart' ;

class QubikBGMControl extends StatefulWidget {
  const QubikBGMControl({super.key});

  @override
  State<QubikBGMControl> createState() => _QubikBGMControlState();
}

class _QubikBGMControlState extends State<QubikBGMControl> {
  final _bgm = QubikBGMService.instance;
  bool _isPlaying = false;
  double _volume = 0.4;

  @override
  void initState() {
    super.initState();
    _bgm.initialize();
  }

  void _togglePlayback() {
    setState(() {
      if (_isPlaying) {
        _bgm.stop();
      } else {
        _bgm.play();
      }
      _isPlaying = !_isPlaying;
    });
  }

  void _updateVolume(double value) {
    setState(() {
      _volume = value;
      _bgm.setVolume(_volume);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple.shade400, Colors.blue.shade400],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.3),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.videogame_asset, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    '🎮 BGM',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: IconButton(
                  icon: Icon(
                    _isPlaying ? Icons.pause : Icons.play_arrow,
                    size: 28,
                    color: Colors.white,
                  ),
                  onPressed: _togglePlayback,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.volume_down, size: 20, color: Colors.white),
              Expanded(
                child: SliderTheme(
                  data: SliderThemeData(
                    activeTrackColor: Colors.white,
                    inactiveTrackColor: Colors.white.withOpacity(0.3),
                    thumbColor: Colors.white,
                    overlayColor: Colors.white.withOpacity(0.2),
                  ),
                  child: Slider(
                    value: _volume,
                    min: 0.0,
                    max: 1.0,
                    onChanged: _updateVolume,
                  ),
                ),
              ),
              const Icon(Icons.volume_up, size: 20, color: Colors.white),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    // 게임 종료 시 BGM 정지 (선택사항)
    // _bgm.stop();
    super.dispose();
  }
}