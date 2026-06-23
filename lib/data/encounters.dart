class WildSlot {
  final String species;
  final int minLv, maxLv;
  const WildSlot(this.species, this.minLv, this.maxLv);
}

class AreaEncounter {
  final int rate;
  final List<WildSlot> slots;
  const AreaEncounter(this.rate, this.slots);
}

const _slotWeights = [20, 20, 10, 10, 10, 10, 5, 5, 4, 4, 1, 1];

(String species, int level) rollEncounter(AreaEncounter area) {
  final rng = DateTime.now().microsecondsSinceEpoch;
  int roll = rng % 100;
  int idx = 0;
  int cum = 0;
  for (int i = 0; i < _slotWeights.length; i++) {
    cum += _slotWeights[i];
    if (roll < cum) { idx = i; break; }
  }
  final slot = area.slots[idx % area.slots.length];
  final lv = slot.minLv == slot.maxLv ? slot.minLv : slot.minLv + (rng ~/ 100) % (slot.maxLv - slot.minLv + 1);
  return (slot.species, lv);
}

final Map<String, AreaEncounter> encounterTable = {
  'ROUTE_101': const AreaEncounter(20, [
    WildSlot('WURMPLE',2,2), WildSlot('POOCHYENA',2,2),
    WildSlot('WURMPLE',2,2), WildSlot('WURMPLE',3,3),
    WildSlot('POOCHYENA',3,3), WildSlot('POOCHYENA',3,3),
    WildSlot('WURMPLE',3,3), WildSlot('POOCHYENA',3,3),
    WildSlot('ZIGZAGOON',2,2), WildSlot('ZIGZAGOON',2,2),
    WildSlot('ZIGZAGOON',3,3), WildSlot('ZIGZAGOON',3,3),
  ]),
  'ROUTE_102': const AreaEncounter(20, [
    WildSlot('POOCHYENA',3,3), WildSlot('WURMPLE',3,3),
    WildSlot('POOCHYENA',4,4), WildSlot('WURMPLE',4,4),
    WildSlot('LOTAD',3,3), WildSlot('LOTAD',4,4),
    WildSlot('ZIGZAGOON',3,3), WildSlot('ZIGZAGOON',3,3),
    WildSlot('ZIGZAGOON',4,4), WildSlot('RALTS',4,4),
    WildSlot('ZIGZAGOON',4,4), WildSlot('SEEDOT',3,3),
  ]),
  'ROUTE_103': const AreaEncounter(20, [
    WildSlot('POOCHYENA',2,2), WildSlot('POOCHYENA',3,3),
    WildSlot('POOCHYENA',3,3), WildSlot('POOCHYENA',4,4),
    WildSlot('WINGULL',2,2), WildSlot('ZIGZAGOON',3,3),
    WildSlot('ZIGZAGOON',3,3), WildSlot('ZIGZAGOON',4,4),
    WildSlot('WINGULL',3,3), WildSlot('WINGULL',3,3),
    WildSlot('WINGULL',2,2), WildSlot('WINGULL',4,4),
  ]),
  'ROUTE_104': const AreaEncounter(20, [
    WildSlot('POOCHYENA',4,4), WildSlot('WURMPLE',4,4),
    WildSlot('POOCHYENA',5,5), WildSlot('TAILLOW',5,5),
    WildSlot('TAILLOW',4,4), WildSlot('POOCHYENA',5,5),
    WildSlot('TAILLOW',4,4), WildSlot('TAILLOW',5,5),
    WildSlot('WINGULL',4,4), WildSlot('WINGULL',4,4),
    WildSlot('WINGULL',3,3), WildSlot('WINGULL',5,5),
  ]),
  'PETALBURG_WOODS': const AreaEncounter(20, [
    WildSlot('POOCHYENA',5,5), WildSlot('WURMPLE',5,5),
    WildSlot('SHROOMISH',5,5), WildSlot('POOCHYENA',6,6),
    WildSlot('SILCOON',5,5), WildSlot('WURMPLE',5,5),
    WildSlot('WURMPLE',6,6), WildSlot('SHROOMISH',6,6),
    WildSlot('TAILLOW',5,5), WildSlot('SLAKOTH',5,5),
    WildSlot('TAILLOW',6,6), WildSlot('SLAKOTH',6,6),
  ]),
  'ROUTE_116': const AreaEncounter(20, [
    WildSlot('POOCHYENA',6,6), WildSlot('TAILLOW',6,6),
    WildSlot('TAILLOW',6,6), WildSlot('ABRA',7,7),
    WildSlot('TAILLOW',7,7), WildSlot('TAILLOW',6,6),
    WildSlot('TAILLOW',7,7), WildSlot('TAILLOW',8,8),
    WildSlot('POOCHYENA',7,7), WildSlot('POOCHYENA',8,8),
    WildSlot('ZIGZAGOON',7,7), WildSlot('ZIGZAGOON',8,8),
  ]),
  'GRANITE_CAVE': const AreaEncounter(10, [
    WildSlot('ZUBAT',7,7), WildSlot('MAKUHITA',8,8),
    WildSlot('MAKUHITA',7,7), WildSlot('ZUBAT',8,8),
    WildSlot('MAKUHITA',9,9), WildSlot('ABRA',8,8),
    WildSlot('MAKUHITA',10,10), WildSlot('MAKUHITA',6,6),
    WildSlot('GEODUDE',7,7), WildSlot('GEODUDE',8,8),
    WildSlot('ARON',9,9), WildSlot('ARON',10,10),
  ]),
  'ROUTE_110': const AreaEncounter(20, [
    WildSlot('POOCHYENA',12,12), WildSlot('ELECTRIKE',12,12),
    WildSlot('ELECTRIKE',12,12), WildSlot('ELECTRIKE',13,13),
    WildSlot('WINGULL',13,13), WildSlot('ZIGZAGOON',13,13),
    WildSlot('WINGULL',13,13), WildSlot('ZIGZAGOON',13,13),
    WildSlot('WINGULL',12,12), WildSlot('WINGULL',12,12),
    WildSlot('ELECTRIKE',13,13), WildSlot('ELECTRIKE',13,13),
  ]),
  'ROUTE_119': const AreaEncounter(15, [
    WildSlot('ZIGZAGOON',25,25), WildSlot('LINOONE',25,25),
    WildSlot('ZIGZAGOON',27,27), WildSlot('ZIGZAGOON',25,25),
    WildSlot('LINOONE',27,27), WildSlot('ZIGZAGOON',26,26),
    WildSlot('ZIGZAGOON',27,27), WildSlot('ZIGZAGOON',24,24),
    WildSlot('ZIGZAGOON',25,25), WildSlot('ZIGZAGOON',26,26),
    WildSlot('ZIGZAGOON',27,27), WildSlot('ZIGZAGOON',25,25),
  ]),
  'JAGGED_PASS': const AreaEncounter(20, [
    WildSlot('NUMEL',21,21), WildSlot('NUMEL',21,21),
    WildSlot('MACHOP',21,21), WildSlot('NUMEL',20,20),
    WildSlot('NUMEL',20,20), WildSlot('MACHOP',20,20),
    WildSlot('NUMEL',21,21), WildSlot('MACHOP',22,22),
    WildSlot('NUMEL',22,22), WildSlot('NUMEL',22,22),
    WildSlot('NUMEL',22,22), WildSlot('NUMEL',22,22),
  ]),
  'VICTORY_ROAD': const AreaEncounter(10, [
    WildSlot('GOLBAT',40,40), WildSlot('HARIYAMA',40,40),
    WildSlot('ARON',40,40), WildSlot('GOLBAT',40,40),
    WildSlot('ZUBAT',36,36), WildSlot('MAKUHITA',36,36),
    WildSlot('GOLBAT',38,38), WildSlot('HARIYAMA',38,38),
    WildSlot('ARON',36,36), WildSlot('GEODUDE',36,36),
    WildSlot('ARON',36,36), WildSlot('GEODUDE',36,36),
  ]),
};
