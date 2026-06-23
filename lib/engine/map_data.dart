class MapTile {
  final String terrain; // grass, tallgrass, water, tree, rock, path, building, door, sign, sand, cave
  final bool walkable;
  final String? warpTo;
  final int? warpX, warpY;
  final String? npcId;
  final String? signText;

  const MapTile(this.terrain, {this.walkable = true, this.warpTo, this.warpX, this.warpY, this.npcId, this.signText});
}

class NpcData {
  final String name, emoji;
  final List<String> dialogue;
  final List<TrainerMon>? team;
  final bool isHealer;

  const NpcData({required this.name, required this.emoji, required this.dialogue, this.team, this.isHealer = false});
}

class TrainerMon {
  final String species;
  final int level;
  const TrainerMon(this.species, this.level);
}

class GameMap {
  final String id, displayName;
  final int width, height;
  final List<List<MapTile>> tiles;
  final Map<String, NpcData> npcs;
  final String? music;
  final bool hasTallGrass;

  const GameMap({
    required this.id, required this.displayName,
    required this.width, required this.height,
    required this.tiles, this.npcs = const {},
    this.music, this.hasTallGrass = false,
  });
}

const _g = MapTile('grass');
const _t = MapTile('tree', walkable: false);
const _p = MapTile('path');
const _w = MapTile('water', walkable: false);
const _r = MapTile('rock', walkable: false);
const _T = MapTile('tallgrass');
const _s = MapTile('sand');
const _b = MapTile('building', walkable: false);

MapTile _door(String map, int x, int y) => MapTile('door', warpTo: map, warpX: x, warpY: y);
MapTile _sign(String text) => MapTile('sign', signText: text);
MapTile _npc(String id) => MapTile('path', npcId: id);

final Map<String, GameMap> gameMaps = {
  'LITTLEROOT_TOWN': GameMap(
    id: 'LITTLEROOT_TOWN', displayName: '미로마을', width: 15, height: 12,
    tiles: [
      [_t,_t,_t,_t,_t,_t,_t,_t,_t,_t,_t,_t,_t,_t,_t],
      [_t,_g,_g,_g,_g,_g,_g,_g,_g,_g,_g,_g,_g,_g,_t],
      [_t,_g,_b,_b,_b,_g,_g,_g,_b,_b,_b,_g,_g,_g,_t],
      [_t,_g,_b,_b,_b,_g,_g,_g,_b,_b,_b,_g,_g,_g,_t],
      [_t,_g,_g,_door('LITTLEROOT_TOWN',3,4),_g,_g,_g,_g,_g,_door('LITTLEROOT_TOWN',9,4),_g,_g,_g,_g,_t],
      [_t,_g,_g,_g,_g,_g,_p,_g,_g,_g,_g,_g,_g,_g,_t],
      [_t,_g,_g,_g,_g,_p,_p,_p,_g,_g,_g,_g,_g,_g,_t],
      [_t,_g,_g,_g,_g,_p,_p,_p,_g,_g,_g,_g,_g,_g,_t],
      [_t,_g,_g,_g,_g,_g,_p,_g,_g,_g,_g,_g,_g,_g,_t],
      [_t,_g,_g,_sign('미로마을\n작은 마을의 시작'),_g,_g,_p,_g,_g,_g,_g,_g,_g,_g,_t],
      [_t,_g,_g,_g,_g,_g,_door('ROUTE_101',7,11),_g,_g,_g,_g,_g,_g,_g,_t],
      [_t,_t,_t,_t,_t,_t,_t,_t,_t,_t,_t,_t,_t,_t,_t],
    ],
    npcs: {
      'mom': const NpcData(name:'엄마', emoji:'👩', dialogue:['어머, 우리 아이!\n밖에 나가기 전에\n포켓몬을 데려가렴!']),
      'birch': const NpcData(name:'자작나무 박사', emoji:'👨‍🔬', dialogue:['오! 너로군!\n포켓몬 세계에 온 걸 환영해!\n스타팅 포켓몬을 골라보렴!']),
    },
  ),
  'ROUTE_101': GameMap(
    id: 'ROUTE_101', displayName: '101번 도로', width: 15, height: 20, hasTallGrass: true,
    tiles: _buildRoute101(),
    npcs: {
      'youngster': const NpcData(name:'꼬마', emoji:'👦', dialogue:['야! 포켓몬 승부다!'],
        team: [TrainerMon('ZIGZAGOON', 5)]),
    },
  ),
  'ROUTE_102': GameMap(
    id: 'ROUTE_102', displayName: '102번 도로', width: 18, height: 15, hasTallGrass: true,
    tiles: _buildRoute102(),
    npcs: {
      'lass': const NpcData(name:'소녀', emoji:'👧', dialogue:['내 포켓몬도 강하다고!'],
        team: [TrainerMon('LOTAD', 6), TrainerMon('SHROOMISH', 6)]),
    },
  ),
  'OLDALE_TOWN': GameMap(
    id: 'OLDALE_TOWN', displayName: '개나리마을', width: 15, height: 12,
    tiles: _buildOldaleTown(),
    npcs: {
      'nurse': const NpcData(name:'간호순', emoji:'👩‍⚕️', dialogue:['포켓몬 센터에 오신 걸 환영합니다!\n포켓몬을 회복시켜 드릴게요!'], isHealer: true),
      'clerk': const NpcData(name:'점원', emoji:'🧑‍💼', dialogue:['프렌들리숍에 오신 걸 환영합니다!\n몬스터볼과 상처약을 판매하고 있어요!']),
    },
  ),
  'PETALBURG_WOODS': GameMap(
    id: 'PETALBURG_WOODS', displayName: '등화숲', width: 18, height: 20, hasTallGrass: true,
    tiles: _buildPetalburgWoods(),
    npcs: {},
  ),
  'ROUTE_104': GameMap(
    id: 'ROUTE_104', displayName: '104번 도로', width: 15, height: 15, hasTallGrass: true,
    tiles: _buildRoute104(),
    npcs: {},
  ),
  'PETALBURG_CITY': GameMap(
    id: 'PETALBURG_CITY', displayName: '등화시티', width: 15, height: 12,
    tiles: _buildPetalburgCity(),
    npcs: {
      'nurse2': const NpcData(name:'간호순', emoji:'👩‍⚕️', dialogue:['포켓몬을 회복시켜 드릴게요!'], isHealer: true),
      'norman': const NpcData(name:'종수 (체육관 관장)', emoji:'🏋️', dialogue:['네가 배지를 4개 모으면\n승부해 주마!'],
        team: [TrainerMon('SLAKOTH', 28), TrainerMon('VIGOROTH', 30), TrainerMon('SLAKING', 31)]),
    },
  ),
  'GRANITE_CAVE': GameMap(
    id: 'GRANITE_CAVE', displayName: '화강굴', width: 15, height: 15, hasTallGrass: false,
    tiles: _buildGraniteCave(),
    npcs: {},
  ),
};

List<List<MapTile>> _buildRoute101() {
  final m = List.generate(20, (_) => List.generate(15, (_) => _g));
  // borders
  for (int y = 0; y < 20; y++) { m[y][0] = _t; m[y][14] = _t; }
  for (int x = 0; x < 15; x++) { m[0][x] = _t; m[19][x] = _t; }
  // path
  for (int y = 1; y < 19; y++) { m[y][7] = _p; }
  for (int y = 1; y < 19; y++) { m[y][6] = _p; m[y][8] = _p; }
  // tall grass patches
  for (int y = 3; y < 7; y++) for (int x = 2; x < 6; x++) m[y][x] = _T;
  for (int y = 9; y < 13; y++) for (int x = 9; x < 13; x++) m[y][x] = _T;
  for (int y = 14; y < 18; y++) for (int x = 2; x < 6; x++) m[y][x] = _T;
  // trees scattered
  m[5][10] = _t; m[6][11] = _t; m[8][3] = _t; m[15][10] = _t;
  // exits
  m[0][7] = _door('OLDALE_TOWN', 7, 10);
  m[19][7] = _door('LITTLEROOT_TOWN', 6, 1);
  // sign
  m[2][8] = _sign('101번 도로\n미로마을 ↓  개나리마을 ↑');
  // NPC
  m[8][7] = _npc('youngster');
  return m;
}

List<List<MapTile>> _buildRoute102() {
  final m = List.generate(15, (_) => List.generate(18, (_) => _g));
  for (int y = 0; y < 15; y++) { m[y][0] = _t; m[y][17] = _t; }
  for (int x = 0; x < 18; x++) { m[0][x] = _t; m[14][x] = _t; }
  // horizontal path
  for (int x = 1; x < 17; x++) { m[7][x] = _p; m[8][x] = _p; }
  // tall grass
  for (int y = 2; y < 6; y++) for (int x = 3; x < 8; x++) m[y][x] = _T;
  for (int y = 9; y < 13; y++) for (int x = 10; x < 15; x++) m[y][x] = _T;
  for (int y = 3; y < 6; y++) for (int x = 11; x < 15; x++) m[y][x] = _T;
  // water
  m[10][3] = _w; m[10][4] = _w; m[11][3] = _w; m[11][4] = _w; m[12][3] = _w;
  // exits
  m[7][0] = _door('OLDALE_TOWN', 1, 6);
  m[7][17] = _door('PETALBURG_CITY', 1, 6);
  // npc
  m[6][9] = _npc('lass');
  m[2][9] = _sign('102번 도로\n← 등화시티  개나리마을 →');
  return m;
}

List<List<MapTile>> _buildOldaleTown() {
  final m = List.generate(12, (_) => List.generate(15, (_) => _g));
  for (int y = 0; y < 12; y++) { m[y][0] = _t; m[y][14] = _t; }
  for (int x = 0; x < 15; x++) { m[0][x] = _t; m[11][x] = _t; }
  // buildings
  for (int dy = 0; dy < 3; dy++) for (int dx = 0; dx < 4; dx++) { m[2+dy][2+dx] = _b; m[2+dy][9+dx] = _b; }
  m[4][3] = _door('OLDALE_TOWN', 3, 4);
  m[4][10] = _door('OLDALE_TOWN', 10, 4);
  // paths
  for (int x = 1; x < 14; x++) { m[6][x] = _p; m[7][x] = _p; }
  for (int y = 1; y < 11; y++) { m[y][7] = _p; }
  // npcs
  m[5][3] = _npc('nurse');
  m[5][10] = _npc('clerk');
  // exits
  m[11][7] = _door('ROUTE_101', 7, 1);
  m[6][0] = _door('ROUTE_102', 16, 7);
  m[0][7] = _door('ROUTE_103', 7, 13);
  m[2][8] = _sign('개나리마을\n풀의 향기 솔솔');
  return m;
}

List<List<MapTile>> _buildPetalburgCity() {
  final m = List.generate(12, (_) => List.generate(15, (_) => _g));
  for (int y = 0; y < 12; y++) { m[y][0] = _t; m[y][14] = _t; }
  for (int x = 0; x < 15; x++) { m[0][x] = _t; m[11][x] = _t; }
  // buildings
  for (int dy = 0; dy < 3; dy++) for (int dx = 0; dx < 4; dx++) { m[2+dy][2+dx] = _b; m[2+dy][9+dx] = _b; }
  m[4][3] = _door('PETALBURG_CITY', 3, 4);
  m[4][10] = _door('PETALBURG_CITY', 10, 4);
  for (int x = 1; x < 14; x++) { m[6][x] = _p; m[7][x] = _p; }
  for (int y = 1; y < 11; y++) m[y][7] = _p;
  m[5][3] = _npc('nurse2');
  m[5][10] = _npc('norman');
  m[6][0] = _door('ROUTE_102', 16, 7);
  m[6][14] = _door('ROUTE_104', 1, 7);
  m[0][7] = _door('ROUTE_104', 7, 13);
  m[2][8] = _sign('등화시티\n자연과 함께하는 도시');
  return m;
}

List<List<MapTile>> _buildRoute104() {
  final m = List.generate(15, (_) => List.generate(15, (_) => _g));
  for (int y = 0; y < 15; y++) { m[y][0] = _t; m[y][14] = _t; }
  for (int x = 0; x < 15; x++) { m[0][x] = _t; m[14][x] = _t; }
  for (int y = 1; y < 14; y++) { m[y][7] = _p; }
  for (int y = 2; y < 5; y++) for (int x = 2; x < 6; x++) m[y][x] = _T;
  for (int y = 8; y < 12; y++) for (int x = 9; x < 13; x++) m[y][x] = _T;
  for (int y = 6; y < 9; y++) for (int x = 2; x < 5; x++) m[y][x] = _s;
  m[5][3] = _w; m[5][4] = _w; m[6][5] = _w;
  m[14][7] = _door('PETALBURG_CITY', 7, 1);
  m[0][7] = _door('PETALBURG_WOODS', 9, 18);
  m[1][8] = _sign('104번 도로\n등화숲 ↑');
  return m;
}

List<List<MapTile>> _buildPetalburgWoods() {
  final m = List.generate(20, (_) => List.generate(18, (_) => _T));
  for (int y = 0; y < 20; y++) { m[y][0] = _t; m[y][17] = _t; }
  for (int x = 0; x < 18; x++) { m[0][x] = _t; m[19][x] = _t; }
  // winding path
  for (int y = 1; y < 19; y++) m[y][9] = _p;
  for (int x = 3; x < 14; x++) m[5][x] = _p;
  for (int x = 3; x < 14; x++) m[10][x] = _p;
  for (int x = 3; x < 14; x++) m[15][x] = _p;
  for (int y = 5; y < 11; y++) m[y][3] = _p;
  for (int y = 10; y < 16; y++) m[y][13] = _p;
  // trees within
  m[3][4] = _t; m[3][12] = _t; m[7][6] = _t; m[7][11] = _t;
  m[12][5] = _t; m[12][8] = _t; m[13][11] = _t; m[17][4] = _t; m[17][13] = _t;
  m[19][9] = _door('ROUTE_104', 7, 1);
  m[0][9] = _door('ROUTE_116', 7, 13);
  return m;
}

List<List<MapTile>> _buildGraniteCave() {
  final m = List.generate(15, (_) => List.generate(15, (_) => MapTile('cave')));
  for (int y = 0; y < 15; y++) { m[y][0] = _r; m[y][14] = _r; }
  for (int x = 0; x < 15; x++) { m[0][x] = _r; m[14][x] = _r; }
  // paths in cave
  for (int y = 1; y < 14; y++) m[y][7] = _p;
  for (int x = 2; x < 13; x++) m[4][x] = _p;
  for (int x = 2; x < 13; x++) m[10][x] = _p;
  for (int y = 4; y < 11; y++) { m[y][2] = _p; m[y][12] = _p; }
  // rocks
  m[3][5] = _r; m[3][9] = _r; m[6][5] = _r; m[6][9] = _r; m[8][4] = _r; m[8][10] = _r; m[12][5] = _r; m[12][9] = _r;
  m[14][7] = _door('ROUTE_116', 7, 1);
  return m;
}
