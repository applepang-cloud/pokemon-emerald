import 'dart:async';
import 'package:flutter/material.dart';
import '../engine/battle.dart';
import '../engine/game_state.dart';
import '../engine/pokemon.dart';
import '../data/moves.dart';
import '../data/types.dart';
import 'widgets.dart';

class BattleScreen extends StatefulWidget {
  final BattleState battle;
  final GameState gameState;
  final void Function(BattleResult) onEnd;
  const BattleScreen({super.key, required this.battle, required this.gameState, required this.onEnd});

  @override State<BattleScreen> createState() => _BattleScreenState();
}

enum BattleMenu { main, fight, bag, party, log }

class _BattleScreenState extends State<BattleScreen> with SingleTickerProviderStateMixin {
  BattleMenu menu = BattleMenu.main;
  List<String> visibleLog = [];
  int logIndex = 0;
  bool animating = false;
  Timer? _logTimer;

  // Auto-advance delay between battle messages (원작 메시지 텀)
  static const _msgDelay = Duration(milliseconds: 900);

  BattleState get b => widget.battle;

  @override
  void initState() {
    super.initState();
    // 인트로 메시지부터 순차 표시
    _advanceLog();
  }

  @override
  void dispose() {
    _logTimer?.cancel();
    super.dispose();
  }

  /// 배틀 로그를 한 줄씩 표시한다. 모든 메시지를 다 보여주면
  /// 결과에 따라 명령 메뉴로 복귀하거나 전투를 종료한다.
  /// (★ 모든 상태 변화는 반드시 setState 안에서 — 예전엔 종료 분기에서
  ///  setState를 안 해 메뉴가 안 떠 화면이 멈췄음)
  void _advanceLog() {
    _logTimer?.cancel();
    final msgs = b.log.messages;
    if (logIndex < msgs.length) {
      setState(() {
        logIndex++;
        visibleLog = msgs.sublist(0, logIndex);
        animating = true;
      });
      _logTimer = Timer(_msgDelay, () {
        if (mounted) _advanceLog();
      });
    } else {
      setState(() {
        animating = false;
        if (b.result == BattleResult.ongoing) menu = BattleMenu.main;
      });
      if (b.result != BattleResult.ongoing) {
        Future.delayed(const Duration(milliseconds: 700), () {
          if (mounted) widget.onEnd(b.result);
        });
      }
    }
  }

  /// 메시지 박스를 탭하면 다음 줄로 즉시 넘어간다 (원작 A버튼 느낌).
  void _skipMessage() {
    if (!animating) return;
    _advanceLog();
  }

  void _doAction(void Function() action) {
    if (animating) return;
    final oldLen = b.log.messages.length;
    action();
    logIndex = oldLen;
    _advanceLog();
  }

  void _useMove(int idx) => _doAction(() => b.executeTurn(playerMoveIdx: idx));
  void _tryRun() => _doAction(() => b.executeTurn(playerMoveIdx: 0, tryRun: true));
  void _throwBall() {
    if (widget.gameState.pokeballs <= 0) return;
    widget.gameState.pokeballs--;
    _doAction(() => b.executeTurn(playerMoveIdx: 0, throwBall: true));
  }
  void _usePotion() {
    if (widget.gameState.potions <= 0) return;
    widget.gameState.potions--;
    _doAction(() => b.executeTurn(playerMoveIdx: 0, useItem: true));
  }
  void _switchMon(int idx) {
    _doAction(() => b.switchPokemon(idx));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1a3a2e), Color(0xFF1a1a2e)]),
      ),
      child: Column(children: [
        _buildBattleField(),
        Expanded(child: _buildBottomPanel()),
      ]),
    );
  }

  Widget _buildBattleField() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      height: 220,
      child: Stack(children: [
        // wild pokemon (top right)
        Positioned(right: 0, top: 0, child: _monPanel(b.wildMon, false)),
        Positioned(right: 20, top: 70, child: Text(b.wildMon.species.emoji, style: const TextStyle(fontSize: 56))),
        // player pokemon (bottom left)
        Positioned(left: 0, bottom: 0, child: _monPanel(b.playerMon, true)),
        Positioned(left: 20, bottom: 50, child: Text(b.playerMon.species.emoji, style: const TextStyle(fontSize: 56))),
        // VS
        const Positioned(left: 0, right: 0, top: 90, child: Center(child: Text('VS', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white24)))),
      ]),
    );
  }

  Widget _monPanel(Pokemon mon, bool isPlayer) {
    return Container(
      width: 170, padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: const Color(0xCC2a2a4a), borderRadius: BorderRadius.circular(8)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(child: Text(mon.nickname, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
          Text('Lv.${mon.level}', style: const TextStyle(fontSize: 11, color: Colors.white70)),
        ]),
        const SizedBox(height: 4),
        HpBar(current: mon.currentHp, max: mon.maxHp, height: 8),
        const SizedBox(height: 2),
        Text('HP ${mon.currentHp}/${mon.maxHp}', style: const TextStyle(fontSize: 9, color: Colors.white54)),
        if (isPlayer) ExpBar(current: mon.exp, max: mon.expToNextLevel()),
        if (mon.status != StatusCondition.none) Text(_statusEmoji(mon.status), style: const TextStyle(fontSize: 10)),
      ]),
    );
  }

  String _statusEmoji(StatusCondition s) {
    switch (s) {
      case StatusCondition.burn: return '🔥화상';
      case StatusCondition.poison: return '☠️독';
      case StatusCondition.badPoison: return '☠️맹독';
      case StatusCondition.paralyze: return '⚡마비';
      case StatusCondition.sleep: return '💤잠듦';
      case StatusCondition.freeze: return '🧊얼음';
      default: return '';
    }
  }

  Widget _buildBottomPanel() {
    if (animating || b.result != BattleResult.ongoing) {
      return _buildMessageBox();
    }
    switch (menu) {
      case BattleMenu.main: return _buildMainMenu();
      case BattleMenu.fight: return _buildFightMenu();
      case BattleMenu.bag: return _buildBagMenu();
      case BattleMenu.party: return _buildPartyMenu();
      case BattleMenu.log: return _buildMainMenu();
    }
  }

  /// 원작 하단 메시지 박스. 애니메이션 중에는 탭으로 다음 줄로 넘어간다.
  Widget _buildMessageBox() {
    final msg = visibleLog.isNotEmpty ? visibleLog.last : '';
    return GestureDetector(
      onTap: _skipMessage,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF20203a),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF4a4a6a), width: 2),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: SingleChildScrollView(
              child: Text(msg, style: const TextStyle(fontSize: 15, height: 1.5)),
            )),
            if (animating)
              const Align(alignment: Alignment.centerRight,
                child: Text('▼ 탭하여 넘기기', style: TextStyle(fontSize: 10, color: Colors.white38))),
          ]),
        ),
      ),
    );
  }

  Widget _buildMainMenu() {
    final prompt = '${b.playerMon.nickname}(은)는 무엇을 할까?';
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // 좌측: 메시지/안내 박스 (원작 좌측 텍스트 영역)
        Expanded(flex: 3, child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF20203a),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF4a4a6a), width: 2),
          ),
          alignment: Alignment.centerLeft,
          child: Text(prompt, style: const TextStyle(fontSize: 14, height: 1.4)),
        )),
        const SizedBox(width: 8),
        // 우측: 커맨드 2x2 (싸우다/가방/포켓몬/도망)
        Expanded(flex: 2, child: GridView.count(
          crossAxisCount: 2, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 1.9,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _menuBtn('⚔️ 싸우다', const Color(0xFFef4444), () => setState(() => menu = BattleMenu.fight)),
            _menuBtn('🎒 가방', const Color(0xFF3b82f6), () => setState(() => menu = BattleMenu.bag)),
            _menuBtn('🔄 포켓몬', const Color(0xFF4ade80), () => setState(() => menu = BattleMenu.party)),
            _menuBtn('🏃 도망', const Color(0xFFfbbf24), _tryRun),
          ],
        )),
      ]),
    );
  }

  Widget _menuBtn(String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(color: color.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8), border: Border.all(color: color, width: 1.5)),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
      ),
    );
  }

  Widget _buildFightMenu() {
    final moves = b.playerMon.moves;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(children: [
        Expanded(child: GridView.count(
          crossAxisCount: 2, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 2.2,
          children: [
            for (int i = 0; i < moves.length; i++) _moveTile(i, moves[i]),
          ],
        )),
        TextButton(onPressed: () => setState(() => menu = BattleMenu.main), child: const Text('← 뒤로', style: TextStyle(color: Colors.white54))),
      ]),
    );
  }

  Widget _moveTile(int idx, String moveId) {
    final move = moveDB[moveId];
    if (move == null) return const SizedBox();
    final typeColor = _typeColor(move.type);
    return GestureDetector(
      onTap: () => _useMove(idx),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: typeColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: typeColor, width: 1.5),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(move.name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: typeColor)),
          const SizedBox(height: 2),
          Row(children: [
            TypeBadge(move.type.name),
            const SizedBox(width: 6),
            if (move.power > 0) Text('위력${move.power}', style: const TextStyle(fontSize: 9, color: Colors.white54)),
          ]),
          Text('PP ${move.pp}/${move.pp}', style: const TextStyle(fontSize: 9, color: Colors.white38)),
        ]),
      ),
    );
  }

  Color _typeColor(PType t) {
    switch (t) {
      case PType.normal: return const Color(0xFFA8A878);
      case PType.fire: return const Color(0xFFF08030);
      case PType.water: return const Color(0xFF6890F0);
      case PType.grass: return const Color(0xFF78C850);
      case PType.electric: return const Color(0xFFF8D030);
      case PType.ice: return const Color(0xFF98D8D8);
      case PType.fighting: return const Color(0xFFC03028);
      case PType.poison: return const Color(0xFFA040A0);
      case PType.ground: return const Color(0xFFE0C068);
      case PType.flying: return const Color(0xFFA890F0);
      case PType.psychic: return const Color(0xFFF85888);
      case PType.bug: return const Color(0xFFA8B820);
      case PType.rock: return const Color(0xFFB8A038);
      case PType.ghost: return const Color(0xFF705898);
      case PType.dragon: return const Color(0xFF7038F8);
      case PType.dark: return const Color(0xFF705848);
      case PType.steel: return const Color(0xFFB8B8D0);
    }
  }

  Widget _buildBagMenu() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(children: [
        const Text('가방', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        _bagItem('🔴 몬스터볼', widget.gameState.pokeballs, '포켓몬 포획', _throwBall),
        const SizedBox(height: 8),
        _bagItem('💊 상처약', widget.gameState.potions, 'HP 20 회복', _usePotion),
        const Spacer(),
        TextButton(onPressed: () => setState(() => menu = BattleMenu.main), child: const Text('← 뒤로', style: TextStyle(color: Colors.white54))),
      ]),
    );
  }

  Widget _bagItem(String label, int count, String desc, VoidCallback onUse) {
    return GestureDetector(
      onTap: count > 0 ? onUse : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: count > 0 ? const Color(0xFF2a2a4a) : const Color(0xFF1a1a2a),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 8),
          Text('×$count', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          const Spacer(),
          Text(desc, style: TextStyle(fontSize: 11, color: count > 0 ? Colors.white54 : Colors.white24)),
        ]),
      ),
    );
  }

  Widget _buildPartyMenu() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(children: [
        const Text('파티', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Expanded(child: ListView(children: [
          for (int i = 0; i < widget.gameState.party.length; i++) _partySlot(i),
        ])),
        TextButton(onPressed: () => setState(() => menu = BattleMenu.main), child: const Text('← 뒤로', style: TextStyle(color: Colors.white54))),
      ]),
    );
  }

  Widget _partySlot(int idx) {
    final mon = widget.gameState.party[idx];
    final isCurrent = mon == b.playerMon;
    final canSwitch = !mon.isFainted && !isCurrent;
    return GestureDetector(
      onTap: canSwitch ? () => _switchMon(idx) : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isCurrent ? const Color(0xFF3a4a5a) : const Color(0xFF2a2a4a),
          borderRadius: BorderRadius.circular(8),
          border: isCurrent ? Border.all(color: const Color(0xFF4ade80)) : null,
        ),
        child: Row(children: [
          Text(mon.species.emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${mon.nickname} Lv.${mon.level}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            HpBar(current: mon.currentHp, max: mon.maxHp, height: 6),
          ])),
          if (isCurrent) const Text('전투중', style: TextStyle(fontSize: 10, color: Color(0xFF4ade80))),
          if (mon.isFainted) const Text('기절', style: TextStyle(fontSize: 10, color: Color(0xFFef4444))),
        ]),
      ),
    );
  }
}
