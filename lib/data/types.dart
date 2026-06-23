enum PType {
  normal, fire, water, grass, electric, ice,
  fighting, poison, ground, flying, psychic, bug,
  rock, ghost, dragon, dark, steel,
}

bool isSpecialType(PType t) => const {
  PType.fire, PType.water, PType.grass, PType.electric,
  PType.ice, PType.psychic, PType.dragon, PType.dark,
}.contains(t);

const _se = 2.0, _nve = 0.5, _imm = 0.0;

double typeEffectiveness(PType atk, PType def) {
  return _chart[atk]?[def] ?? 1.0;
}

double dualTypeEffectiveness(PType atk, PType def1, PType? def2) {
  double m = typeEffectiveness(atk, def1);
  if (def2 != null && def2 != def1) m *= typeEffectiveness(atk, def2);
  return m;
}

final Map<PType, Map<PType, double>> _chart = {
  PType.normal: {PType.rock: _nve, PType.ghost: _imm, PType.steel: _nve},
  PType.fire: {PType.fire: _nve, PType.water: _nve, PType.grass: _se, PType.ice: _se, PType.bug: _se, PType.rock: _nve, PType.dragon: _nve, PType.steel: _se},
  PType.water: {PType.fire: _se, PType.water: _nve, PType.grass: _nve, PType.ground: _se, PType.rock: _se, PType.dragon: _nve},
  PType.grass: {PType.fire: _nve, PType.water: _se, PType.grass: _nve, PType.poison: _nve, PType.ground: _se, PType.flying: _nve, PType.bug: _nve, PType.rock: _se, PType.dragon: _nve, PType.steel: _nve},
  PType.electric: {PType.water: _se, PType.grass: _nve, PType.electric: _nve, PType.ground: _imm, PType.flying: _se, PType.dragon: _nve},
  PType.ice: {PType.fire: _nve, PType.water: _nve, PType.grass: _se, PType.ice: _nve, PType.ground: _se, PType.flying: _se, PType.dragon: _se, PType.steel: _nve},
  PType.fighting: {PType.normal: _se, PType.ice: _se, PType.poison: _nve, PType.flying: _nve, PType.psychic: _nve, PType.bug: _nve, PType.rock: _se, PType.ghost: _imm, PType.dark: _se, PType.steel: _se},
  PType.poison: {PType.grass: _se, PType.poison: _nve, PType.ground: _nve, PType.rock: _nve, PType.ghost: _nve, PType.steel: _imm},
  PType.ground: {PType.fire: _se, PType.grass: _nve, PType.electric: _se, PType.poison: _se, PType.flying: _imm, PType.bug: _nve, PType.rock: _se, PType.steel: _se},
  PType.flying: {PType.grass: _se, PType.electric: _nve, PType.fighting: _se, PType.bug: _se, PType.rock: _nve, PType.steel: _nve},
  PType.psychic: {PType.fighting: _se, PType.poison: _se, PType.psychic: _nve, PType.dark: _imm, PType.steel: _nve},
  PType.bug: {PType.fire: _nve, PType.grass: _se, PType.fighting: _nve, PType.poison: _nve, PType.flying: _nve, PType.psychic: _se, PType.ghost: _nve, PType.dark: _se, PType.steel: _nve},
  PType.rock: {PType.fire: _se, PType.ice: _se, PType.fighting: _nve, PType.ground: _nve, PType.flying: _se, PType.bug: _se, PType.steel: _nve},
  PType.ghost: {PType.normal: _imm, PType.psychic: _se, PType.ghost: _se, PType.dark: _nve, PType.steel: _nve},
  PType.dragon: {PType.dragon: _se, PType.steel: _nve},
  PType.dark: {PType.fighting: _nve, PType.psychic: _se, PType.ghost: _se, PType.dark: _nve, PType.steel: _nve},
  PType.steel: {PType.fire: _nve, PType.water: _nve, PType.electric: _nve, PType.ice: _se, PType.rock: _se, PType.steel: _nve},
};
