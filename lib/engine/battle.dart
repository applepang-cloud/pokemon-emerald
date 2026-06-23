import 'dart:math';
import 'pokemon.dart';
import '../data/moves.dart';
import '../data/types.dart';
import '../data/species.dart';

final _rng = Random();

class BattleLog {
  final List<String> messages = [];
  void add(String msg) => messages.add(msg);
  String get last => messages.isEmpty ? '' : messages.last;
}

enum BattleResult { ongoing, win, lose, caught, fled }

class BattleState {
  Pokemon playerMon;
  Pokemon wildMon;
  final List<Pokemon> party;
  final BattleLog log = BattleLog();
  BattleResult result = BattleResult.ongoing;
  bool playerGoesFirst = true;
  int turnNumber = 0;

  BattleState({required this.playerMon, required this.wildMon, required this.party});

  void startBattle() {
    log.add('야생의 ${wildMon.nickname} Lv.${wildMon.level}(이)가 나타났다!');
    playerMon.resetStages();
    wildMon.resetStages();
  }

  void executeTurn({required int playerMoveIdx, bool useItem = false, bool throwBall = false, bool tryRun = false}) {
    turnNumber++;
    if (tryRun) {
      _tryFlee();
      if (result != BattleResult.ongoing) return;
      _wildAttack();
      return;
    }
    if (throwBall) {
      _throwBall();
      if (result != BattleResult.ongoing) return;
      if (!wildMon.isFainted) _wildAttack();
      return;
    }
    if (useItem) {
      _usePotion();
      _wildAttack();
      return;
    }

    final playerMove = playerMon.moves[playerMoveIdx];
    final wildMove = _pickWildMove();
    playerGoesFirst = _calcPriority(playerMove, wildMove);

    if (playerGoesFirst) {
      _executeMove(playerMon, wildMon, playerMove, true);
      if (wildMon.isFainted) { _handleWin(); return; }
      _executeMove(wildMon, playerMon, wildMove, false);
      if (playerMon.isFainted) { _handleLose(); return; }
    } else {
      _executeMove(wildMon, playerMon, wildMove, false);
      if (playerMon.isFainted) { _handleLose(); return; }
      _executeMove(playerMon, wildMon, playerMove, true);
      if (wildMon.isFainted) { _handleWin(); return; }
    }

    _endOfTurn(playerMon);
    if (playerMon.isFainted) { _handleLose(); return; }
    _endOfTurn(wildMon);
    if (wildMon.isFainted) { _handleWin(); return; }
  }

  bool _calcPriority(String pMove, String wMove) {
    final pm = moveDB[pMove];
    final wm = moveDB[wMove];
    bool pPri = pm?.effect == 'PRIORITY';
    bool wPri = wm?.effect == 'PRIORITY';
    if (pPri && !wPri) return true;
    if (wPri && !pPri) return false;
    if (playerMon.stat('spd') != wildMon.stat('spd')) {
      return playerMon.stat('spd') > wildMon.stat('spd');
    }
    return _rng.nextBool();
  }

  String _pickWildMove() {
    final validMoves = wildMon.moves.where((m) => moveDB.containsKey(m)).toList();
    if (validMoves.isEmpty) return 'TACKLE';
    return validMoves[_rng.nextInt(validMoves.length)];
  }

  void _executeMove(Pokemon attacker, Pokemon defender, String moveId, bool isPlayer) {
    final move = moveDB[moveId];
    if (move == null) return;

    if (attacker.status == StatusCondition.sleep) {
      attacker.sleepTurns--;
      if (attacker.sleepTurns <= 0) {
        attacker.status = StatusCondition.none;
        log.add('${attacker.nickname}(은)는 잠에서 깨어났다!');
      } else {
        log.add('${attacker.nickname}(은)는 잠들어 있다...');
        return;
      }
    }
    if (attacker.status == StatusCondition.paralyze && _rng.nextInt(4) == 0) {
      log.add('${attacker.nickname}(은)는 몸이 저려 움직일 수 없다!');
      return;
    }
    if (attacker.status == StatusCondition.freeze) {
      if (_rng.nextInt(5) == 0) {
        attacker.status = StatusCondition.none;
        log.add('${attacker.nickname}(은)는 얼음이 풀렸다!');
      } else {
        log.add('${attacker.nickname}(은)는 얼어붙어 있다!');
        return;
      }
    }

    log.add('${attacker.nickname}의 ${move.name}!');

    if (move.effect == 'NOTHING') {
      log.add('아무 일도 일어나지 않았다!');
      return;
    }
    if (move.effect == 'FLEE') {
      log.add('${attacker.nickname}(은)는 순간이동했다!');
      return;
    }

    if (move.category == MoveCategory.status) {
      _applyStatusMove(attacker, defender, move);
      return;
    }

    int acc = move.accuracy;
    if (acc < 200 && _rng.nextInt(100) >= acc) {
      log.add('${attacker.nickname}의 공격은 빗나갔다!');
      return;
    }

    int damage = _calcDamage(attacker, defender, move);

    int hits = 1;
    if (move.effect == 'HIT_TWICE') hits = 2;
    if (move.effect == 'HIT_2_5') hits = [2, 2, 3, 3, 4, 5][_rng.nextInt(6)];

    int totalDmg = 0;
    for (int i = 0; i < hits; i++) {
      int d = (damage * (_rng.nextInt(16) + 85) ~/ 100).clamp(1, 9999);
      defender.currentHp = max(0, defender.currentHp - d);
      totalDmg += d;
    }
    if (hits > 1) log.add('$hits번 맞았다!');

    if (move.effect?.contains('DRAIN') == true) {
      int heal = totalDmg ~/ 2;
      attacker.currentHp = min(attacker.maxHp, attacker.currentHp + heal);
      log.add('${attacker.nickname}(은)는 체력을 흡수했다!');
    }
    if (move.effect?.contains('RECOIL') == true) {
      int recoil = totalDmg ~/ (move.effect == 'RECOIL_33' ? 3 : 4);
      attacker.currentHp = max(0, attacker.currentHp - recoil);
      log.add('${attacker.nickname}(은)는 반동 데미지를 받았다!');
    }
    if (move.effect == 'SELFDESTRUCT') {
      attacker.currentHp = 0;
      log.add('${attacker.nickname}(은)는 쓰러졌다!');
    }

    _applySecondaryEffect(attacker, defender, move);
  }

  int _calcDamage(Pokemon attacker, Pokemon defender, MoveData move) {
    bool isSpecial = move.category == MoveCategory.special;
    int atkStat = isSpecial ? attacker.stat('spAtk') : attacker.stat('atk');
    int defStat = isSpecial ? defender.stat('spDef') : defender.stat('def');

    double power = move.power.toDouble();
    if (move.effect == 'LEVEL_DAMAGE') return attacker.level;
    if (move.effect == 'HP_SCALE') power = (150.0 * attacker.currentHp / attacker.maxHp);
    if (move.effect == 'FLAIL') {
      double ratio = attacker.currentHp / attacker.maxHp;
      if (ratio > 0.6875) power = 20;
      else if (ratio > 0.3542) power = 40;
      else if (ratio > 0.2083) power = 80;
      else if (ratio > 0.1042) power = 100;
      else if (ratio > 0.0417) power = 150;
      else power = 200;
    }

    double damage = ((2.0 * attacker.level / 5.0 + 2.0) * power * atkStat / defStat / 50.0 + 2.0);

    double stab = (move.type == attacker.species.type1 || move.type == attacker.species.type2) ? 1.5 : 1.0;
    double eff = dualTypeEffectiveness(move.type, defender.species.type1, defender.species.type2);

    if (eff > 1.0) log.add('효과가 굉장했다!');
    else if (eff > 0 && eff < 1.0) log.add('효과가 별로인 듯하다...');
    else if (eff == 0) { log.add('효과가 없는 듯하다...'); return 0; }

    bool crit = move.effect?.contains('CRIT') == true ? _rng.nextInt(8) == 0 : _rng.nextInt(16) == 0;
    double critMul = crit ? 2.0 : 1.0;
    if (crit) log.add('급소에 맞았다!');

    return max(1, (damage * stab * eff * critMul).toInt());
  }

  void _applyStatusMove(Pokemon attacker, Pokemon defender, MoveData move) {
    final eff = move.effect ?? '';
    if (eff.contains('ATK_UP2')) { _changeStat(attacker, 'atk', 2); }
    else if (eff.contains('ATK_DEF_UP')) { _changeStat(attacker, 'atk', 1); _changeStat(attacker, 'def', 1); }
    else if (eff.contains('ATK_SPD_UP')) { _changeStat(attacker, 'atk', 1); _changeStat(attacker, 'spd', 1); }
    else if (eff.contains('SPA_SPD_UP')) { _changeStat(attacker, 'spAtk', 1); _changeStat(attacker, 'spDef', 1); }
    else if (eff.contains('SPA_UP')) { _changeStat(attacker, 'spAtk', 1); }
    else if (eff.contains('ATK_UP')) { _changeStat(attacker, 'atk', 1); }
    else if (eff.contains('DEF_UP2')) { _changeStat(attacker, 'def', 2); }
    else if (eff.contains('DEF_UP')) { _changeStat(attacker, 'def', 1); }
    else if (eff.contains('SPD_UP2')) { _changeStat(attacker, 'spd', 2); }
    else if (eff.contains('EVA_UP')) { _changeStat(attacker, 'eva', 1); }
    else if (eff.contains('ATK_DOWN')) { _changeStat(defender, 'atk', -1); }
    else if (eff.contains('DEF_DOWN2')) { _changeStat(defender, 'def', -2); }
    else if (eff.contains('DEF_DOWN')) { _changeStat(defender, 'def', -1); }
    else if (eff.contains('SPD_DOWN2')) { _changeStat(defender, 'spd', -2); }
    else if (eff.contains('SPD_DOWN')) { _changeStat(defender, 'spd', -1); }
    else if (eff.contains('ACC_DOWN')) { _changeStat(defender, 'acc', -1); }
    else if (eff == 'CRIT_BOOST') { log.add('${attacker.nickname}(은)는 급소율이 올랐다!'); }
    else if (eff == 'PARALYZE') { _inflictStatus(defender, StatusCondition.paralyze); }
    else if (eff == 'SLEEP') { _inflictStatus(defender, StatusCondition.sleep); }
    else if (eff == 'POISON') { _inflictStatus(defender, StatusCondition.poison); }
    else if (eff == 'BAD_POISON') { _inflictStatus(defender, StatusCondition.badPoison); }
    else if (eff == 'CONFUSE') { log.add('${defender.nickname}(은)는 혼란에 빠졌다!'); }
    else if (eff == 'LEECH_SEED') { log.add('${defender.nickname}에게 씨를 뿌렸다!'); }
    else if (eff == 'PROTECT') { log.add('${attacker.nickname}(은)는 방어 자세를 취했다!'); }
    else if (eff == 'REST') {
      attacker.currentHp = attacker.maxHp;
      attacker.status = StatusCondition.sleep;
      attacker.sleepTurns = 3;
      log.add('${attacker.nickname}(은)는 잠을 자기 시작했다!');
    }
    else if (eff == 'HEAL_HALF') {
      int heal = attacker.maxHp ~/ 2;
      attacker.currentHp = min(attacker.maxHp, attacker.currentHp + heal);
      log.add('${attacker.nickname}(은)는 체력을 회복했다!');
    }
    else if (eff == 'FLEE_WILD') { log.add('야생 포켓몬이 도망갔다!'); }
  }

  void _changeStat(Pokemon mon, String stat, int stages) {
    int old = mon.statStages[stat] ?? 0;
    int nw = (old + stages).clamp(-6, 6);
    mon.statStages[stat] = nw;
    if (nw > old) log.add('${mon.nickname}의 ${_statName(stat)}(이)가 올랐다!');
    else if (nw < old) log.add('${mon.nickname}의 ${_statName(stat)}(이)가 떨어졌다!');
    else log.add('${mon.nickname}의 ${_statName(stat)}(은)는 더 이상 변하지 않는다!');
  }

  String _statName(String s) {
    switch (s) {
      case 'atk': return '공격';
      case 'def': return '방어';
      case 'spAtk': return '특수공격';
      case 'spDef': return '특수방어';
      case 'spd': return '스피드';
      case 'acc': return '명중률';
      case 'eva': return '회피율';
      default: return s;
    }
  }

  void _inflictStatus(Pokemon target, StatusCondition sc) {
    if (target.status != StatusCondition.none) {
      log.add('${target.nickname}에게는 효과가 없었다!');
      return;
    }
    if (sc == StatusCondition.sleep) {
      target.sleepTurns = _rng.nextInt(3) + 1;
    }
    target.status = sc;
    switch (sc) {
      case StatusCondition.burn: log.add('${target.nickname}(은)는 화상을 입었다!');
      case StatusCondition.poison: log.add('${target.nickname}(은)는 독에 걸렸다!');
      case StatusCondition.badPoison: log.add('${target.nickname}(은)는 맹독에 걸렸다!');
      case StatusCondition.paralyze: log.add('${target.nickname}(은)는 마비되었다!');
      case StatusCondition.sleep: log.add('${target.nickname}(은)는 잠들어 버렸다!');
      case StatusCondition.freeze: log.add('${target.nickname}(은)는 얼어붙었다!');
      default: break;
    }
  }

  void _applySecondaryEffect(Pokemon attacker, Pokemon defender, MoveData move) {
    final eff = move.effect ?? '';
    if (eff.contains('BURN_10') && _rng.nextInt(10) == 0) _inflictStatus(defender, StatusCondition.burn);
    if (eff.contains('PARALYZE_10') && _rng.nextInt(10) == 0) _inflictStatus(defender, StatusCondition.paralyze);
    if (eff.contains('PARALYZE_30') && _rng.nextInt(10) < 3) _inflictStatus(defender, StatusCondition.paralyze);
    if (eff.contains('FREEZE_10') && _rng.nextInt(10) == 0) _inflictStatus(defender, StatusCondition.freeze);
    if (eff.contains('POISON_30') && _rng.nextInt(10) < 3) _inflictStatus(defender, StatusCondition.poison);
    if (eff.contains('CONFUSE_10') && _rng.nextInt(10) == 0) log.add('${defender.nickname}(은)는 혼란에 빠졌다!');
    if (eff.contains('CONFUSE_20') && _rng.nextInt(5) == 0) log.add('${defender.nickname}(은)는 혼란에 빠졌다!');
    if (eff.contains('FLINCH_30') && _rng.nextInt(10) < 3) {} // flinch handled separately
    if (eff.contains('DEF_DOWN_10') && _rng.nextInt(10) == 0) _changeStat(defender, 'def', -1);
    if (eff.contains('DEF_DOWN_20') && _rng.nextInt(5) == 0) _changeStat(defender, 'def', -1);
    if (eff.contains('DEF_DOWN_30') && _rng.nextInt(10) < 3) _changeStat(defender, 'def', -1);
    if (eff.contains('SPDEF_DOWN_10') && _rng.nextInt(10) == 0) _changeStat(defender, 'spDef', -1);
    if (eff.contains('SPDEF_DOWN_20') && _rng.nextInt(5) == 0) _changeStat(defender, 'spDef', -1);
    if (eff.contains('SPD_DOWN_10') && _rng.nextInt(10) == 0) _changeStat(defender, 'spd', -1);
    if (eff.contains('ACC_DOWN_30') && _rng.nextInt(10) < 3) _changeStat(defender, 'acc', -1);
    if (eff.contains('ATK_UP_10') && _rng.nextInt(10) == 0) _changeStat(attacker, 'atk', 1);
    if (eff.contains('ATK_UP_20') && _rng.nextInt(5) == 0) _changeStat(attacker, 'atk', 1);
    if (eff.contains('ALL_UP_10') && _rng.nextInt(10) == 0) {
      for (final s in ['atk','def','spAtk','spDef','spd']) _changeStat(attacker, s, 1);
    }
  }

  void _endOfTurn(Pokemon mon) {
    if (mon.isFainted) return;
    switch (mon.status) {
      case StatusCondition.burn:
        int dmg = max(1, mon.maxHp ~/ 8);
        mon.currentHp = max(0, mon.currentHp - dmg);
        log.add('${mon.nickname}(은)는 화상 데미지를 받았다!');
      case StatusCondition.poison:
        int dmg = max(1, mon.maxHp ~/ 8);
        mon.currentHp = max(0, mon.currentHp - dmg);
        log.add('${mon.nickname}(은)는 독 데미지를 받았다!');
      case StatusCondition.badPoison:
        mon.badPoisonCounter++;
        int dmg = max(1, mon.maxHp * mon.badPoisonCounter ~/ 16);
        mon.currentHp = max(0, mon.currentHp - dmg);
        log.add('${mon.nickname}(은)는 독 데미지를 받았다!');
      default: break;
    }
  }

  void _handleWin() {
    log.add('야생의 ${wildMon.nickname}(은)는 쓰러졌다!');
    int expGain = (wildMon.species.expYield * wildMon.level) ~/ 7;
    playerMon.exp += expGain;
    log.add('${playerMon.nickname}(은)는 ${expGain}의 경험치를 얻었다!');
    bool leveled = true;
    while (leveled) {
      leveled = playerMon.tryLevelUp();
      if (leveled) log.add('${playerMon.nickname}(은)는 레벨 ${playerMon.level}(으)로 올랐다!');
    }
    result = BattleResult.win;
  }

  void _handleLose() {
    log.add('${playerMon.nickname}(은)는 쓰러졌다!');
    final next = party.indexWhere((p) => !p.isFainted && p != playerMon);
    if (next >= 0) {
      playerMon = party[next];
      log.add('가라! ${playerMon.nickname}!');
      playerMon.resetStages();
    } else {
      log.add('눈앞이 깜깜해졌다...');
      result = BattleResult.lose;
    }
  }

  void _tryFlee() {
    int a = playerMon.stat('spd');
    int b = wildMon.stat('spd');
    int odds = ((a * 128 ~/ max(1, b)) + 30 * turnNumber) % 256;
    if (_rng.nextInt(256) < odds || a > b) {
      log.add('무사히 도망쳤다!');
      result = BattleResult.fled;
    } else {
      log.add('도망칠 수 없었다!');
    }
  }

  void _throwBall() {
    int a = (3 * wildMon.maxHp - 2 * wildMon.currentHp) * wildMon.species.catchRate ~/ (3 * wildMon.maxHp);
    double statusBonus = 1.0;
    if (wildMon.status == StatusCondition.sleep || wildMon.status == StatusCondition.freeze) statusBonus = 2.0;
    else if (wildMon.status != StatusCondition.none) statusBonus = 1.5;
    a = (a * statusBonus).round().clamp(1, 255);

    int shakes = 0;
    for (int i = 0; i < 4; i++) {
      if (_rng.nextInt(256) < a) shakes++;
      else break;
    }

    if (shakes == 4) {
      log.add('잡았다! ${wildMon.nickname}(을)를 잡았다!');
      wildMon.isWild = false;
      if (party.length < 6) party.add(wildMon);
      result = BattleResult.caught;
    } else {
      final msgs = ['어라?! 볼에서 빠져나왔다!', '아! 거의 잡을 뻔했는데!', '아깝다! 조금만 더...'];
      log.add(msgs[min(shakes, msgs.length - 1)]);
    }
  }

  void switchPokemon(int partyIdx) {
    if (partyIdx < 0 || partyIdx >= party.length) return;
    if (party[partyIdx].isFainted) return;
    if (party[partyIdx] == playerMon) return;
    log.add('돌아와! ${playerMon.nickname}!');
    playerMon.resetStages();
    playerMon = party[partyIdx];
    playerMon.resetStages();
    log.add('가라! ${playerMon.nickname}!');
    _wildAttack();
  }

  void _wildAttack() {
    if (wildMon.isFainted || result != BattleResult.ongoing) return;
    final move = _pickWildMove();
    _executeMove(wildMon, playerMon, move, false);
    if (playerMon.isFainted) _handleLose();
    _endOfTurn(playerMon);
    if (playerMon.isFainted) _handleLose();
    _endOfTurn(wildMon);
  }

  void _usePotion() {
    int heal = 20;
    playerMon.currentHp = min(playerMon.maxHp, playerMon.currentHp + heal);
    log.add('상처약을 사용했다! ${playerMon.nickname}의 HP가 회복되었다!');
  }
}
