import 'dart:math' as math;
import 'dart:ui' show Offset;
import 'formation.dart';
import 'skill_catalog.dart';

/// In-progress Dart port of the browser match simulation.
/// Coordinates are normalized to the pitch: x goal-to-goal, y sideline-to-sideline.
class SoloMatchEngine {
  SoloMatchEngine({
    this.homeFormation = '4-3-3',
    this.awayFormation = '4-4-2',
    this.skillByPosition = const <String, List<String>>{},
    this.homeRoster = const <Map<String, dynamic>>[],
    this.awayRoster = const <Map<String, dynamic>>[],
    this.playerOverall = 75,
    this.awayOverall = 75,
    this.aiDifficulty = 'amateur',
    this.durationSeconds = 120,
  }) : _random = math.Random() {
    _kickoff(homeStarts: true);
  }

  final String homeFormation;
  final String awayFormation;
  final Map<String, List<String>> skillByPosition;
  final List<Map<String, dynamic>> homeRoster;
  final List<Map<String, dynamic>> awayRoster;
  final double playerOverall;
  final double awayOverall;
  final String aiDifficulty;
  final double durationSeconds;
  List<String> get _activeSkills {
    return _skillsForSlot(TeamSide.home, homeControlledSlot);
  }

  List<String> _skillsForSlot(TeamSide side, int slot) {
    final formation = side == TeamSide.home ? homeFormation : awayFormation;
    final position =
        (formations[formation] ?? formations['4-3-3']!)[slot].position;
    final loadout = side == TeamSide.home
        ? skillByPosition
        : const <String, List<String>>{};
    final exact = loadout[position];
    if (exact != null && exact.isNotEmpty) return exact.take(3).toList();
    final bucket = _skillBucket(position);
    final sibling = _rolePositions[bucket]!
        .expand(
            (siblingPosition) => loadout[siblingPosition] ?? const <String>[])
        .toSet()
        .toList();
    if (sibling.isNotEmpty) return sibling.take(3).toList();
    final player = _rosterPlayer(side, slot);
    final playerId = player['id']?.toString() ?? '${side.name}_$slot';
    final fallbackRating = side == TeamSide.home ? playerOverall : awayOverall;
    final attrs = player['attributes'] is Map
        ? Map<String, dynamic>.from(player['attributes'] as Map)
        : <String, dynamic>{
            'pace': fallbackRating,
            'shooting': fallbackRating,
            'passing': fallbackRating,
            'dribbling': fallbackRating,
            'defending': fallbackRating,
            'physical': fallbackRating,
          };
    final pool =
        mobileSkillCatalog.where((skill) => skill['role'] == bucket).toList();
    if (pool.length <= 3)
      return pool.map((skill) => skill['id']! as String).toList();
    final seed = _skillHash('${playerId}_$position');
    final scored = <({String id, double score, int order})>[];
    for (var i = 0; i < pool.length; i++) {
      final skill = pool[i];
      final affinity = skill['affinity'] as List<dynamic>? ?? const [];
      final statAvg = affinity.isEmpty
          ? 70.0
          : affinity.fold<double>(
                  0,
                  (sum, key) =>
                      sum +
                      ((attrs[key.toString()] as num?)?.toDouble() ?? 70)) /
              affinity.length;
      final shift = (i * 3) & 31;
      final shifted = _signed32(seed) >> shift;
      final remainder = shifted - (shifted ~/ 9) * 9; // JS signed remainder
      final jitter = remainder * .45;
      scored
          .add((id: skill['id']! as String, score: statAvg + jitter, order: i));
    }
    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(3).map((item) => item.id).toList();
  }

  int _skillHash(String value) {
    var hash = 2166136261;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = _signed32(hash * 16777619);
    }
    return hash.abs();
  }

  int _signed32(num value) {
    final unsigned = value.toInt() & 0xffffffff;
    return unsigned >= 0x80000000 ? unsigned - 0x100000000 : unsigned;
  }

  Map<String, dynamic> _rosterPlayer(TeamSide side, int slot) {
    final roster = side == TeamSide.home ? homeRoster : awayRoster;
    if (roster.isEmpty) return const {};
    final starters =
        roster.where((player) => player['isStarter'] == true).take(11).toList();
    final selected =
        starters.length == 11 ? starters : roster.take(11).toList();
    return slot < selected.length ? selected[slot] : selected.first;
  }

  double _attribute(TeamSide side, int slot, String key) {
    final player = _rosterPlayer(side, slot);
    final attrs = player['attributes'];
    final value = attrs is Map ? attrs[key] : null;
    if (value is num) return value.toDouble();
    return side == TeamSide.home ? playerOverall : awayOverall;
  }

  double _carrierSpeed(TeamSide side, int slot, double stamina, bool hasBall,
      {bool sprinting = false}) {
    final skills = _skillsForSlot(side, slot);
    final pace = _attribute(side, slot, 'pace');
    final dribbling = _attribute(side, slot, 'dribbling');
    var skillSpeed = 1.0;
    if (sprinting && stamina > 6) {
      if (skills.contains('wg_speedster')) skillSpeed += .09;
      if (skills.contains('st_counter_burst')) skillSpeed += .08;
      if (skills.contains('fb_overlap_turbo')) skillSpeed += .07;
      if (skills.contains('cam_rapid_wing')) skillSpeed += .07;
      if (skills.contains('wg_first_step')) skillSpeed += .06;
    }
    if (skills.contains('fb_quick_recovery')) skillSpeed += .04;
    return (sprinting && stamina > 6 ? 9.4 : 6.7) *
        (.88 + pace / 100 * .24) *
        (stamina < 15 ? .82 : 1.0) *
        (hasBall ? .91 + dribbling / 100 * .05 : 1.0) *
        skillSpeed;
  }

  double get _sprintDiscipline => switch (aiDifficulty) {
        'beginner' => .45,
        'semi-pro' => .76,
        'professional' => .88,
        'legendary' => .96,
        _ => .62,
      };

  double _staminaDrain(TeamSide side, int slot) {
    final skills = _skillsForSlot(side, slot);
    var multiplier = 1.0;
    if (skills.contains('mid_engine')) multiplier *= .70;
    if (skills.contains('cb_bruiser')) multiplier *= .74;
    if (skills.contains('fb_overlap_turbo')) multiplier *= .80;
    if (skills.contains('wg_first_step')) multiplier *= .82;
    return multiplier;
  }

  double _pickupSkillReach(List<String> skills) {
    var reach = 0.0;
    if (skills.contains('st_poacher')) reach += .30;
    if (skills.contains('cb_interceptor')) reach += .28;
    if (skills.contains('cam_first_touch')) reach += .26;
    if (skills.contains('mid_ball_winner')) reach += .22;
    if (skills.contains('fb_quick_recovery')) reach += .16;
    return reach;
  }

  bool _hasSkill(String id) => _activeSkills.contains(id);

  Map<String, double> get _aiStrategy => switch (aiDifficulty) {
        'beginner' => {
            'interval': .72,
            'passError': .22,
            'shotError': .26,
            'through': .12,
            'shootRange': 19,
            'pressRadius': 9.5,
            'tackleTiming': .28,
          },
        'semi-pro' => {
            'interval': .36,
            'passError': .10,
            'shotError': .13,
            'through': .48,
            'shootRange': 25,
            'pressRadius': 16.0,
            'tackleTiming': .64,
          },
        'professional' => {
            'interval': .24,
            'passError': .06,
            'shotError': .08,
            'through': .70,
            'shootRange': 27,
            'pressRadius': 19.5,
            'tackleTiming': .80,
          },
        'legendary' => {
            'interval': .15,
            'passError': .03,
            'shotError': .045,
            'through': .88,
            'shootRange': 29,
            'pressRadius': 23.0,
            'tackleTiming': .92,
          },
        _ => {
            'interval': .52,
            'passError': .15,
            'shotError': .19,
            'through': .28,
            'shootRange': 22,
            'pressRadius': 12.5,
            'tackleTiming': .45,
          },
      };

  List<String> _awaySkillsForSlot(int slot) =>
      _skillsForSlot(TeamSide.away, slot);

  static const _rolePositions = <String, List<String>>{
    'GK': ['GK'],
    'CB': ['CB'],
    'FB': ['LB', 'RB', 'LWB', 'RWB'],
    'MID_DEF': ['CDM', 'CM'],
    'MID_ATK': ['CAM', 'LM', 'RM'],
    'WINGER': ['LW', 'RW'],
    'STRIKER': ['ST'],
  };

  String _skillBucket(String position) {
    for (final entry in _rolePositions.entries) {
      if (entry.value.contains(position)) return entry.key;
    }
    return 'STRIKER';
  }

  final math.Random _random;
  Offset player = const Offset(.5, .5);
  Offset playerVelocity = Offset.zero;
  Offset playerFacing = const Offset(1, 0);
  Offset movementIntent = Offset.zero;
  double playerStamina = 100;
  double opponentStamina = 100;
  final List<double> _homeStaminaBySlot = List<double>.filled(11, 100);
  final List<double> _awayStaminaBySlot = List<double>.filled(11, 100);
  final List<int> _homeYellowCards = List<int>.filled(11, 0);
  final List<int> _awayYellowCards = List<int>.filled(11, 0);
  final Set<int> _homeSentOff = <int>{};
  final Set<int> _awaySentOff = <int>{};
  Offset ball = const Offset(.5, .5);
  Offset ballVelocity = Offset.zero;
  double ballHeight = .22;
  double ballVerticalVelocity = 0;
  double ballSpin = 0;
  double _pickupCooldown = 0;
  double _tackleCooldown = 0;
  double _aiTackleCooldown = 0;
  double _slideCooldown = 0;
  double _slideTimer = 0;
  TeamSide? _keeperPossession;
  double _keeperHoldSeconds = 0;
  double _homeKeeperDiveTimer = 0;
  double _awayKeeperDiveTimer = 0;
  double _homeKeeperDiveSign = 0;
  double _awayKeeperDiveSign = 0;
  double get homeKeeperDiveProgress =>
      (_homeKeeperDiveTimer / .55) * _homeKeeperDiveSign;
  double get awayKeeperDiveProgress =>
      (_awayKeeperDiveTimer / .55) * _awayKeeperDiveSign;
  TeamSide? _lastKickSide;
  Offset opponent = const Offset(.5, .5);
  Offset opponentVelocity = Offset.zero;
  final List<Offset> teammates = [];
  final List<Offset> otherOpponents = [];
  final List<Offset> teammateVelocities = [];
  final List<Offset> opponentSupportVelocities = [];
  final List<int> teammateSlots = [];
  final List<int> opponentSupportSlots = [];
  int homeScore = 0;
  int awayScore = 0;
  int lastGoal = 0; // 1 = home, -1 = away, 0 = none
  bool _homePossession = false;
  bool _awayPossession = false;
  double _aiDecisionTimer = 0;
  double elapsedSeconds = 0;
  int _stoppageMinutes = 1;
  bool _stoppageEventRecorded = false;
  int half = 1;
  String phase = 'KICKOFF';
  double _kickoffDelay = 1.3;
  double _phaseTimer = 0;
  String? _restartType;
  TeamSide? _restartSide;
  Offset _restartPoint = Offset.zero;
  TeamSide _nextKickoffSide = TeamSide.home;
  bool get isFinished => phase == 'FULLTIME';
  String? get phaseLabel => switch (phase) {
        'HALFTIME' => 'HALF TIME',
        'GOAL_SCORED' => 'GOAL!',
        'FOUL' => 'FREE KICK',
        'PENALTY' => 'PENALTY KICK',
        'OUT_OF_BOUNDS' => switch (_restartType) {
            'throw_in' => 'THROW IN',
            'goal_kick' => 'GOAL KICK',
            'corner' => 'CORNER KICK',
            _ => null,
          },
        _ => null,
      };
  int homeControlledSlot = 9;
  int awayControlledSlot = 9;
  final List<Map<String, dynamic>> events = [];
  int _shotCount = 0;
  int _passCount = 0;
  int get shots => _shotCount;
  int aiShots = 0;
  int get passes => _passCount;
  int tackles = 0;
  int aiTackles = 0;
  int aiPasses = 0;
  int homePassesCompleted = 0;
  int awayPassesCompleted = 0;
  TeamSide? _lastPassSide;
  double _lastPassTime = -100;
  int saves = 0;
  int homeCorners = 0;
  int awayCorners = 0;
  int get corners => homeCorners + awayCorners;
  int throwIns = 0;
  int goalKicks = 0;
  int homeFouls = 0;
  int awayFouls = 0;
  List<Offset> get homePlayers => [player, ...teammates];
  List<Offset> get awayPlayers => [opponent, ...otherOpponents];
  int get homeKeeperSceneIndex =>
      homeControlledSlot == 0 ? 0 : teammateSlots.indexOf(0) + 1;
  int get awayKeeperSceneIndex =>
      awayControlledSlot == 0 ? 0 : opponentSupportSlots.indexOf(0) + 1;

  List<Offset> _lineup(String formation, TeamSide side,
          {required bool hasPossession, bool kickoff = true}) =>
      List<Offset>.generate(
          11,
          (slot) => dynamicFormationAnchor(
                formation: formation,
                slotIndex: slot,
                side: side,
                ball: ball,
                hasPossession: hasPossession,
                kickoff: kickoff,
              ));

  void update(double elapsed, Offset movement,
      {bool sprint = false, bool pressure = false}) {
    final dt = elapsed.clamp(0.0, .05).toDouble();
    movementIntent = movement;
    lastGoal = 0;
    if (isFinished) return;
    if (phase == 'HALFTIME') {
      _phaseTimer = math.max(0, _phaseTimer - dt);
      if (_phaseTimer == 0) {
        half = 2;
        _kickoff(homeStarts: false);
      }
      return;
    }
    if (phase == 'GOAL_SCORED') {
      _phaseTimer = math.max(0, _phaseTimer - dt);
      if (_phaseTimer == 0)
        _kickoff(homeStarts: _nextKickoffSide == TeamSide.home);
      return;
    }
    if (phase == 'OUT_OF_BOUNDS' || phase == 'FOUL' || phase == 'PENALTY') {
      _phaseTimer = math.max(0, _phaseTimer - dt);
      if (_phaseTimer == 0) _executeRestart();
      return;
    }
    if (_kickoffDelay > 0) {
      _kickoffDelay = math.max(0, _kickoffDelay - dt);
      if (_kickoffDelay == 0) phase = 'PLAYING';
      return;
    }
    final halfEnd = durationSeconds * (half == 1 ? .5 : 1.0);
    final stoppageSeconds =
        durationSeconds * math.min(_stoppageMinutes, 4) / 90;
    if (elapsedSeconds >= halfEnd && !_stoppageEventRecorded) {
      _stoppageEventRecorded = true;
      events.add(_phaseEvent('stoppage_time', half == 1 ? 45 : 90,
          'Added time: ${math.min(_stoppageMinutes, 4)} minute'));
    }
    if (elapsedSeconds >= halfEnd + stoppageSeconds) {
      if (half == 1) {
        half = 1;
        phase = 'HALFTIME';
        _phaseTimer = 2.8;
        events.add(_phaseEvent('halftime', 45, 'Half time'));
        _stoppageMinutes = 1;
        _stoppageEventRecorded = false;
      } else {
        phase = 'FULLTIME';
        events.add(_phaseEvent('fulltime', 90, 'Full time'));
      }
      return;
    }
    phase = 'PLAYING';
    elapsedSeconds += dt;
    _pickupCooldown = math.max(0, _pickupCooldown - dt);
    _tackleCooldown = math.max(0, _tackleCooldown - dt);
    _aiTackleCooldown = math.max(0, _aiTackleCooldown - dt);
    _slideCooldown = math.max(0, _slideCooldown - dt);
    _homeKeeperDiveTimer = math.max(0, _homeKeeperDiveTimer - dt);
    _awayKeeperDiveTimer = math.max(0, _awayKeeperDiveTimer - dt);
    final playerHasBall = _homePossession;
    if (_slideTimer > 0) {
      _advanceHomeSlide(dt);
      if (phase != 'PLAYING') return;
    } else {
      _moveHomePlayer(dt, movement, sprint, playerHasBall);
    }

    // The nearest away outfielder is assigned to press; other players keep their
    // formation support movement instead of all chasing the same point.
    final pressingTarget = _homePossession
        ? _leadPoint(player, playerVelocity, .2)
        : _leadPoint(ball, ballVelocity, .2);
    if (!_awayPossession) _selectNearestAwayDefender(pressingTarget);
    final pressDistance = _meterDistance(opponent, pressingTarget);
    final shouldPress =
        !_awayPossession && pressDistance < _aiStrategy['pressRadius']!;
    final defensiveAnchor = _lineup(awayFormation, TeamSide.away,
        hasPossession: false, kickoff: false)[awayControlledSlot];
    final movementTarget = shouldPress ? pressingTarget : defensiveAnchor;
    final toBall = movementTarget - opponent;
    final distance = toBall.distance;
    if (distance > .04) {
      final sprinting =
          shouldPress && pressDistance > 4.5 && opponentStamina > 25;
      final aiStep = _acceleratedMove(
        opponent,
        opponentVelocity,
        Offset(toBall.dx / distance, toBall.dy / distance),
        dt,
        maxSpeed: _carrierSpeed(
            TeamSide.away, awayControlledSlot, opponentStamina, _awayPossession,
            sprinting: sprinting),
        acceleration: 10.5,
      );
      opponent = aiStep.position;
      opponentVelocity = aiStep.velocity;
      opponentStamina = sprinting && aiStep.velocity.distance > 7.2
          ? math.max(
              0,
              opponentStamina -
                  9 * _staminaDrain(TeamSide.away, awayControlledSlot) * dt)
          : math.min(100, opponentStamina + 8 * dt);
      _awayStaminaBySlot[awayControlledSlot] = opponentStamina;
    }
    if (_pickupCooldown <= 0 && _keeperPossession == null) {
      if (pressure &&
          _awayPossession &&
          _tackleCooldown <= 0 &&
          _meterDistance(player, opponent) < 2.9) {
        final won = _attemptStandingTackle();
        if (!won) _tackleCooldown = .65;
      }
      final aiContactDistance = _meterDistance(opponent, player);
      if (_homePossession &&
          _aiTackleCooldown <= 0 &&
          aiContactDistance < 1.85 &&
          _random.nextDouble() < _aiStrategy['tackleTiming']! * dt * 5.2) {
        _attemptStandingAITackle();
      }
      if (!_homePossession &&
          !_awayPossession &&
          _meterDistance(player, ball) <
              (_hasSkill('st_poacher') ? 1.45 : 1.15)) {
        _homePossession = true;
        _awayPossession = false;
      } else if (!_homePossession &&
          !_awayPossession &&
          _meterDistance(opponent, ball) < 1.15) {
        _awayPossession = true;
        _homePossession = false;
      }
    }
    if (_keeperPossession != null) {
      _keeperHoldSeconds += dt;
      final keeper = _positionForSlot(_keeperPossession!, 0);
      ball = keeper;
      ballHeight = 1.05;
      ballVelocity = Offset.zero;
      if (_keeperHoldSeconds >= 1.35) _distributeFromKeeper();
      _moveSupportPlayers(
          teammates, homeFormation, TeamSide.home, _homePossession, dt,
          pressTeammate: pressure);
      _moveSupportPlayers(
          otherOpponents, awayFormation, TeamSide.away, _awayPossession, dt);
      _checkGoal();
      return;
    }
    _moveSupportPlayers(
        teammates, homeFormation, TeamSide.home, _homePossession, dt,
        pressTeammate: pressure);
    _moveSupportPlayers(
        otherOpponents, awayFormation, TeamSide.away, _awayPossession, dt);
    if (_homePossession) {
      _attachBallToCarrier(player, playerVelocity, 1);
    } else if (_awayPossession) {
      final kicked = _advanceAIDecision(dt);
      if (!kicked) {
        final nearestDefender = _nearestHomePlayer(opponent);
        final defenderDistance = nearestDefender == null
            ? 99.0
            : _meterDistance(nearestDefender, opponent);
        final aiSprinting = defenderDistance > 7 &&
            opponentStamina > 25 &&
            _random.nextDouble() < _sprintDiscipline;
        var steerX = -opponent.dx * 105;
        var steerY = (.5 - opponent.dy) * 68 * .45;
        if (nearestDefender != null && defenderDistance < 7.5) {
          steerY += opponent.dy >= nearestDefender.dy ? 9 : -9;
        }
        final steerLength = math.sqrt(steerX * steerX + steerY * steerY);
        if (steerLength > .001) {
          steerX /= steerLength;
          steerY /= steerLength;
        }
        final target = Offset(
            opponent.dx + steerX * 6 / 105, opponent.dy + steerY * 6 / 68);
        final aiStep = _acceleratedMove(
          opponent,
          opponentVelocity,
          target - opponent,
          dt,
          maxSpeed: _carrierSpeed(
              TeamSide.away, awayControlledSlot, opponentStamina, true,
              sprinting: aiSprinting),
          acceleration: 10.5,
        );
        opponent = aiStep.position;
        opponentVelocity = aiStep.velocity;
        opponentStamina = aiSprinting
            ? math.max(
                0,
                opponentStamina -
                    9 * _staminaDrain(TeamSide.away, awayControlledSlot) * dt)
            : math.min(100, opponentStamina + 8 * dt);
        _awayStaminaBySlot[awayControlledSlot] = opponentStamina;
        _attachBallToCarrier(opponent, opponentVelocity, -1);
      }
    } else {
      _stepFreeBall(dt);
    }
    _checkGoal();
  }

  void _moveHomePlayer(
      double dt, Offset direction, bool wantsSprint, bool hasBall) {
    if (_homeSentOff.contains(homeControlledSlot)) {
      playerVelocity = Offset.zero;
      return;
    }
    final sprinting =
        wantsSprint && direction.distance > .15 && playerStamina > 5;
    final pace = _attribute(TeamSide.home, homeControlledSlot, 'pace');
    final dribbling =
        _attribute(TeamSide.home, homeControlledSlot, 'dribbling');
    var skillSpeed = 1.0;
    final skills = _activeSkills;
    if (sprinting && playerStamina > 6) {
      if (skills.contains('wg_speedster')) skillSpeed += .09;
      if (skills.contains('st_counter_burst')) skillSpeed += .08;
      if (skills.contains('fb_overlap_turbo')) skillSpeed += .07;
      if (skills.contains('cam_rapid_wing')) skillSpeed += .07;
      if (skills.contains('wg_first_step')) skillSpeed += .06;
    }
    if (skills.contains('fb_quick_recovery')) skillSpeed += .04;
    final speed = (sprinting && playerStamina > 6 ? 9.4 : 6.7) *
        (.88 + pace / 100 * .24) *
        (playerStamina < 15 ? .82 : 1.0) *
        (hasBall ? .91 + dribbling / 100 * .05 : 1.0) *
        skillSpeed;
    final step = _acceleratedMove(
      player,
      playerVelocity,
      direction,
      dt,
      maxSpeed: speed,
      acceleration: hasBall ? 10.5 : 13.0,
    );
    player = step.position;
    playerVelocity = step.velocity;
    if (direction.distance > .15) playerFacing = direction / direction.distance;
    playerStamina = sprinting
        ? math.max(
            0,
            playerStamina -
                13 * _staminaDrain(TeamSide.home, homeControlledSlot) * dt)
        : math.min(100, playerStamina + 7.5 * dt);
    _homeStaminaBySlot[homeControlledSlot] = playerStamina;
  }

  void slideTackle() {
    if (phase != 'PLAYING' || _homePossession || _slideCooldown > 0) return;
    var direction = movementIntent;
    if (direction.distance <= .15) direction = playerFacing;
    if (direction.distance <= .001) direction = const Offset(1, 0);
    direction /= direction.distance;
    playerFacing = direction;
    playerVelocity = Offset(direction.dx * 11.8, direction.dy * 11.8);
    _slideTimer = .52;
    _slideCooldown = .9;
    playerStamina = math.max(0, playerStamina - 6);
    _homeStaminaBySlot[homeControlledSlot] = playerStamina;
  }

  void _advanceHomeSlide(double dt) {
    _slideTimer = math.max(0, _slideTimer - dt);
    playerVelocity *= math.pow(.08, dt).toDouble();
    player = _clampPoint(Offset(
      player.dx + playerVelocity.dx * dt / 105,
      player.dy + playerVelocity.dy * dt / 68,
    ));
    _checkHomeSlideContact();
  }

  void _checkHomeSlideContact() {
    if (_tackleCooldown > 0) return;
    final ballDistance = _meterDistance(player, ball);
    final slidePro = _activeSkills.contains('cb_slide_master') ||
        _activeSkills.contains('fb_slide_master');
    final ballReach = slidePro ? 1.84 : 1.55;
    if (ballDistance < ballReach && ballHeight < .95 && !_homePossession) {
      _homePossession = false;
      _awayPossession = false;
      ball = _clampBall(Offset(player.dx + playerFacing.dx * .006,
          player.dy + playerFacing.dy * .006));
      ballVelocity = playerFacing * 13.5;
      ballHeight = .22;
      ballVerticalVelocity = 1.2;
      ballSpin = 0;
      _lastKickSide = TeamSide.home;
      _pickupCooldown = .45;
      _tackleCooldown = .45;
      tackles++;
      return;
    }
    if (_awayPossession &&
        _meterDistance(player, opponent) < 1.15 &&
        ballDistance > (slidePro ? 2.0 : 1.75)) {
      if (slidePro && _random.nextDouble() < .45) return;
      _slideTimer = 0;
      _awardFoul(TeamSide.home, TeamSide.away, opponent,
          offenderSlot: homeControlledSlot);
    }
  }

  void pass({double power = .52, bool through = false}) {
    if (phase != 'PLAYING') return;
    if (!_homePossession) {
      if (through) {
        slideTackle();
      } else {
        _attemptStandingTackle();
      }
      return;
    }
    if (through) power = .65;
    _homePossession = false;
    _awayPossession = false;
    _passCount++;
    final aim = movementIntent.distance > .15
        ? movementIntent / movementIntent.distance
        : playerFacing;
    final receiver = _nearestHomePassTarget(aim, through: through);
    final origin = player;
    final rawTarget = receiver ??
        Offset((player.dx + aim.dx * .2).clamp(.04, .96).toDouble(),
            (player.dy + aim.dy * .2).clamp(.04, .96).toDouble());
    final receiverIndex = receiver == null ? -1 : teammates.indexOf(receiver);
    final receiverVelocity =
        receiverIndex >= 0 ? teammateVelocities[receiverIndex] : Offset.zero;
    final leadTime = through ? .55 : .22;
    final target = receiver == null
        ? rawTarget
        : _leadPoint(rawTarget, receiverVelocity, leadTime) +
            (through ? Offset(5.2 / 105, 0) : Offset.zero);
    final direction = _meterDirection(origin, target);
    final distance = _meterDistance(origin, target);
    var speed = 15.5 + power.clamp(.2, 1.0) * 12.5;
    var loft = power > .68 ? 4.8 * power : .8;
    if (receiver != null) {
      speed =
          (12.5 + distance * (through ? .62 : .54)).clamp(13.5, 29).toDouble();
      if (distance > 26) {
        loft = ((distance - 20) * .26).clamp(2.2, 7.2).toDouble();
      } else if (through) {
        loft = 4.8 * .65;
      }
    }
    var passError = 1.0;
    var passSpeed = 1.0;
    var extraCurve = 0.0;
    if (through && _hasSkill('cam_incisive_through')) {
      passError *= .66;
      passSpeed *= 1.08;
    }
    if (_hasSkill('mid_deep_playmaker')) passError *= .68;
    if (_hasSkill('cb_ball_playing')) passError *= .70;
    if (_hasSkill('fb_inverted_pass')) passError *= .72;
    if (_hasSkill('gk_long_throw')) {
      passError *= .75;
      passSpeed *= 1.12;
    }
    if (_hasSkill('mid_tiki_taka')) {
      passError *= .80;
      passSpeed *= 1.10;
    }
    if (_hasSkill('fb_whipped_cross') || _hasSkill('wg_whipped_cross')) {
      passError *= .74;
      extraCurve = direction.dy >= 0 ? -4.2 : 4.2;
    }
    if (_hasSkill('cam_trivela_curl')) {
      extraCurve += direction.dy >= 0 ? -3.0 : 3.0;
    }
    speed *= passSpeed;
    final passing = _attribute(TeamSide.home, homeControlledSlot, 'passing');
    final skillFactor = (1.15 - passing / 100 * .45) * passError;
    final angle = math.atan2(direction.dy, direction.dx) +
        (_random.nextDouble() - .5) * 2 * (through ? .02 : .015) * skillFactor;
    ball =
        _clampPoint(origin + Offset(direction.dx * .006, direction.dy * .006));
    ballHeight = .22;
    ballVerticalVelocity = loft;
    ballVelocity = Offset(math.cos(angle), math.sin(angle)) * speed;
    ballSpin = (_random.nextDouble() - .5) * 2.4 + extraCurve;
    _lastKickSide = TeamSide.home;
    _lastPassSide = TeamSide.home;
    _lastPassTime = elapsedSeconds;
    _pickupCooldown = .2;
  }

  void shoot({double power = .65}) {
    if (phase != 'PLAYING') return;
    if (!_homePossession && _meterDistance(player, ball) > 1.2) return;
    _homePossession = false;
    _awayPossession = false;
    _shotCount++;
    final aim = movementIntent.distance > .15
        ? movementIntent / movementIntent.distance
        : playerFacing;
    final targetMetersZ =
        (aim.dy * 3.66 * 1.15).clamp(-3.66 + .35, 3.66 - .35).toDouble();
    final target = Offset(1, .5 + targetMetersZ / 68);
    final direction = _meterDirection(player, target);
    var errorMultiplier = 1.0;
    var speedMultiplier = 1.0;
    var curveMultiplier = 1.0;
    if (_hasSkill('st_clinical_finisher')) errorMultiplier *= .70;
    if (_hasSkill('wg_acrobatic_finish') || _hasSkill('cam_dead_ball')) {
      errorMultiplier *= .76;
    }
    if (_hasSkill('wg_cut_inside_finesse')) {
      errorMultiplier *= .82;
      curveMultiplier *= 1.48;
    }
    if (_hasSkill('st_finesse_curler')) curveMultiplier *= 1.48;
    if (_hasSkill('cam_trivela_curl')) curveMultiplier *= 1.42;
    if (_hasSkill('st_power_shot')) speedMultiplier *= 1.14;
    if (_hasSkill('mid_long_ranger')) speedMultiplier *= 1.11;
    final shooting = _attribute(TeamSide.home, homeControlledSlot, 'shooting');
    final skillFactor = (1.2 - shooting / 100 * .5) * errorMultiplier;
    final shotPower = power.clamp(.25, 1.0).toDouble();
    final overchargePenalty = shotPower > .9 ? (shotPower - .9) * .65 : 0.0;
    final angle = math.atan2(direction.dy, direction.dx) +
        (_random.nextDouble() - .5) *
            2 *
            (.025 + overchargePenalty) *
            skillFactor;
    final shotSpeed =
        (22 + shotPower * 16.5 + shooting / 100 * 3.5) * speedMultiplier;
    final loft = 2.4 + shotPower * 5.2 + (shotPower > .88 ? 2.6 : 0);
    ball = _clampPoint(
        player + Offset(math.cos(angle) * .006, math.sin(angle) * .006));
    ballHeight = .22;
    ballVerticalVelocity = loft;
    ballVelocity = Offset(math.cos(angle), math.sin(angle)) * shotSpeed;
    ballSpin = -aim.dy * 6.5 * curveMultiplier;
    _lastKickSide = TeamSide.home;
    _pickupCooldown = .25;
  }

  bool _advanceAIDecision(double dt) {
    _aiDecisionTimer -= dt;
    if (_aiDecisionTimer > 0) return false;
    final strategy = _aiStrategy;
    _aiDecisionTimer =
        strategy['interval']! * (.75 + _random.nextDouble() * .5);
    final goalDistance = _meterDistance(opponent, const Offset(.005, .5));
    final lateralMeters = ((opponent.dy - .5) * 68).abs();
    if (goalDistance < strategy['shootRange']! && lateralMeters < 20) {
      final targetZ = (_random.nextBool() ? 1 : -1) * (3.66 - .8);
      _awayPossession = false;
      aiShots++;
      _performShot(
        side: TeamSide.away,
        origin: opponent,
        target: Offset(.005, .5 + targetZ / 68),
        power: (.55 + goalDistance / 45).clamp(.52, .96).toDouble(),
        errorRad: strategy['shotError']!,
        overall: _attribute(TeamSide.away, awayControlledSlot, 'shooting'),
        skills: _awaySkillsForSlot(awayControlledSlot),
        aimZ: targetZ / 3.66,
      );
      return true;
    }
    final target = _bestAITeammateTarget();
    final pressureDistance = [...homePlayers]
        .map((defender) => _meterDistance(defender, opponent))
        .fold<double>(double.infinity, math.min);
    if (target != null &&
        (pressureDistance < 6.5 || _random.nextDouble() < .58)) {
      _performAIPass(target, strategy['passError']!, strategy['through']!);
      return true;
    }
    return false;
  }

  Offset? _bestAITeammateTarget() {
    Offset? best;
    var bestScore = double.negativeInfinity;
    final positions = [opponent, ...otherOpponents];
    final slots = [awayControlledSlot, ...opponentSupportSlots];
    for (var i = 0; i < positions.length; i++) {
      if (slots[i] == awayControlledSlot) continue;
      if (_awaySentOff.contains(slots[i])) continue;
      final formationSlots = formations[awayFormation] ?? formations['4-3-3']!;
      if (formationSlots[slots[i]].group == 'GK') continue;
      final mate = positions[i];
      final dx = (mate.dx - opponent.dx) * 105;
      final dz = (mate.dy - opponent.dy) * 68;
      final distance = math.sqrt(dx * dx + dz * dz);
      if (distance < 5 || distance > 38) continue;
      final openness = homePlayers
          .map((defender) => _meterDistance(defender, mate))
          .fold<double>(double.infinity, math.min);
      final score = (-dx / 25) * (.7 + strategyThroughVision * .8) +
          (openness / 10).clamp(0.0, 1.4) * 1.15 -
          distance * .02;
      if (score > bestScore) {
        bestScore = score;
        best = mate;
      }
    }
    return best;
  }

  Offset? _nearestHomePlayer(Offset target) {
    if (homePlayers.isEmpty) return null;
    return homePlayers.reduce((best, candidate) =>
        _meterDistance(candidate, target) < _meterDistance(best, target)
            ? candidate
            : best);
  }

  double get strategyThroughVision => _aiStrategy['through']!;

  void _performAIPass(Offset target, double errorRad, double throughVision) {
    final positions = [opponent, ...otherOpponents];
    final slots = [awayControlledSlot, ...opponentSupportSlots];
    final index = positions.indexOf(target);
    final targetSlot = index >= 0 ? slots[index] : -1;
    final targetIsForward = targetSlot >= 0 &&
        (formations[awayFormation] ?? formations['4-3-3']!)[targetSlot].group ==
            'FWD';
    final through = targetIsForward &&
        _random.nextDouble() < throughVision &&
        (opponent.dx - target.dx) * 105 > 3;
    final supportIndex = index - 1;
    final targetVelocity =
        supportIndex >= 0 && supportIndex < opponentSupportVelocities.length
            ? opponentSupportVelocities[supportIndex]
            : Offset.zero;
    final leadTime = through ? .55 : .22;
    final lead = Offset(
        target.dx +
            targetVelocity.dx * leadTime / 105 +
            (through ? -5.2 / 105 : 0),
        target.dy + targetVelocity.dy * leadTime / 68);
    final direction = _meterDirection(opponent, lead);
    final distance = _meterDistance(opponent, target);
    final speed =
        (12.5 + distance * (through ? .62 : .54)).clamp(13.5, 29.0).toDouble();
    final loft = distance > 26
        ? ((distance - 20) * .26).clamp(2.2, 7.2).toDouble()
        : through
            ? 4.8 * .65
            : .8;
    final skills = _awaySkillsForSlot(awayControlledSlot);
    var errorMultiplier = 1.0;
    var speedMultiplier = 1.0;
    var extraCurve = 0.0;
    if (through && skills.contains('cam_incisive_through')) {
      errorMultiplier *= .66;
      speedMultiplier *= 1.08;
    }
    if (skills.contains('mid_deep_playmaker')) errorMultiplier *= .68;
    if (skills.contains('cb_ball_playing')) errorMultiplier *= .70;
    if (skills.contains('fb_inverted_pass')) errorMultiplier *= .72;
    if (skills.contains('gk_long_throw')) {
      errorMultiplier *= .75;
      speedMultiplier *= 1.12;
    }
    if (skills.contains('mid_tiki_taka')) {
      errorMultiplier *= .80;
      speedMultiplier *= 1.10;
    }
    if (skills.contains('fb_whipped_cross') ||
        skills.contains('wg_whipped_cross')) {
      errorMultiplier *= .74;
      extraCurve = direction.dy >= 0 ? -4.2 : 4.2;
    }
    if (skills.contains('cam_trivela_curl')) {
      extraCurve += direction.dy >= 0 ? -3.0 : 3.0;
    }
    final passing = _attribute(TeamSide.away, awayControlledSlot, 'passing');
    final errorScale = (1.15 - passing / 100 * .45) * errorMultiplier;
    final angle = math.atan2(direction.dy, direction.dx) +
        (_random.nextDouble() - .5) * 2 * errorRad * errorScale;
    ball = _clampPoint(
        opponent + Offset(math.cos(angle) * .006, math.sin(angle) * .006));
    ballHeight = .22;
    ballVerticalVelocity = loft;
    ballVelocity =
        Offset(math.cos(angle), math.sin(angle)) * speed * speedMultiplier;
    ballSpin = (_random.nextDouble() - .5) * 2.4 + extraCurve;
    _awayPossession = false;
    aiPasses++;
    _lastPassSide = TeamSide.away;
    _lastPassTime = elapsedSeconds;
    _lastKickSide = TeamSide.away;
    _pickupCooldown = .22;
  }

  void _performShot({
    required TeamSide side,
    required Offset origin,
    required Offset target,
    required double power,
    required double errorRad,
    required double overall,
    required List<String> skills,
    required double aimZ,
  }) {
    bool has(String id) => skills.contains(id);
    final direction = _meterDirection(origin, target);
    var errorMultiplier = 1.0;
    var speedMultiplier = 1.0;
    var curveMultiplier = 1.0;
    if (has('st_clinical_finisher')) errorMultiplier *= .70;
    if (has('wg_acrobatic_finish') || has('cam_dead_ball'))
      errorMultiplier *= .76;
    if (has('wg_cut_inside_finesse')) {
      errorMultiplier *= .82;
      curveMultiplier *= 1.48;
    }
    if (has('st_finesse_curler')) curveMultiplier *= 1.48;
    if (has('cam_trivela_curl')) curveMultiplier *= 1.42;
    if (has('st_power_shot')) speedMultiplier *= 1.14;
    if (has('mid_long_ranger')) speedMultiplier *= 1.11;
    final factor = (1.2 - overall / 100 * .5) * errorMultiplier;
    final normalizedPower = power.clamp(.25, 1.0).toDouble();
    final overcharge =
        normalizedPower > .9 ? (normalizedPower - .9) * .65 : 0.0;
    final angle = math.atan2(direction.dy, direction.dx) +
        (_random.nextDouble() - .5) * 2 * (errorRad + overcharge) * factor;
    final speed =
        (22 + normalizedPower * 16.5 + overall / 100 * 3.5) * speedMultiplier;
    ball = _clampPoint(
        origin + Offset(math.cos(angle) * .006, math.sin(angle) * .006));
    ballHeight = .22;
    ballVerticalVelocity =
        2.4 + normalizedPower * 5.2 + (normalizedPower > .88 ? 2.6 : 0);
    ballVelocity = Offset(math.cos(angle), math.sin(angle)) * speed;
    ballSpin = -aimZ * 6.5 * curveMultiplier;
    _lastKickSide = side;
    _pickupCooldown = .25;
  }

  bool _attemptStandingTackle() => _attemptTackle(TeamSide.home);

  bool _attemptStandingAITackle() => _attemptTackle(TeamSide.away);

  bool _attemptTackle(TeamSide defendingSide, {int? defenderSlotOverride}) {
    final attackingSide =
        defendingSide == TeamSide.home ? TeamSide.away : TeamSide.home;
    final possession =
        defendingSide == TeamSide.home ? _awayPossession : _homePossession;
    final cooldown =
        defendingSide == TeamSide.home ? _tackleCooldown : _aiTackleCooldown;
    if (!possession || cooldown > 0) return false;
    final defenderSlot = defenderSlotOverride ??
        (defendingSide == TeamSide.home
            ? homeControlledSlot
            : awayControlledSlot);
    if ((defendingSide == TeamSide.home ? _homeSentOff : _awaySentOff)
        .contains(defenderSlot)) return false;
    final carrierSlot = attackingSide == TeamSide.home
        ? homeControlledSlot
        : awayControlledSlot;
    final defenderSkills = _skillsForSlot(defendingSide, defenderSlot);
    final carrierSkills = _skillsForSlot(attackingSide, carrierSlot);
    bool defenderHas(String id) => defenderSkills.contains(id);
    bool carrierHas(String id) => carrierSkills.contains(id);
    final defender = _positionForSlot(defendingSide, defenderSlot);
    final carrier = _positionForSlot(attackingSide, carrierSlot);
    final distance = _meterDistance(defender, carrier);
    var range = 2.25;
    if (defenderHas('cb_wall')) range += .22;
    if (defenderHas('mid_ball_winner')) range += .18;
    if (defenderHas('fb_jockey_lock')) range += .16;
    if (distance >= range) return false;
    var skillDelta = 0.0;
    if (defenderHas('cb_wall')) skillDelta += .14;
    if (defenderHas('mid_ball_winner')) skillDelta += .13;
    if (defenderHas('fb_jockey_lock')) skillDelta += .12;
    if (defenderHas('cb_aerial_fortress')) skillDelta += .08;
    if (carrierHas('wg_elastic_dribble') || carrierHas('st_target_man')) {
      skillDelta -= .16;
    }
    if (carrierHas('cam_flair_dribble')) skillDelta -= .14;
    if (carrierHas('mid_press_resistant')) skillDelta -= .13;
    if (carrierHas('cb_aerial_fortress')) skillDelta -= .10;
    final defending = _attribute(defendingSide, defenderSlot, 'defending');
    final dribbling = _attribute(attackingSide, carrierSlot, 'dribbling');
    final chance =
        (.58 + (defending / 100 - dribbling / 100) * .45 + skillDelta)
            .clamp(.24, .92)
            .toDouble();
    if (defendingSide == TeamSide.home) {
      _tackleCooldown = .25;
    } else {
      _aiTackleCooldown = .25;
    }
    if (_random.nextDouble() >= chance) return false;
    _homePossession = defendingSide == TeamSide.home;
    _awayPossession = defendingSide == TeamSide.away;
    if (defendingSide == TeamSide.home) {
      if (defenderSlotOverride != null &&
          defenderSlotOverride != homeControlledSlot) {
        _selectHomeCarrier(defenderSlotOverride);
      }
      tackles++;
      opponentVelocity *= .45;
    } else {
      if (defenderSlotOverride != null &&
          defenderSlotOverride != awayControlledSlot) {
        _selectAwayCarrier(defenderSlotOverride);
      }
      aiTackles++;
      playerVelocity *= .45;
    }
    _lastKickSide = defendingSide;
    return true;
  }

  void _checkGoal() {
    if (phase != 'PLAYING') return;
    if (ball.dy < .446 || ball.dy > .554 || ballHeight > 2.44) return;
    if (ball.dx >= 1.0) {
      _bumpStoppageTime();
      homeScore++;
      events.add(_goalEvent('home'));
      lastGoal = 1;
      _nextKickoffSide = TeamSide.away;
      phase = 'GOAL_SCORED';
      _phaseTimer = 2.3;
    } else if (ball.dx <= 0.0) {
      _bumpStoppageTime();
      awayScore++;
      events.add(_goalEvent('away'));
      lastGoal = -1;
      _nextKickoffSide = TeamSide.home;
      phase = 'GOAL_SCORED';
      _phaseTimer = 2.3;
    }
  }

  void _bumpStoppageTime() {
    _stoppageMinutes = math.min(4, _stoppageMinutes + 1);
  }

  Map<String, dynamic> _goalEvent(String side) => {
        'id': 'solo-${events.length + 1}',
        'type': 'goal',
        'minute': (elapsedSeconds * 90 / durationSeconds).floor(),
        'side': side,
        'playerName': side == 'home' ? 'You' : 'AI Striker',
        'description':
            side == 'home' ? 'Goal scored by you' : 'AI scored a goal',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };

  Map<String, dynamic> _phaseEvent(String type, int minute, String label) => {
        'id': 'solo-$type-${events.length + 1}',
        'type': type,
        'minute': minute,
        'side': 'home',
        'playerName': 'Referee',
        'description': '$label · $homeScore-$awayScore',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };

  void _kickoff({required bool homeStarts}) {
    phase = 'KICKOFF';
    _kickoffDelay =
        half == 2 && elapsedSeconds >= durationSeconds / 2 ? 1.3 : 1.1;
    _keeperPossession = null;
    _keeperHoldSeconds = 0;
    ball = const Offset(.5, .5);
    ballVelocity = Offset.zero;
    ballHeight = .22;
    ballVerticalVelocity = 0;
    ballSpin = 0;
    _lastKickSide = TeamSide.away;
    _pickupCooldown = 0;
    final home =
        _lineup(homeFormation, TeamSide.home, hasPossession: homeStarts);
    final away =
        _lineup(awayFormation, TeamSide.away, hasPossession: !homeStarts);
    player = home[9];
    opponent = away[9];
    homeControlledSlot = 9;
    awayControlledSlot = 9;
    playerStamina = _homeStaminaBySlot[homeControlledSlot];
    opponentStamina = _awayStaminaBySlot[awayControlledSlot];
    teammateSlots
      ..clear()
      ..addAll(List<int>.generate(11, (i) => i).where((i) => i != 9));
    opponentSupportSlots
      ..clear()
      ..addAll(List<int>.generate(11, (i) => i).where((i) => i != 9));
    teammates
      ..clear()
      ..addAll(home.where((p) => p != home[9]));
    otherOpponents
      ..clear()
      ..addAll(away.where((p) => p != away[9]));
    playerVelocity = Offset.zero;
    opponentVelocity = Offset.zero;
    teammateVelocities
      ..clear()
      ..addAll(List<Offset>.filled(teammates.length, Offset.zero));
    opponentSupportVelocities
      ..clear()
      ..addAll(List<Offset>.filled(otherOpponents.length, Offset.zero));
    _homePossession = homeStarts;
    _awayPossession = !homeStarts;
    _restartType = 'kickoff';
    _restartSide = homeStarts ? TeamSide.home : TeamSide.away;
  }

  void _moveSupportPlayers(List<Offset> players, String formation,
      TeamSide side, bool hasPossession, double dt,
      {bool pressTeammate = false}) {
    final anchors =
        _lineup(formation, side, hasPossession: hasPossession, kickoff: false);
    final attackDirection = side == TeamSide.home ? 1.0 : -1.0;
    final slots = formations[formation] ?? formations['4-3-3']!;
    final staminaBySlot =
        side == TeamSide.home ? _homeStaminaBySlot : _awayStaminaBySlot;
    final sentOffSlots = side == TeamSide.home ? _homeSentOff : _awaySentOff;
    final velocities =
        side == TeamSide.home ? teammateVelocities : opponentSupportVelocities;
    final pressingTarget = side == TeamSide.home
        ? (_awayPossession
            ? _leadPoint(opponent, opponentVelocity, .2)
            : _leadPoint(ball, ballVelocity, .2))
        : (_homePossession
            ? _leadPoint(player, playerVelocity, .2)
            : _leadPoint(ball, ballVelocity, .2));
    var nearestPressingSlot = -1;
    var nearestPressingDistance = double.infinity;
    if (side == TeamSide.home && !hasPossession) {
      for (var i = 0; i < players.length; i++) {
        final slot =
            (side == TeamSide.home ? teammateSlots : opponentSupportSlots)[i];
        if (sentOffSlots.contains(slot) || slots[slot].group == 'GK') continue;
        final distance = _meterDistance(players[i], ball);
        if (distance < nearestPressingDistance) {
          nearestPressingDistance = distance;
          nearestPressingSlot = slot;
        }
      }
    }
    for (var i = 0; i < players.length; i++) {
      final slot =
          (side == TeamSide.home ? teammateSlots : opponentSupportSlots)[i];
      if (sentOffSlots.contains(slot)) continue;
      final formationSlot = slots[slot];
      var target = anchors[slot];
      if (formationSlot.group == 'GK') {
        target = _goalkeeperTarget(side, target);
        final diveTimer =
            side == TeamSide.home ? _homeKeeperDiveTimer : _awayKeeperDiveTimer;
        if (diveTimer > 0) {
          final diveSign =
              side == TeamSide.home ? _homeKeeperDiveSign : _awayKeeperDiveSign;
          final skills = _skillsForSlot(side, slot);
          final boost = (skills.contains('gk_penalty_stopper') ? 1.16 : 1.0) *
              (skills.contains('gk_cat_reflexes') ? 1.1 : 1.0);
          final lateralSpeed = 7.5 * _goalkeeperReactionFactor * boost;
          players[i] = _clampPoint(Offset(players[i].dx,
              players[i].dy + diveSign * lateralSpeed * dt / 68));
          velocities[i] = Offset(0, diveSign * lateralSpeed);
          continue;
        }
        final stamina = staminaBySlot[slot];
        final sprinting = _meterDistance(players[i], target) > 4.5 &&
            stamina > 25 &&
            _random.nextDouble() < _sprintDiscipline;
        final step = _acceleratedMove(
          players[i],
          velocities[i],
          target - players[i],
          dt,
          maxSpeed:
              _carrierSpeed(side, slot, stamina, false, sprinting: sprinting) *
                  _goalkeeperReactionFactor,
          acceleration: 10,
        );
        players[i] = step.position;
        velocities[i] = step.velocity;
        staminaBySlot[slot] = sprinting
            ? math.max(0, stamina - 9 * _staminaDrain(side, slot) * dt)
            : math.min(100, stamina + 8 * dt);
        continue;
      }
      if (hasPossession &&
          (formationSlot.group == 'FWD' || formationSlot.group == 'MID')) {
        final pulse = math.sin(elapsedSeconds * 1.1 + slot) * 4.5;
        final forwardMeters = (4.0 + pulse) * attackDirection;
        target = Offset(
            (target.dx * 105 + forwardMeters).clamp(6.0, 99.0).toDouble() / 105,
            target.dy);
      }
      final shouldPress = side == TeamSide.home &&
          !hasPossession &&
          slot == nearestPressingSlot &&
          (pressTeammate ||
              nearestPressingDistance < _aiStrategy['pressRadius']!);
      if (shouldPress) target = pressingTarget;
      final stamina = staminaBySlot[slot];
      final distance = _meterDistance(players[i], target);
      final sprintDistance = shouldPress ? nearestPressingDistance : distance;
      final sprinting = sprintDistance > (shouldPress ? 4.5 : 13) &&
          stamina > (shouldPress ? 25 : 35) &&
          _random.nextDouble() < _sprintDiscipline;
      final step = _acceleratedMove(
        players[i],
        velocities[i],
        target - players[i],
        dt,
        maxSpeed:
            _carrierSpeed(side, slot, stamina, false, sprinting: sprinting),
        acceleration: 8.5,
      );
      players[i] = step.position;
      velocities[i] = step.velocity;
      staminaBySlot[slot] = sprinting
          ? math.max(0, stamina - 9 * _staminaDrain(side, slot) * dt)
          : math.min(100, stamina + 8 * dt);
      if (shouldPress &&
          _awayPossession &&
          _tackleCooldown <= 0 &&
          _meterDistance(players[i], opponent) < 1.85 &&
          _random.nextDouble() < _aiStrategy['tackleTiming']! * dt * 5.2 &&
          _attemptTackle(TeamSide.home, defenderSlotOverride: slot)) {
        _tackleCooldown = .25;
      }
    }
  }

  Offset _goalkeeperTarget(TeamSide side, Offset anchor) {
    final ballX = (ball.dx - .5) * 105;
    final ballZ = (ball.dy - .5) * 68;
    final goalLineX = side == TeamSide.home ? -50.0 : 50.0;
    final skills = _skillsForSlot(side, 0);
    final sweepDistance = skills.contains('gk_sweeper_keeper') ? 15.5 : 11.0;
    final sweepWidth = skills.contains('gk_command_box') ? 12.5 : 10.0;
    if (!_homePossession &&
        !_awayPossession &&
        (ballX - goalLineX).abs() < sweepDistance &&
        ballZ.abs() < sweepWidth) {
      return ball;
    }
    final movingTowardGoal =
        side == TeamSide.home ? ballVelocity.dx < -6.5 : ballVelocity.dx > 6.5;
    if (!_homePossession && !_awayPossession && movingTowardGoal) {
      final keeper = _positionForSlot(side, 0);
      final keeperX = (keeper.dx - .5) * 105;
      final keeperZ = (keeper.dy - .5) * 68;
      final timeToGoal = (keeperX - ballX) / ballVelocity.dx;
      if (timeToGoal > 0 && timeToGoal < 2.5) {
        final predictedZ =
            (ballZ + ballVelocity.dy * timeToGoal).clamp(-5.0, 5.0);
        final lateralDiff = predictedZ - keeperZ;
        final diveAlreadyActive = side == TeamSide.home
            ? _homeKeeperDiveTimer > 0
            : _awayKeeperDiveTimer > 0;
        if (!diveAlreadyActive &&
            timeToGoal < .52 &&
            lateralDiff.abs() > 1.2 &&
            lateralDiff.abs() < 4.7) {
          if (side == TeamSide.home) {
            _homeKeeperDiveTimer = .55;
            _homeKeeperDiveSign = lateralDiff.sign;
          } else {
            _awayKeeperDiveTimer = .55;
            _awayKeeperDiveSign = lateralDiff.sign;
          }
        }
        return Offset(anchor.dx, predictedZ / 68 + .5);
      }
    }
    return anchor;
  }

  double get _goalkeeperReactionFactor => switch (aiDifficulty) {
        'beginner' => .68,
        'amateur' => .78,
        'semi-pro' => .87,
        'professional' => .95,
        'legendary' => 1.03,
        _ => .78,
      };

  Offset _meterDirection(Offset from, Offset to) {
    final dx = (to.dx - from.dx) * 105;
    final dz = (to.dy - from.dy) * 68;
    final length = math.sqrt(dx * dx + dz * dz);
    return length < .001
        ? const Offset(1, 0)
        : Offset(dx / length, dz / length);
  }

  Offset _leadPoint(Offset point, Offset velocity, double seconds) => Offset(
        point.dx + velocity.dx * seconds / 105,
        point.dy + velocity.dy * seconds / 68,
      );

  double _meterDistance(Offset a, Offset b) {
    final dx = (a.dx - b.dx) * 105;
    final dz = (a.dy - b.dy) * 68;
    return math.sqrt(dx * dx + dz * dz);
  }

  Offset? _nearestHomePassTarget(Offset aim, {bool through = false}) {
    Offset? target;
    var bestScore = double.negativeInfinity;
    for (var i = 0; i < teammates.length; i++) {
      if (_homeSentOff.contains(teammateSlots[i])) continue;
      final group =
          (formations[homeFormation] ?? formations['4-3-3']!)[teammateSlots[i]]
              .group;
      if (through && group == 'GK') {
        continue;
      }
      final teammate = teammates[i];
      final dx = (teammate.dx - player.dx) * 105;
      final dz = (teammate.dy - player.dy) * 68;
      final distance = math.sqrt(dx * dx + dz * dz);
      if (distance < 3 || distance > 48) continue;
      final dot = (dx * aim.dx + dz * aim.dy) / distance;
      if (dot < .35) continue;
      final score = dot * 2.2 -
          (distance - (through ? 22 : 14)).abs() * .025 +
          (through && group == 'FWD' ? .35 : 0);
      if (score > bestScore) {
        bestScore = score;
        target = teammate;
      }
    }
    return target;
  }

  void _attachBallToCarrier(
      Offset carrier, Offset velocity, double attackSign) {
    final direction = velocity.distance > .4
        ? Offset(
            velocity.dx / velocity.distance, velocity.dy / velocity.distance)
        : Offset(attackSign, 0);
    ball = _clampBall(Offset(carrier.dx + direction.dx * .62 / 105,
        carrier.dy + direction.dy * .62 / 68));
    ballHeight = .22;
    ballVerticalVelocity = 0;
    ballVelocity = velocity;
  }

  void _stepFreeBall(double dt) {
    ballVerticalVelocity -= 19.2 * dt;
    if (ballSpin.abs() > .1) {
      final magnus = .16 * ballSpin;
      final vx = ballVelocity.dx;
      final vz = ballVelocity.dy;
      ballVelocity = Offset(vx - vz * magnus * dt, vz + vx * magnus * dt);
      ballSpin *= math.pow(.45, dt).toDouble();
    }
    final airDrag = math.pow(.84, dt).toDouble();
    ballVelocity *= airDrag;
    final nextBall = Offset(ball.dx + ballVelocity.dx * dt / 105,
        ball.dy + ballVelocity.dy * dt / 68);
    ballHeight += ballVerticalVelocity * dt;
    if (ballHeight <= .22) {
      ballHeight = .22;
      if (ballVerticalVelocity < -1.1) {
        ballVerticalVelocity = -ballVerticalVelocity * .56;
      } else {
        ballVerticalVelocity = 0;
      }
      final turfFriction = math.pow(.38, dt).toDouble();
      ballVelocity *= turfFriction;
    }
    if (_handleBoundary(nextBall)) return;
    ball = _clampBall(nextBall);
    if (ball.dx >= 1 || ball.dx <= 0) {
      _checkGoal();
      if (phase != 'PLAYING') return;
    }
    if (ballVelocity.distance < .12) ballVelocity = Offset.zero;
    if (_pickupCooldown <= 0 && ballHeight < 2.25 && _tryGoalkeeperSave()) {
      return;
    }
    if (_pickupCooldown <= 0 && ballHeight < 1.35) _tryLooseBallPickup();
  }

  bool _handleBoundary(Offset next) {
    final lastTouch = _lastKickSide ?? TeamSide.away;
    if (next.dy < 0 || next.dy > 1) {
      final awarded =
          lastTouch == TeamSide.home ? TeamSide.away : TeamSide.home;
      _setupRestart(
          'throw_in',
          awarded,
          Offset(
              next.dx.clamp(.025, .975).toDouble(), next.dy < 0 ? .012 : .988));
      return true;
    }
    if (next.dx < 0 || next.dx > 1) {
      final crossedRight = next.dx > 1;
      final insideGoal =
          next.dy >= .446 && next.dy <= .554 && ballHeight <= 2.44;
      if (insideGoal) {
        ball = next;
        return false;
      }
      final defending = crossedRight ? TeamSide.away : TeamSide.home;
      final awarded = lastTouch == defending
          ? (defending == TeamSide.home ? TeamSide.away : TeamSide.home)
          : defending;
      if (awarded != defending) {
        _setupRestart('corner', awarded,
            Offset(crossedRight ? .992 : .008, next.dy < .5 ? .012 : .988));
      } else {
        _setupRestart(
            'goal_kick', defending, Offset(crossedRight ? .948 : .052, .5));
      }
      return true;
    }
    return false;
  }

  void _setupRestart(String type, TeamSide side, Offset point) {
    _restartType = type;
    _restartSide = side;
    _restartPoint = point;
    _phaseTimer = 1.1;
    phase = type == 'free_kick'
        ? 'FOUL'
        : type == 'penalty'
            ? 'PENALTY'
            : 'OUT_OF_BOUNDS';
    _phaseTimer = type == 'penalty'
        ? 1.85
        : type == 'free_kick'
            ? 1.55
            : 1.1;
    _homePossession = false;
    _awayPossession = false;
    _keeperPossession = null;
    ball = point;
    ballHeight = .22;
    ballVerticalVelocity = 0;
    ballVelocity = Offset.zero;
    ballSpin = 0;
    if (type == 'corner') {
      if (side == TeamSide.home) {
        homeCorners++;
      } else {
        awayCorners++;
      }
    }
    if (type == 'throw_in') throwIns++;
    if (type == 'goal_kick') goalKicks++;
  }

  void _awardFoul(TeamSide offender, TeamSide awarded, Offset location,
      {int? offenderSlot}) {
    _bumpStoppageTime();
    if (offender == TeamSide.home) {
      homeFouls++;
    } else {
      awayFouls++;
    }
    final penalty = _isPenaltyArea(awarded, location);
    final type = penalty ? 'penalty' : 'free_kick';
    final point = penalty
        ? Offset(awarded == TeamSide.home ? .895 : .105, .5)
        : _clampPoint(location);
    events.add({
      'id': 'solo-foul-${events.length + 1}',
      'type': 'foul',
      'minute': (elapsedSeconds * 90 / durationSeconds).floor(),
      'side': offender.name,
      'playerName': offenderSlot == null
          ? (offender == TeamSide.home ? 'You' : 'AI Defender')
          : _playerName(offender, offenderSlot),
      'description': penalty ? 'Foul in the penalty area' : 'Foul committed',
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
    if (offenderSlot != null && _random.nextDouble() < (penalty ? .70 : .52)) {
      final cards =
          offender == TeamSide.home ? _homeYellowCards : _awayYellowCards;
      final sentOff = offender == TeamSide.home ? _homeSentOff : _awaySentOff;
      cards[offenderSlot]++;
      final red = cards[offenderSlot] >= 2;
      if (red) {
        sentOff.add(offenderSlot);
        _removeSentOffPlayer(offender, offenderSlot);
      }
      events.add({
        'id': 'solo-${red ? 'red' : 'yellow'}-card-${events.length + 1}',
        'type': red ? 'red_card' : 'yellow_card',
        'minute': (elapsedSeconds * 90 / durationSeconds).floor(),
        'side': offender.name,
        'playerName': _playerName(offender, offenderSlot),
        'description': red
            ? 'Second yellow card: player sent off'
            : 'Yellow card for foul',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
    }
    if (penalty) {
      events.add({
        'id': 'solo-penalty-${events.length + 1}',
        'type': 'penalty',
        'minute': (elapsedSeconds * 90 / durationSeconds).floor(),
        'side': awarded.name,
        'playerName': awarded == TeamSide.home ? 'You' : 'AI Striker',
        'description': 'Penalty awarded',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
    }
    _setupRestart(type, awarded, point);
  }

  String _playerName(TeamSide side, int slot) {
    final name = _rosterPlayer(side, slot)['name']?.toString();
    return name?.isNotEmpty == true
        ? name!
        : '${side == TeamSide.home ? 'Home' : 'AI'} #${slot + 1}';
  }

  void _removeSentOffPlayer(TeamSide side, int slot) {
    if (side == TeamSide.home && slot == homeControlledSlot) {
      final replacement = List<int>.generate(11, (index) => index).firstWhere(
        (candidate) =>
            candidate != slot &&
            !_homeSentOff.contains(candidate) &&
            (formations[homeFormation] ?? formations['4-3-3']!)[candidate]
                    .group !=
                'GK',
        orElse: () => slot,
      );
      if (replacement != slot) _selectHomeCarrier(replacement);
    } else if (side == TeamSide.away && slot == awayControlledSlot) {
      final replacement = List<int>.generate(11, (index) => index).firstWhere(
        (candidate) =>
            candidate != slot &&
            !_awaySentOff.contains(candidate) &&
            (formations[awayFormation] ?? formations['4-3-3']!)[candidate]
                    .group !=
                'GK',
        orElse: () => slot,
      );
      if (replacement != slot) _selectAwayCarrier(replacement);
    }
    final offPitch = const Offset(-.08, 1.02);
    if (side == TeamSide.home && homeControlledSlot == slot) {
      player = offPitch;
      playerVelocity = Offset.zero;
    } else if (side == TeamSide.away && awayControlledSlot == slot) {
      opponent = offPitch;
      opponentVelocity = Offset.zero;
    } else {
      final slots =
          side == TeamSide.home ? teammateSlots : opponentSupportSlots;
      final positions = side == TeamSide.home ? teammates : otherOpponents;
      final velocities = side == TeamSide.home
          ? teammateVelocities
          : opponentSupportVelocities;
      final index = slots.indexOf(slot);
      if (index >= 0) {
        positions[index] = offPitch;
        velocities[index] = Offset.zero;
      }
    }
  }

  bool _isPenaltyArea(TeamSide attackingSide, Offset point) =>
      (attackingSide == TeamSide.home ? point.dx >= .83 : point.dx <= .17) &&
      (point.dy - .5).abs() <= .28;

  void _executeRestart() {
    final side = _restartSide ?? TeamSide.home;
    final point = _restartPoint;
    if (_restartType == 'goal_kick') {
      _setSlotPosition(side, 0, point);
      _keeperPossession = side;
      _keeperHoldSeconds = .2;
      _homePossession = false;
      _awayPossession = false;
    } else if (_restartType == 'penalty') {
      _placePenalty(side, point);
      _homePossession = side == TeamSide.home;
      _awayPossession = side == TeamSide.away;
    } else {
      _selectRestartTaker(side, point);
      _moveOpponentsBack(side, point);
      _homePossession = side == TeamSide.home;
      _awayPossession = side == TeamSide.away;
    }
    ball = point;
    ballHeight = .22;
    ballVelocity = Offset.zero;
    ballVerticalVelocity = 0;
    ballSpin = 0;
    _pickupCooldown = .4;
    phase = 'PLAYING';
    _restartType = null;
    _restartSide = null;
  }

  void _selectRestartTaker(TeamSide side, Offset point) {
    final players = side == TeamSide.home ? teammates : otherOpponents;
    final slots = side == TeamSide.home ? teammateSlots : opponentSupportSlots;
    final velocities =
        side == TeamSide.home ? teammateVelocities : opponentSupportVelocities;
    final formation = side == TeamSide.home ? homeFormation : awayFormation;
    final sentOffSlots = side == TeamSide.home ? _homeSentOff : _awaySentOff;
    var candidate = -1;
    var closest = double.infinity;
    for (var i = 0; i < players.length; i++) {
      if (sentOffSlots.contains(slots[i])) continue;
      if ((formations[formation] ?? formations['4-3-3']!)[slots[i]].group ==
          'GK') {
        continue;
      }
      final distance = _meterDistance(players[i], point);
      if (distance < closest) {
        closest = distance;
        candidate = i;
      }
    }
    if (candidate < 0) return;
    final selectedSlot = slots[candidate];
    if (side == TeamSide.home) {
      _homeStaminaBySlot[homeControlledSlot] = playerStamina;
      final oldPlayer = player;
      final oldVelocity = playerVelocity;
      player = players[candidate];
      playerVelocity = velocities[candidate];
      players[candidate] = oldPlayer;
      velocities[candidate] = oldVelocity;
      final oldSlot = homeControlledSlot;
      homeControlledSlot = selectedSlot;
      playerStamina = _homeStaminaBySlot[selectedSlot];
      slots[candidate] = oldSlot;
    } else {
      _awayStaminaBySlot[awayControlledSlot] = opponentStamina;
      final oldPlayer = opponent;
      final oldVelocity = opponentVelocity;
      opponent = players[candidate];
      opponentVelocity = velocities[candidate];
      players[candidate] = oldPlayer;
      velocities[candidate] = oldVelocity;
      final oldSlot = awayControlledSlot;
      awayControlledSlot = selectedSlot;
      opponentStamina = _awayStaminaBySlot[selectedSlot];
      slots[candidate] = oldSlot;
    }
    if (side == TeamSide.home) {
      player = _clampPoint(point);
      playerVelocity = Offset.zero;
    } else {
      opponent = _clampPoint(point);
      opponentVelocity = Offset.zero;
    }
  }

  void _placePenalty(TeamSide side, Offset spot) {
    final direction = side == TeamSide.home ? 1.0 : -1.0;
    final keeperSide = side == TeamSide.home ? TeamSide.away : TeamSide.home;
    _selectRestartTaker(side, spot);
    _movePlayerTo(side, spot - Offset(direction * .008, 0));
    _setSlotPosition(
        keeperSide, 0, Offset(keeperSide == TeamSide.away ? .992 : .008, .5));

    for (final defendingSide in TeamSide.values) {
      final isAttacking = defendingSide == side;
      final players =
          defendingSide == TeamSide.home ? homePlayers : awayPlayers;
      final slots = defendingSide == TeamSide.home
          ? <int>[homeControlledSlot, ...teammateSlots]
          : <int>[awayControlledSlot, ...opponentSupportSlots];
      for (var i = 0; i < players.length; i++) {
        final slot = slots[i];
        final isKeeper = slot == 0;
        final isTaker = isAttacking &&
            slot ==
                (defendingSide == TeamSide.home
                    ? homeControlledSlot
                    : awayControlledSlot);
        if (isKeeper || isTaker) continue;
        final current = players[i];
        final inBox = (current.dx - .5) * direction > .31 &&
            (current.dy - .5).abs() < .29;
        if (inBox) {
          final lateral = (i.isEven ? 1.0 : -1.0) * (.30 + (i % 4) * .025);
          _setSlotPosition(
              defendingSide, slot, Offset(.5 + direction * .30, .5 + lateral));
        }
      }
    }
    ball = spot;
  }

  void _movePlayerTo(TeamSide side, Offset point) {
    if (side == TeamSide.home) {
      player = _clampPoint(point);
      playerVelocity = Offset.zero;
    } else {
      opponent = _clampPoint(point);
      opponentVelocity = Offset.zero;
    }
  }

  void _moveOpponentsBack(TeamSide restartSide, Offset restartPoint) {
    final side = restartSide == TeamSide.home ? TeamSide.away : TeamSide.home;
    final controlled = side == TeamSide.home ? player : opponent;
    if (_meterDistance(controlled, restartPoint) < 7.5) {
      final dx = (controlled.dx - restartPoint.dx) * 105;
      final dz = (controlled.dy - restartPoint.dy) * 68;
      final length = math.sqrt(dx * dx + dz * dz);
      final direction = length < .01
          ? Offset(restartSide == TeamSide.home ? -1 : 1, 0)
          : Offset(dx / length, dz / length);
      _movePlayerTo(
          side,
          Offset(restartPoint.dx + direction.dx * 8.2 / 105,
              restartPoint.dy + direction.dy * 8.2 / 68));
    }
    final players = side == TeamSide.home ? teammates : otherOpponents;
    final slots = side == TeamSide.home ? teammateSlots : opponentSupportSlots;
    for (var i = 0; i < players.length; i++) {
      if ((side == TeamSide.home ? _homeSentOff : _awaySentOff)
          .contains(slots[i])) continue;
      if ((formations[side == TeamSide.home ? homeFormation : awayFormation] ??
                  formations['4-3-3']!)[slots[i]]
              .group ==
          'GK') {
        continue;
      }
      final current = players[i];
      if (_meterDistance(current, restartPoint) >= 7.5) continue;
      final dx = (current.dx - restartPoint.dx) * 105;
      final dz = (current.dy - restartPoint.dy) * 68;
      final length = math.sqrt(dx * dx + dz * dz);
      final direction =
          length < .01 ? const Offset(0, 1) : Offset(dx / length, dz / length);
      _setSlotPosition(
          side,
          slots[i],
          Offset(restartPoint.dx + direction.dx * 8.2 / 105,
              restartPoint.dy + direction.dy * 8.2 / 68));
    }
  }

  void _setSlotPosition(TeamSide side, int slot, Offset point) {
    if ((side == TeamSide.home ? _homeSentOff : _awaySentOff).contains(slot)) {
      return;
    }
    final controlledSlot =
        side == TeamSide.home ? homeControlledSlot : awayControlledSlot;
    if (slot == controlledSlot) {
      _movePlayerTo(side, point);
      return;
    }
    final slots = side == TeamSide.home ? teammateSlots : opponentSupportSlots;
    final players = side == TeamSide.home ? teammates : otherOpponents;
    final index = slots.indexOf(slot);
    if (index >= 0) {
      players[index] = _clampPoint(point);
      if (side == TeamSide.home) {
        teammateVelocities[index] = Offset.zero;
      } else {
        opponentSupportVelocities[index] = Offset.zero;
      }
    }
  }

  bool _tryGoalkeeperSave() {
    for (final side in TeamSide.values) {
      final keeper = _positionForSlot(side, 0);
      final skills = _skillsForSlot(side, 0);
      final reachBoost = (skills.contains('gk_cat_reflexes') ? 1.14 : 1.0) *
          (skills.contains('gk_command_box') ? 1.08 : 1.0) *
          (skills.contains('gk_penalty_stopper') && phase == 'PENALTY'
              ? 1.16
              : 1.0);
      final diving = side == TeamSide.home
          ? _homeKeeperDiveTimer > 0
          : _awayKeeperDiveTimer > 0;
      final reach = (diving ? 2.15 : 1.45) * reachBoost;
      final heightReach = (diving ? 2.25 : 2.1) *
          (skills.contains('gk_command_box') ? 1.1 : 1.0);
      final distance = _meterDistance(keeper, ball);
      if (distance > reach || ballHeight > heightReach) continue;
      final defendedShot = _lastKickSide != null && _lastKickSide != side;
      final ballSpeed = ballVelocity.distance;
      final saveThreshold = 29 * _goalkeeperReactionFactor;
      final parryChance = skills.contains('gk_steel_hands') ? .20 : .45;
      if (ballSpeed > saveThreshold && _random.nextDouble() < parryChance) {
        final attackDirection = side == TeamSide.home ? 1.0 : -1.0;
        ballVelocity = Offset(attackDirection * (8 + _random.nextDouble() * 6),
            (keeper.dy >= .5 ? 1.0 : -1.0) * (6 + _random.nextDouble() * 5));
        ballHeight = .22;
        ballVerticalVelocity = 3.5;
        ballSpin = 0;
        _lastKickSide = side;
        _pickupCooldown = .35;
        if (side == TeamSide.home) {
          _homeKeeperDiveTimer = 0;
        } else {
          _awayKeeperDiveTimer = 0;
        }
        if (defendedShot) _recordKeeperSave(side, parried: true);
        return true;
      }
      {
        _keeperPossession = side;
        if (side == TeamSide.home) {
          _homeKeeperDiveTimer = 0;
        } else {
          _awayKeeperDiveTimer = 0;
        }
        _keeperHoldSeconds = 0;
        _homePossession = false;
        _awayPossession = false;
        ball = keeper;
        ballHeight = 1.24;
        ballVerticalVelocity = 0;
        ballVelocity = Offset.zero;
        _lastKickSide = side;
        if (defendedShot) _recordKeeperSave(side);
        return true;
      }
    }
    return false;
  }

  void _recordKeeperSave(TeamSide side, {bool parried = false}) {
    saves++;
    events.add({
      'id': 'solo-save-${events.length + 1}',
      'type': 'save',
      'minute': (elapsedSeconds * 90 / durationSeconds).floor(),
      'side': side.name,
      'playerName': side == TeamSide.home ? 'Home goalkeeper' : 'AI goalkeeper',
      'description': parried
          ? 'Goalkeeper parried the shot'
          : 'Goalkeeper caught the ball',
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }

  void _distributeFromKeeper() {
    final side = _keeperPossession;
    if (side == null) return;
    final support = side == TeamSide.home ? teammates : otherOpponents;
    if (support.isEmpty) return;
    final keeper = _positionForSlot(side, 0);
    var target = support.first;
    var best = _meterDistance(keeper, target);
    for (final candidate in support.skip(1)) {
      final distance = _meterDistance(keeper, candidate);
      if (distance < best) {
        best = distance;
        target = candidate;
      }
    }
    final direction = _meterDirection(keeper, target);
    final skills = _skillsForSlot(side, 0);
    var speedMultiplier = 1.0;
    if (skills.contains('gk_long_throw')) speedMultiplier *= 1.12;
    if (skills.contains('mid_tiki_taka')) speedMultiplier *= 1.10;
    ball = _clampBall(Offset(
        keeper.dx + direction.dx * .006, keeper.dy + direction.dy * .006));
    ballHeight = 1.05;
    ballVerticalVelocity = 3.0;
    ballVelocity = direction * 19 * speedMultiplier;
    ballSpin = 0;
    _lastKickSide = side;
    _keeperPossession = null;
    _keeperHoldSeconds = 0;
    _pickupCooldown = .38;
  }

  Offset _positionForSlot(TeamSide side, int slot) {
    if (side == TeamSide.home) {
      if (homeControlledSlot == slot) return player;
      final index = teammateSlots.indexOf(slot);
      return index < 0 ? player : teammates[index];
    }
    if (awayControlledSlot == slot) return opponent;
    final index = opponentSupportSlots.indexOf(slot);
    return index < 0 ? opponent : otherOpponents[index];
  }

  void _tryLooseBallPickup() {
    var bestScore = double.infinity;
    TeamSide? pickedSide;
    var pickedSlot = -1;
    if (formations[homeFormation]![9].group != 'GK') {
      final home = homePlayers;
      final homeSlots = [homeControlledSlot, ...teammateSlots];
      for (var i = 0; i < home.length; i++) {
        final slot = homeSlots[i];
        if (_homeSentOff.contains(slot)) continue;
        if ((formations[homeFormation] ?? formations['4-3-3']!)[slot].group ==
            'GK') continue;
        final distance = _meterDistance(home[i], ball);
        final skills = _skillsForSlot(TeamSide.home, slot);
        final reach = _pickupSkillReach(skills);
        final score = distance - reach * .5;
        if (distance < 1.15 + reach && score < bestScore) {
          bestScore = score;
          pickedSide = TeamSide.home;
          pickedSlot = slot;
        }
      }
    }
    final away = awayPlayers;
    final awaySlots = [awayControlledSlot, ...opponentSupportSlots];
    for (var i = 0; i < away.length; i++) {
      final slot = awaySlots[i];
      if (_awaySentOff.contains(slot)) continue;
      if ((formations[awayFormation] ?? formations['4-3-3']!)[slot].group ==
          'GK') continue;
      final distance = _meterDistance(away[i], ball);
      final extraReach = _pickupSkillReach(_awaySkillsForSlot(slot));
      final score = distance - extraReach * .5;
      if (distance < 1.15 + extraReach && score < bestScore) {
        bestScore = score;
        pickedSide = TeamSide.away;
        pickedSlot = slot;
      }
    }
    if (pickedSide == null) return;
    if (_lastPassSide == pickedSide && elapsedSeconds - _lastPassTime < 5) {
      if (pickedSide == TeamSide.home) {
        homePassesCompleted++;
      } else {
        awayPassesCompleted++;
      }
      _lastPassSide = null;
    }
    if (pickedSide == TeamSide.home) {
      _selectHomeCarrier(pickedSlot);
      _homePossession = true;
      _awayPossession = false;
    } else {
      _selectAwayCarrier(pickedSlot);
      _awayPossession = true;
      _homePossession = false;
    }
  }

  void _selectHomeCarrier(int slot) {
    final index = teammateSlots.indexOf(slot);
    if (index < 0) return;
    final oldSlot = homeControlledSlot;
    _homeStaminaBySlot[oldSlot] = playerStamina;
    final oldPosition = player;
    final oldVelocity = playerVelocity;
    player = teammates[index];
    playerVelocity = teammateVelocities[index];
    teammates[index] = oldPosition;
    teammateVelocities[index] = oldVelocity;
    teammateSlots[index] = oldSlot;
    homeControlledSlot = slot;
    playerStamina = _homeStaminaBySlot[slot];
  }

  void _selectNearestAwayDefender(Offset target) {
    if (_awaySentOff.contains(awayControlledSlot)) {
      final replacement = List<int>.generate(11, (index) => index).firstWhere(
        (slot) =>
            !_awaySentOff.contains(slot) &&
            (formations[awayFormation] ?? formations['4-3-3']!)[slot].group !=
                'GK',
        orElse: () => awayControlledSlot,
      );
      if (replacement != awayControlledSlot) _selectAwayCarrier(replacement);
    }
    final positions = awayPlayers;
    final slots = [awayControlledSlot, ...opponentSupportSlots];
    var nearestSlot = awayControlledSlot;
    var nearestDistance = double.infinity;
    for (var i = 0; i < positions.length; i++) {
      final slot = slots[i];
      if (_awaySentOff.contains(slot)) continue;
      if ((formations[awayFormation] ?? formations['4-3-3']!)[slot].group ==
          'GK') {
        continue;
      }
      final distance = _meterDistance(positions[i], target);
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearestSlot = slot;
      }
    }
    if (nearestSlot != awayControlledSlot) _selectAwayCarrier(nearestSlot);
  }

  void _selectAwayCarrier(int slot) {
    final index = opponentSupportSlots.indexOf(slot);
    if (index < 0) return;
    final oldSlot = awayControlledSlot;
    _awayStaminaBySlot[oldSlot] = opponentStamina;
    final oldPosition = opponent;
    final oldVelocity = opponentVelocity;
    opponent = otherOpponents[index];
    opponentVelocity = opponentSupportVelocities[index];
    otherOpponents[index] = oldPosition;
    opponentSupportVelocities[index] = oldVelocity;
    opponentSupportSlots[index] = oldSlot;
    awayControlledSlot = slot;
    opponentStamina = _awayStaminaBySlot[slot];
  }

  ({Offset position, Offset velocity}) _acceleratedMove(
    Offset position,
    Offset velocity,
    Offset direction,
    double dt, {
    required double maxSpeed,
    required double acceleration,
  }) {
    final metersX = direction.dx * 105;
    final metersZ = direction.dy * 68;
    final magnitude = math.sqrt(metersX * metersX + metersZ * metersZ);
    final targetVelocity = magnitude > .08
        ? Offset(metersX / magnitude * maxSpeed, metersZ / magnitude * maxSpeed)
        : Offset.zero;
    final blend = (acceleration * dt).clamp(0.0, 1.0).toDouble();
    final nextVelocity = velocity + (targetVelocity - velocity) * blend;
    final nextPosition = Offset(
      position.dx + nextVelocity.dx * dt / 105,
      position.dy + nextVelocity.dy * dt / 68,
    );
    return (position: _clampPoint(nextPosition), velocity: nextVelocity);
  }

  Offset _clampPoint(Offset point) => Offset(
      point.dx.clamp(.025, .975).toDouble(),
      point.dy.clamp(.05, .95).toDouble());

  Offset _clampBall(Offset point) => Offset(
      point.dx.clamp(.005, .995).toDouble(),
      point.dy.clamp(.02, .98).toDouble());
}
