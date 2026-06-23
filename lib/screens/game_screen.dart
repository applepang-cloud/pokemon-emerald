import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../engine/game_state.dart';
import '../engine/pokemon.dart';
import '../engine/battle.dart';
import '../engine/map_data.dart';
import '../data/species.dart';
import '../data/moves.dart';
import 'battle_screen.dart';
import 'widgets.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});
  @override State<GameScreen> createState() => _GameScreenState();
}

enum GamePhase { title, starterSelect, overworld, battle, dialogue, menu }

class _GameScreenState extends State<GameScreen> {
  final gameState = GameState();
  var phase = GamePhase.title;
  BattleState? battleState;
  String? dialogueText;
  NpcData? talkingNpc;
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
  }

  void _startNewGame() => setState(() => phase = GamePhase.starterSelect);

  void _selectStarter(String key) {
    gameState.initNewGame(key);
    setState(() => phase = GamePhase.overworld);
  }

  void _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;
    if (phase == GamePhase.dialogue) {
      setState(() { phase = GamePhase.overworld; dialogueText = null; talkingNpc = null; });
      return;
    }
    if (phase != GamePhase.overworld) return;
    int dx = 0, dy = 0;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.keyW: dy = -1; gameState.playerDir = 3;
      case LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.keyS: dy = 1; gameState.playerDir = 0;
      case LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.keyA: dx = -1; gameState.playerDir = 1;
      case LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.keyD: dx = 1; gameState.playerDir = 2;
      case LogicalKeyboardKey.keyZ || LogicalKeyboardKey.enter: _interact(); return;
      case LogicalKeyboardKey.keyX || LogicalKeyboardKey.escape: setState(() => phase = GamePhase.menu); return;
      default: return;
    }
    _tryMove(dx, dy);
  }

  void _tryMove(int dx, int dy) {
    final map = gameMaps[gameState.currentMap];
    if (map == null) return;
    int nx = gameState.playerX + dx;
    int ny = gameState.playerY + dy;
    if (ny < 0 || ny >= map.height || nx < 0 || nx >= map.width) return;
    final tile = map.tiles[ny][nx];
    if (!tile.walkable && tile.terrain != 'door' && tile.terrain != 'sign') return;

    if (tile.warpTo != null) {
      setState(() {
        gameState.currentMap = tile.warpTo!;
        gameState.playerX = tile.warpX ?? 7;
        gameState.playerY = tile.warpY ?? 7;
      });
      return;
    }
    if (tile.signText != null) {
      setState(() { dialogueText = tile.signText; phase = GamePhase.dialogue; });
      return;
    }

    setState(() { gameState.playerX = nx; gameState.playerY = ny; });
    gameState.stepCount++;

    if (tile.terrain == 'tallgrass' || (map.id == 'GRANITE_CAVE' && tile.terrain == 'cave')) {
      final wild = gameState.checkWildEncounter();
      if (wild != null) _startBattle(wild);
    }
  }

  void _interact() {
    final map = gameMaps[gameState.currentMap];
    if (map == null) return;
    int fx = gameState.playerX, fy = gameState.playerY;
    switch (gameState.playerDir) {
      case 0: fy++; case 1: fx--; case 2: fx++; case 3: fy--;
    }
    if (fy < 0 || fy >= map.height || fx < 0 || fx >= map.width) return;
    final tile = map.tiles[fy][fx];
    if (tile.npcId != null) {
      final npc = map.npcs[tile.npcId];
      if (npc != null) {
        if (npc.isHealer) {
          gameState.healAll();
          setState(() { dialogueText = '${npc.dialogue.first}\n\n♪ 포켓몬이 모두 회복되었습니다!'; phase = GamePhase.dialogue; talkingNpc = npc; });
        } else if (npc.team != null) {
          final trainerMons = npc.team!.map((t) {
            final sp = pokedex[t.species];
            return sp != null ? Pokemon(species: sp, level: t.level) : null;
          }).whereType<Pokemon>().toList();
          if (trainerMons.isNotEmpty) {
            setState(() { dialogueText = npc.dialogue.first; phase = GamePhase.dialogue; talkingNpc = npc; });
          }
        } else {
          setState(() { dialogueText = npc.dialogue.first; phase = GamePhase.dialogue; talkingNpc = npc; });
        }
      }
    }
    if (tile.signText != null) {
      setState(() { dialogueText = tile.signText; phase = GamePhase.dialogue; });
    }
  }

  void _startBattle(Pokemon wild) {
    battleState = BattleState(
      playerMon: gameState.leadPokemon,
      wildMon: wild,
      party: gameState.party,
    )..startBattle();
    setState(() => phase = GamePhase.battle);
  }

  void _onBattleEnd(BattleResult result) {
    if (result == BattleResult.lose) {
      gameState.healAll();
      gameState.currentMap = 'OLDALE_TOWN';
      gameState.playerX = 7;
      gameState.playerY = 7;
    }
    setState(() { phase = GamePhase.overworld; battleState = null; });
  }

  void _onDpadDirection(int dx, int dy) {
    if (dx != 0) gameState.playerDir = dx < 0 ? 1 : 2;
    if (dy != 0) gameState.playerDir = dy < 0 ? 3 : 0;
    _tryMove(dx, dy);
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKey,
      child: Scaffold(
        body: SafeArea(child: _buildContent()),
      ),
    );
  }

  Widget _buildContent() {
    switch (phase) {
      case GamePhase.title: return _buildTitleScreen();
      case GamePhase.starterSelect: return _buildStarterSelect();
      case GamePhase.overworld: return _buildOverworld();
      case GamePhase.battle: return BattleScreen(battle: battleState!, gameState: gameState, onEnd: _onBattleEnd);
      case GamePhase.dialogue: return _buildDialogueOverlay();
      case GamePhase.menu: return _buildMenu();
    }
  }

  Widget _buildTitleScreen() {
    return Center(child: SingleChildScrollView(child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('🎮', style: TextStyle(fontSize: 64)),
        const SizedBox(height: 16),
        const Text('포켓몬스터 에메랄드', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF4ade80))),
        const SizedBox(height: 8),
        const Text('Flutter Edition', style: TextStyle(fontSize: 16, color: Colors.white70)),
        const SizedBox(height: 48),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4ade80), foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16)),
          onPressed: _startNewGame,
          child: const Text('새로운 모험 시작', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
      ],
    )));
  }

  Widget _buildStarterSelect() {
    final starters = [
      ('TREECKO', '🦎', '나무지기', '풀'),
      ('TORCHIC', '🐤', '아차모', '불꽃'),
      ('MUDKIP', '🐟', '물짱이', '물'),
    ];
    return Center(child: SingleChildScrollView(child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('자작나무 박사', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('스타팅 포켓몬을 골라보렴!', style: TextStyle(fontSize: 16, color: Colors.white70)),
        const SizedBox(height: 32),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: starters.map((s) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: GestureDetector(
              onTap: () => _selectStarter(s.$1),
              child: Container(
                width: 100, height: 140,
                decoration: BoxDecoration(
                  color: const Color(0xFF2a2a4a), borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF4ade80), width: 2),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(s.$2, style: const TextStyle(fontSize: 40)),
                  const SizedBox(height: 8),
                  Text(s.$3, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  Text('${s.$4}타입', style: const TextStyle(fontSize: 11, color: Colors.white54)),
                ]),
              ),
            ),
          )).toList(),
        ),
      ],
    )));
  }

  Widget _buildOverworld() {
    final map = gameMaps[gameState.currentMap];
    if (map == null) return const Center(child: Text('맵 로딩 중...'));
    return Column(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        color: const Color(0xFF2a2a4a),
        child: Row(children: [
          Text(map.displayName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF4ade80))),
          const Spacer(),
          if (gameState.party.isNotEmpty) ...[
            Text('${gameState.party.first.species.emoji} Lv.${gameState.party.first.level}', style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 8),
            SizedBox(width: 60, child: HpBar(current: gameState.party.first.currentHp, max: gameState.party.first.maxHp, height: 6)),
          ],
          const SizedBox(width: 12),
          Text('🔴×${gameState.pokeballs}', style: const TextStyle(fontSize: 11)),
        ]),
      ),
      Expanded(child: OverworldView(gameState: gameState, map: map)),
      _buildDpad(),
    ]);
  }

  Widget _buildDpad() {
    Widget btn(String label, int dx, int dy) => GestureDetector(
      onTap: () => _onDpadDirection(dx, dy),
      child: Container(
        width: 52, height: 52,
        decoration: BoxDecoration(color: const Color(0xFF3a3a5a), borderRadius: BorderRadius.circular(8)),
        alignment: Alignment.center,
        child: Text(label, style: const TextStyle(fontSize: 22)),
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      color: const Color(0xFF1a1a2e),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        Column(mainAxisSize: MainAxisSize.min, children: [
          btn('▲', 0, -1),
          const SizedBox(height: 4),
          Row(mainAxisSize: MainAxisSize.min, children: [btn('◀', -1, 0), const SizedBox(width: 52), btn('▶', 1, 0)]),
          const SizedBox(height: 4),
          btn('▼', 0, 1),
        ]),
        Column(mainAxisSize: MainAxisSize.min, children: [
          GestureDetector(
            onTap: _interact,
            child: Container(
              width: 56, height: 56,
              decoration: BoxDecoration(color: const Color(0xFF4ade80), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const Text('A', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => setState(() => phase = GamePhase.menu),
            child: Container(
              width: 48, height: 48,
              decoration: BoxDecoration(color: const Color(0xFFef4444), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const Text('B', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _buildDialogueOverlay() {
    final map = gameMaps[gameState.currentMap];
    return Column(children: [
      Expanded(child: map != null ? OverworldView(gameState: gameState, map: map) : const SizedBox()),
      GestureDetector(
        onTap: () => setState(() { phase = GamePhase.overworld; dialogueText = null; talkingNpc = null; }),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: const Color(0xFF2a2a4a), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (talkingNpc != null) Text('${talkingNpc!.emoji} ${talkingNpc!.name}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF4ade80))),
            if (talkingNpc != null) const SizedBox(height: 8),
            Text(dialogueText ?? '', style: const TextStyle(fontSize: 15, height: 1.5)),
            const SizedBox(height: 8),
            const Align(alignment: Alignment.centerRight, child: Text('▼ 탭하여 닫기', style: TextStyle(fontSize: 11, color: Colors.white38))),
          ]),
        ),
      ),
    ]);
  }

  Widget _buildMenu() {
    return Container(
      color: const Color(0xFF1a1a2e),
      child: Column(children: [
        const SizedBox(height: 16),
        const Text('메뉴', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Expanded(child: ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
          const Text('파티', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF4ade80))),
          const SizedBox(height: 8),
          ...gameState.party.map((p) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFF2a2a4a), borderRadius: BorderRadius.circular(8)),
            child: Row(children: [
              Text(p.species.emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${p.nickname} Lv.${p.level}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                HpBar(current: p.currentHp, max: p.maxHp, height: 8),
                const SizedBox(height: 2),
                Text('HP ${p.currentHp}/${p.maxHp}', style: const TextStyle(fontSize: 10, color: Colors.white54)),
                if (p.status != StatusCondition.none) Text(_statusLabel(p.status), style: const TextStyle(fontSize: 10, color: Colors.amber)),
              ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${p.species.type1.name.toUpperCase()}${p.species.type2 != null && p.species.type2 != p.species.type1 ? " / ${p.species.type2!.name.toUpperCase()}" : ""}', style: const TextStyle(fontSize: 10, color: Colors.white38)),
                const SizedBox(height: 4),
                Text('공${p.stat("atk")} 방${p.stat("def")} 특공${p.stat("spAtk")} 특방${p.stat("spDef")} 속${p.stat("spd")}', style: const TextStyle(fontSize: 9, color: Colors.white30)),
              ]),
            ]),
          )),
          const SizedBox(height: 16),
          const Text('가방', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF4ade80))),
          const SizedBox(height: 8),
          _itemRow('🔴 몬스터볼', gameState.pokeballs),
          _itemRow('💊 상처약', gameState.potions),
          _itemRow('💰 소지금', gameState.money),
          const SizedBox(height: 16),
          if (gameState.badges.isNotEmpty) ...[
            const Text('배지', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF4ade80))),
            const SizedBox(height: 8),
            Text(gameState.badges.join(', '), style: const TextStyle(fontSize: 13)),
          ],
        ])),
        Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3a3a5a)),
            onPressed: () => setState(() => phase = GamePhase.overworld),
            child: const Text('닫기'),
          ),
        ),
      ]),
    );
  }

  Widget _itemRow(String label, int count) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text('$label × $count', style: const TextStyle(fontSize: 13)),
  );

  String _statusLabel(StatusCondition s) {
    switch (s) {
      case StatusCondition.burn: return '🔥 화상';
      case StatusCondition.poison: return '☠️ 독';
      case StatusCondition.badPoison: return '☠️ 맹독';
      case StatusCondition.paralyze: return '⚡ 마비';
      case StatusCondition.sleep: return '💤 잠듦';
      case StatusCondition.freeze: return '🧊 얼음';
      default: return '';
    }
  }
}

class OverworldView extends StatelessWidget {
  final GameState gameState;
  final GameMap map;
  const OverworldView({super.key, required this.gameState, required this.map});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, constraints) {
      const tileSize = 32.0;
      final viewW = constraints.maxWidth;
      final viewH = constraints.maxHeight;
      final tilesX = (viewW / tileSize).ceil() + 2;
      final tilesY = (viewH / tileSize).ceil() + 2;
      final camX = gameState.playerX - tilesX ~/ 2;
      final camY = gameState.playerY - tilesY ~/ 2;

      return ClipRect(child: CustomPaint(
        size: Size(viewW, viewH),
        painter: _MapPainter(map: map, px: gameState.playerX, py: gameState.playerY, dir: gameState.playerDir, camX: camX, camY: camY, tileSize: tileSize),
      ));
    });
  }
}

class _MapPainter extends CustomPainter {
  final GameMap map;
  final int px, py, dir, camX, camY;
  final double tileSize;

  _MapPainter({required this.map, required this.px, required this.py, required this.dir, required this.camX, required this.camY, required this.tileSize});

  @override
  void paint(Canvas canvas, Size size) {
    final tilesX = (size.width / tileSize).ceil() + 2;
    final tilesY = (size.height / tileSize).ceil() + 2;

    for (int dy = 0; dy < tilesY; dy++) {
      for (int dx = 0; dx < tilesX; dx++) {
        int mx = camX + dx, my = camY + dy;
        double sx = (dx - (px - camX - tilesX / 2.0)) * tileSize;
        double sy = (dy - (py - camY - tilesY / 2.0)) * tileSize;
        final rect = Rect.fromLTWH(sx, sy, tileSize, tileSize);

        if (my < 0 || my >= map.height || mx < 0 || mx >= map.width) {
          canvas.drawRect(rect, Paint()..color = const Color(0xFF1a3a1a));
          continue;
        }

        final tile = map.tiles[my][mx];
        Color c;
        switch (tile.terrain) {
          case 'grass': c = const Color(0xFF4a8c4a);
          case 'tallgrass': c = const Color(0xFF2d6b2d);
          case 'tree': c = const Color(0xFF1a4a1a);
          case 'water': c = const Color(0xFF3a5aaa);
          case 'rock': c = const Color(0xFF6a6a6a);
          case 'path': c = const Color(0xFFc4a86a);
          case 'building': c = const Color(0xFF8a6a5a);
          case 'door': c = const Color(0xFFaa8a6a);
          case 'sign': c = const Color(0xFFc4a86a);
          case 'sand': c = const Color(0xFFd4c88a);
          case 'cave': c = const Color(0xFF4a4a5a);
          default: c = const Color(0xFF3a3a3a);
        }
        canvas.drawRect(rect, Paint()..color = c);

        if (tile.terrain == 'tallgrass') {
          final tp = TextPainter(text: const TextSpan(text: '🌿', style: TextStyle(fontSize: 14)), textDirection: TextDirection.ltr)..layout();
          tp.paint(canvas, Offset(sx + 8, sy + 8));
        }
        if (tile.terrain == 'tree') {
          final tp = TextPainter(text: const TextSpan(text: '🌳', style: TextStyle(fontSize: 20)), textDirection: TextDirection.ltr)..layout();
          tp.paint(canvas, Offset(sx + 4, sy + 2));
        }
        if (tile.terrain == 'water') {
          final tp = TextPainter(text: const TextSpan(text: '〰', style: TextStyle(fontSize: 14, color: Color(0xFF6a8aCC))), textDirection: TextDirection.ltr)..layout();
          tp.paint(canvas, Offset(sx + 4, sy + 8));
        }
        if (tile.terrain == 'building') {
          final tp = TextPainter(text: const TextSpan(text: '🏠', style: TextStyle(fontSize: 20)), textDirection: TextDirection.ltr)..layout();
          tp.paint(canvas, Offset(sx + 4, sy + 2));
        }
        if (tile.terrain == 'door') {
          canvas.drawRect(Rect.fromLTWH(sx + 8, sy + 8, 16, 20), Paint()..color = const Color(0xFF6a4a3a));
        }
        if (tile.terrain == 'sign') {
          final tp = TextPainter(text: const TextSpan(text: '🪧', style: TextStyle(fontSize: 18)), textDirection: TextDirection.ltr)..layout();
          tp.paint(canvas, Offset(sx + 6, sy + 4));
        }
        if (tile.terrain == 'rock') {
          final tp = TextPainter(text: const TextSpan(text: '🪨', style: TextStyle(fontSize: 20)), textDirection: TextDirection.ltr)..layout();
          tp.paint(canvas, Offset(sx + 4, sy + 2));
        }

        if (tile.npcId != null) {
          final npc = map.npcs[tile.npcId];
          if (npc != null) {
            final tp = TextPainter(text: TextSpan(text: npc.emoji, style: const TextStyle(fontSize: 22)), textDirection: TextDirection.ltr)..layout();
            tp.paint(canvas, Offset(sx + 4, sy + 2));
          }
        }
      }
    }

    // player
    double cx = size.width / 2 - tileSize / 2;
    double cy = size.height / 2 - tileSize / 2;
    final playerEmoji = ['🧑', '🧑', '🧑', '🧑'][dir];
    final dirArrow = ['▼', '◀', '▶', '▲'][dir];
    final tp = TextPainter(text: TextSpan(text: playerEmoji, style: const TextStyle(fontSize: 24)), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, Offset(cx + 2, cy));
    final dp = TextPainter(text: TextSpan(text: dirArrow, style: const TextStyle(fontSize: 10, color: Color(0xAA4ade80))), textDirection: TextDirection.ltr)..layout();
    dp.paint(canvas, Offset(cx + 10, cy + 24));
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) => true;
}
