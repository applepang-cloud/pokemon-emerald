import 'package:flutter_test/flutter_test.dart';
import 'package:pokemon_emerald/engine/pokemon.dart';
import 'package:pokemon_emerald/engine/battle.dart';
import 'package:pokemon_emerald/data/species.dart';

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
}
