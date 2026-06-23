import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokemon_emerald/engine/pokemon.dart';
import 'package:pokemon_emerald/engine/battle.dart';
import 'package:pokemon_emerald/engine/game_state.dart';
import 'package:pokemon_emerald/data/species.dart';
import 'package:pokemon_emerald/data/moves.dart';
import 'package:pokemon_emerald/screens/battle_screen.dart';

void main() {
  test('starter pokemon has correct stats', () {
    final treecko = Pokemon(species: pokedex['TREECKO']!, level: 5);
    expect(treecko.maxHp, greaterThan(15));
    expect(treecko.moves, isNotEmpty);
    expect(treecko.currentHp, equals(treecko.maxHp));
  });

  test('battle damage works', () {
    final p = Pokemon(species: pokedex['TORCHIC']!, level: 10);
    final w = Pokemon(species: pokedex['WURMPLE']!, level: 3, isWild: true);
    final battle = BattleState(playerMon: p, wildMon: w, party: [p]);
    battle.startBattle();
    battle.executeTurn(playerMoveIdx: 0);
    expect(w.currentHp < w.maxHp || w.isFainted, isTrue);
  });

  test('level up works', () {
    final mon = Pokemon(species: pokedex['MUDKIP']!, level: 5);
    mon.exp = mon.expToNextLevel() + 1;
    final leveled = mon.tryLevelUp();
    expect(leveled, isTrue);
    expect(mon.level, equals(6));
  });

  test('type effectiveness', () {
    final p = Pokemon(species: pokedex['TORCHIC']!, level: 15);
    final w = Pokemon(species: pokedex['SHROOMISH']!, level: 10, isWild: true);
    final battle = BattleState(playerMon: p, wildMon: w, party: [p]);
    battle.startBattle();
    // EMBER is index 3 in Torchic's learnset at lv15 (SCRATCH, GROWL, FOCUS_ENERGY, EMBER)
    final emberIdx = p.moves.indexOf('EMBER');
    battle.executeTurn(playerMoveIdx: emberIdx >= 0 ? emberIdx : 0);
    expect(battle.log.messages.any((m) => m.contains('굉장')), isTrue);
  });

  test('evolution check', () {
    final treecko = Pokemon(species: pokedex['TREECKO']!, level: 16);
    final evo = treecko.checkEvolution();
    expect(evo, equals('GROVYLE'));
  });

  // 회귀 테스트: 인트로 메시지 후 명령 메뉴가 떠야 함 (예전엔 setState 누락으로 멈춤)
  testWidgets('battle screen reaches command menu after intro', (tester) async {
    final gs = GameState();
    final p = Pokemon(species: pokedex['TORCHIC']!, level: 10);
    final w = Pokemon(species: pokedex['POOCHYENA']!, level: 5, isWild: true);
    gs.party = [p];
    final battle = BattleState(playerMon: p, wildMon: w, party: [p])..startBattle();

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: BattleScreen(battle: battle, gameState: gs, onEnd: (_) {})),
    ));

    // 인트로 메시지 표시
    expect(find.textContaining('나타났다'), findsOneWidget);
    // 메시지 애니메이션이 끝날 때까지 진행
    await tester.pump(const Duration(seconds: 2));
    // 명령 메뉴가 떠야 한다
    expect(find.text('⚔️ 싸우다'), findsOneWidget);
  });

  // 회귀 테스트: 기술 사용 → 로그 재생 → 다시 명령 메뉴 복귀
  testWidgets('battle screen returns to menu after a move', (tester) async {
    final gs = GameState();
    final p = Pokemon(species: pokedex['TORCHIC']!, level: 30); // 한 방에 안 죽게 고레벨
    final w = Pokemon(species: pokedex['POOCHYENA']!, level: 3, isWild: true);
    gs.party = [p];
    final battle = BattleState(playerMon: p, wildMon: w, party: [p])..startBattle();

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: BattleScreen(battle: battle, gameState: gs, onEnd: (_) {})),
    ));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('⚔️ 싸우다'), findsOneWidget);

    await tester.tap(find.text('⚔️ 싸우다'));
    await tester.pump();
    // 첫 번째 기술을 실제 기술명으로 탭
    final firstMoveName = moveDB[p.moves.first]!.name;
    expect(find.text(firstMoveName), findsOneWidget);
    await tester.tap(find.text(firstMoveName));
    await tester.pump(const Duration(seconds: 4));
    // 전투가 끝나지 않았다면 다시 메뉴로 돌아와야 함 (멈추지 않음)
    if (battle.result == BattleResult.ongoing) {
      expect(find.text('⚔️ 싸우다'), findsOneWidget);
    }
  });
}
