# Rubik's Race Flutter Project

## 🎮 프로젝트 개요
Flutter를 사용해 구현한 모바일 기반 루빅스 레이스 퍼즐 게임입니다. 기본적으로 오프라인 AI 대전 기능을 제공하며, 추후 온라인 멀티플레이어 기능까지 확장할 수 있도록 설계되었습니다.

## 📁 프로젝트 구조
```
lib/
├── main.dart
├── screens/
│   ├── start_screen.dart           # 시작 화면
│   ├── difficulty_screen.dart      # 난이도 선택
│   ├── countdown_screen.dart       # 게임 시작 전 카운트다운
│   ├── game_screen.dart            # 게임 플레이 화면
│   └── result_screen.dart          # 결과 화면
├── widgets/
│   ├── board_widget.dart           # 퍼즐 보드 UI
│   ├── tile_widget.dart            # 개별 타일 UI
│   └── pattern_widget.dart         # 정답 패턴 UI
├── models/
│   ├── board_model.dart            # 보드 상태 로직
│   ├── game_state.dart             # 전체 게임 상태 관리
│   └── puzzle_state.dart           # A* 등 알고리즘용 퍼즐 상태
└── services/
    ├── opponent_controller.dart    # AI/온라인 상대 인터페이스
    ├── ai_controller.dart          # AI 상대 컨트롤러
    └── online_opponent_controller.dart (예정)
```

## ✅ 현재 구현 완료된 기능
- [V] Flutter 기반 루빅스 레이스 UI (5x5 퍼즐)
- [V] 플레이어 vs AI (1:1 대전)
- [V] 정답 패턴 자동 생성 및 승리 판정
- [V] AI 전략: 랜덤 이동 / Hill Climbing / A* (가끔 퍼즐 한개 남기고 같은 곳을 빙빙 돌긴 함)
- [V] 게임 단계: 시작 → 난이도 선택 → 카운트다운 → 진행 → 결과
- [V] AI 난이도별 동작 속도 조절 (easy~extreme)
- [V] opponent 4명까지 UI 확장 설계
- [V] `OpponentController` 기반 인터페이스 추상화

## 🧩 진행 중 작업
- [ ] `ai_controller.dart` 리팩토링 (5명 opponent 대응)
- [ ] `game_screen.dart` 내 UI 개선 (4 opponent 동시 표시)
- [ ] 게임 중 opponent의 보드 상태와 닉네임 표시


## 🚀 예정된 확장 사항
- [ ] 온라인 멀티플레이 기능
  - [ ] `OnlineOpponentController` 도입
  - [ ] Firebase 또는 WebSocket 연결
  - [ ] opponent 미연결 시 AI로 자동 대체
- [ ] 게임 랭킹 및 등수 집계
- [ ] 애니메이션 / UI 개선
- [ ] 퍼즐 판 사이즈/도형 확장 (삼각형, 육각형)
- [ ] 아이템전, 방 생성, 매칭 기능

## 📌 개발 및 테스트 환경
- Flutter SDK: ✅ 최신 안정 버전 사용 권장
- GitHub Codespaces: ✅ 개발 및 실행 가능 환경 구성됨
- Chrome 브라우저 or web-server 디버그 모드

## 👨‍💻 실행 방법
```bash
cd rubiks_race_web
flutter run -d web-server
```
브라우저에서 포트 주소를 열어 플레이 가능.

## 🙌 협업 및 기여
- 코드 파일은 컴포넌트별로 분리되어 유지보수 용이
- 구조는 온라인 멀티플레이까지 고려한 설계 기반
- 새로운 전략/AI를 추가하고 싶다면 `OpponentController`를 상속

---
문의 및 피드백 환영합니다!
