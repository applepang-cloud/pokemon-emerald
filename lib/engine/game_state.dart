import 'dart:math';
import 'pokemon.dart';
import '../data/species.dart';
import '../data/encounters.dart';

class GameState {
  List<Pokemon> party = [];
  int pokeballs = 10;
  int potions = 5;
  int money = 3000;
  String currentMap = 'ROUTE_101';
  int playerX = 5, playerY = 5;
  int playerDir = 0; // 0=down,1=left,2=right,3=up
  Set<String> badges = {};
  Set<String> flags = {};
  int stepCount = 0;

  void initNewGame(String starterKey) {
    final species = pokedex[starterKey]!;
    party = [Pokemon(species: species, level: 5)];
    pokeballs = 10;
    potions = 5;
    money = 3000;
    currentMap = 'ROUTE_101';
    playerX = 5;
    playerY = 8;
  }

  Pokemon? checkWildEncounter() {
    final area = encounterTable[currentMap];
    if (area == null) return null;
    if (Random().nextInt(187) >= area.rate * 3) return null;
    final (speciesKey, level) = rollEncounter(area);
    final species = pokedex[speciesKey];
    if (species == null) return null;
    return Pokemon(species: species, level: level, isWild: true);
  }

  void healAll() {
    for (final p in party) p.fullHeal();
  }

  Pokemon get leadPokemon => party.firstWhere((p) => !p.isFainted, orElse: () => party.first);
}
