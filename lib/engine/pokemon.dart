import 'dart:math';
import '../data/species.dart';
import '../data/moves.dart';
import '../data/types.dart';

enum StatusCondition { none, burn, poison, badPoison, paralyze, sleep, freeze }

class Pokemon {
  final SpeciesData species;
  String nickname;
  int level;
  int currentHp;
  int exp;
  StatusCondition status = StatusCondition.none;
  int sleepTurns = 0;
  int badPoisonCounter = 0;
  List<String> moves;
  Map<String, int> statStages = {'atk':0,'def':0,'spAtk':0,'spDef':0,'spd':0,'acc':0,'eva':0};
  bool isWild;

  Pokemon({
    required this.species,
    required this.level,
    this.isWild = false,
    String? nickname,
    List<String>? moves,
  }) : nickname = nickname ?? species.name,
       exp = 0,
       currentHp = 0,
       moves = moves ?? [] {
    if (this.moves.isEmpty) _initMoves();
    currentHp = maxHp;
  }

  void _initMoves() {
    final learned = species.learnset
        .where((lm) => lm.level <= level && moveDB.containsKey(lm.moveId))
        .toList()
      ..sort((a, b) => b.level.compareTo(a.level));
    final seen = <String>{};
    for (final lm in learned) {
      if (seen.add(lm.moveId) && moves.length < 4) {
        moves.add(lm.moveId);
      }
    }
    if (moves.isEmpty) moves.add('TACKLE');
  }

  int get maxHp => ((2 * species.hp + 31) * level ~/ 100) + level + 10;
  int stat(String s) {
    int base;
    switch (s) {
      case 'atk': base = species.atk; break;
      case 'def': base = species.def; break;
      case 'spAtk': base = species.spAtk; break;
      case 'spDef': base = species.spDef; break;
      case 'spd': base = species.spd; break;
      default: return 0;
    }
    int raw = ((2 * base + 31) * level ~/ 100) + 5;
    int stage = statStages[s] ?? 0;
    if (stage > 0) raw = (raw * (2 + stage) ~/ 2);
    else if (stage < 0) raw = (raw * 2 ~/ (2 - stage));
    if (s == 'atk' && status == StatusCondition.burn) raw = raw ~/ 2;
    if (s == 'spd' && status == StatusCondition.paralyze) raw = raw ~/ 4;
    return max(1, raw);
  }

  bool get isFainted => currentHp <= 0;
  double get hpPercent => currentHp / maxHp;

  void resetStages() {
    statStages = {'atk':0,'def':0,'spAtk':0,'spDef':0,'spd':0,'acc':0,'eva':0};
    badPoisonCounter = 0;
  }

  void fullHeal() {
    currentHp = maxHp;
    status = StatusCondition.none;
    resetStages();
  }

  int expToNextLevel() => (level * level * level * 4) ~/ 5;

  bool tryLevelUp() {
    if (level >= 100) return false;
    if (exp >= expToNextLevel()) {
      exp -= expToNextLevel();
      int oldMaxHp = maxHp;
      level++;
      currentHp += maxHp - oldMaxHp;
      _checkNewMoves();
      return true;
    }
    return false;
  }

  List<String> _checkNewMoves() {
    final newMoves = <String>[];
    for (final lm in species.learnset) {
      if (lm.level == level && moveDB.containsKey(lm.moveId) && !moves.contains(lm.moveId)) {
        if (moves.length < 4) {
          moves.add(lm.moveId);
        } else {
          moves[moves.length - 1] = lm.moveId;
        }
        newMoves.add(lm.moveId);
      }
    }
    return newMoves;
  }

  String? checkEvolution() {
    for (final evo in species.evolutions) {
      if (level >= evo.level && pokedex.containsKey(evo.toSpecies)) {
        return evo.toSpecies;
      }
    }
    return null;
  }

  Pokemon evolve(String toSpecies) {
    final newSpecies = pokedex[toSpecies]!;
    final evolved = Pokemon(species: newSpecies, level: level, nickname: newSpecies.name, moves: List.from(moves));
    evolved.currentHp = (currentHp * evolved.maxHp / maxHp).round().clamp(1, evolved.maxHp);
    evolved.exp = exp;
    evolved.isWild = isWild;
    return evolved;
  }
}
