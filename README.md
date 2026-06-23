# 포켓몬스터 에메랄드 — Flutter Edition

[pret/pokeemerald](https://github.com/pret/pokeemerald) (GBA 디컴파일, C)의 핵심 게임플레이를 Flutter로 이식한 팬 프로젝트입니다.

▶ **플레이: https://applepang-cloud.github.io/pokemon-emerald/**

## 구현된 기능

- **오버월드**: 타일 기반 호엔 지방 (리틀루트 타운 ~ 화강 동굴, 7+ 맵), 맵 간 워프 연결, NPC 대화·회복·트레이너 배틀, 표지판
- **배틀 시스템**: Gen3 정확 데미지 공식, STAB, 17타입 상성표, 상태이상(화상/독/맹독/마비/수면/얼음), 크리티컬, PP
- **포켓몬 육성**: Gen3 포획 공식(4셰이크), 경험치 곡선 레벨업, 레벨 진화, 기술 자동 습득, 파티 교체, 포션
- **데이터**: pokeemerald 실데이터 기반 — 포켓몬 ~50종, 기술 100+종, 11개 지역 야생 인카운터(12슬롯 가중)
- **조작**: 터치 D-pad + 키보드 (방향키/WASD, Z=조사, X=메뉴)

## 조작법

| 키 | 동작 |
|----|------|
| 방향키 / WASD | 이동 |
| Z / Enter | 대화·조사 |
| X / Esc | 메뉴 |

화면의 D-pad와 A(조사)/B(메뉴) 버튼으로도 플레이할 수 있습니다.

## 개발

```bash
flutter run -d chrome   # 실행
flutter test            # 테스트 (코어 로직 검증)
flutter build web       # 웹 빌드
```

## 라이선스 / 크레딧

게임 데이터와 메커니즘은 [pret/pokeemerald](https://github.com/pret/pokeemerald) 디컴파일 프로젝트를 참고했습니다. 포켓몬 및 관련 명칭은 Nintendo / Game Freak / The Pokémon Company의 상표입니다. 본 프로젝트는 비상업적 학습·팬 목적입니다.
