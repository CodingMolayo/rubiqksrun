// === lib/services/qubik_sfx_service.dart ===
// === lib/services/qubik_bgm_service.dart ===

import 'package:flutter/material.dart';
import 'dart:js' as js;

class QubikBGMService {
  static QubikBGMService? _instance;
  static QubikBGMService get instance {
    _instance ??= QubikBGMService._();
    return _instance!;
  }

  QubikBGMService._();

  bool _isInitialized = false;
  bool _isPlaying = false;
  double _volume = 0.2; // 기본 볼륨 20%

  // BGM 초기화 (Tone.js 사용)
  void initialize() {
    if (_isInitialized) return;

    js.context.callMethod('eval', ['''
      (function() {
        if (window.qubikBGM) return;
        
        const Tone = window.Tone;
        if (!Tone) {
          console.error('Tone.js not loaded');
          return;
        }

        // 🎮 8비트 스타일 악기 설정
        const lead = new Tone.Synth({
          oscillator: { type: 'square' },
          envelope: {
            attack: 0.005,
            decay: 0.1,
            sustain: 0.3,
            release: 0.1
          },
          volume: -6
        }).toDestination();

        const bass = new Tone.Synth({
          oscillator: { type: 'square' },
          envelope: {
            attack: 0.01,
            decay: 0.2,
            sustain: 0.4,
            release: 0.1
          },
          volume: -10
        }).toDestination();

        const arp = new Tone.Synth({
          oscillator: { type: 'triangle' },
          envelope: {
            attack: 0.005,
            decay: 0.05,
            sustain: 0.2,
            release: 0.05
          },
          volume: -12
        }).toDestination();

        // 🎵 경쾌한 8비트 멜로디 (게임 느낌)
        const leadMelody = [
          'C5', 'E5', 'G5', 'E5', 'C5', 'D5', 'F5', 'D5',
          'C5', 'E5', 'G5', 'A5', 'G5', 'F5', 'E5', 'C5'
        ];

        const bassMelody = [
          'C2', 'C2', 'C3', 'C2', 'F2', 'F2', 'F3', 'F2',
          'G2', 'G2', 'G3', 'G2', 'C2', 'C2', 'C3', 'C2'
        ];

        const arpMelody = [
          'C4', 'E4', 'G4', 'C5', 'E4', 'G4', 'C5', 'E4',
          'D4', 'F4', 'A4', 'D5', 'F4', 'A4', 'D5', 'F4'
        ];

        let leadIndex = 0;
        let bassIndex = 0;
        let arpIndex = 0;

        // 🔄 루프 설정 (빠른 템포)
        const leadLoop = new Tone.Loop((time) => {
          lead.triggerAttackRelease(leadMelody[leadIndex], '16n', time);
          leadIndex = (leadIndex + 1) % leadMelody.length;
        }, '16n');

        const bassLoop = new Tone.Loop((time) => {
          bass.triggerAttackRelease(bassMelody[bassIndex], '8n', time);
          bassIndex = (bassIndex + 1) % bassMelody.length;
        }, '8n');

        const arpLoop = new Tone.Loop((time) => {
          arp.triggerAttackRelease(arpMelody[arpIndex], '32n', time);
          arpIndex = (arpIndex + 1) % arpMelody.length;
        }, '32n');

        // BPM 설정 (빠른 템포)
        Tone.getTransport().bpm.value = 150;

        window.qubikBGM = {
          start: async function() {
            await Tone.start();
            leadLoop.start(0);
            bassLoop.start(0);
            arpLoop.start(0);
            Tone.getTransport().start();
          },
          stop: function() {
            Tone.getTransport().stop();
            leadLoop.stop();
            bassLoop.stop();
            arpLoop.stop();
          },
          setVolume: function(vol) {
            const db = Tone.gainToDb(vol);
            lead.volume.value = db - 6;
            bass.volume.value = db - 10;
            arp.volume.value = db - 12;
          }
        };
      })();
    ''']);

    _isInitialized = true;
  }

  // BGM 재생
  Future<void> play() async {
    if (!_isInitialized) initialize();
    
    try {
      js.context['qubikBGM'].callMethod('start', []);
      _isPlaying = true;
    } catch (e) {
      debugPrint('BGM 재생 실패: $e');
    }
  }

  // BGM 정지
  void stop() {
    if (!_isInitialized) return;
    
    try {
      js.context['qubikBGM'].callMethod('stop', []);
      _isPlaying = false;
    } catch (e) {
      debugPrint('BGM 정지 실패: $e');
    }
  }

  // 볼륨 설정 (0.0 ~ 1.0)
  void setVolume(double volume) {
    _volume = volume.clamp(0.0, 1.0);
    
    if (!_isInitialized) return;
    
    try {
      js.context['qubikBGM'].callMethod('setVolume', [_volume]);
    } catch (e) {
      debugPrint('볼륨 설정 실패: $e');
    }
  }

  bool get isPlaying => _isPlaying;
  double get volume => _volume;

  // 리소스 정리
  void dispose() {
    stop();
  }
}


//카운트 다운용 삐삐삐 효과음

class QubikSFXService {
  static void playCountdownBeep() {
    js.context.callMethod('eval', ['''
      (async function() {
        const Tone = window.Tone;
        await Tone.start();
        
        const synth = new Tone.Synth({
          oscillator: { type: 'square' },
          envelope: { attack: 0.005, decay: 0.1, sustain: 0, release: 0.1 }
        }).toDestination();
        
        synth.triggerAttackRelease('C5', '0.1');
      })();
    ''']);
  }
  
  static void playCountdownFinal() {
    js.context.callMethod('eval', ['''
      (async function() {
        const Tone = window.Tone;
        await Tone.start();
        
        const synth = new Tone.Synth({
          oscillator: { type: 'square' },
          envelope: { attack: 0.005, decay: 0.2, sustain: 0, release: 0.1 }
        }).toDestination();
        
        synth.triggerAttackRelease('C6', '0.2');
      })();
    ''']);
  }
}