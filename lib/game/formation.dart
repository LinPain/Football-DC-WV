import 'dart:math' as math;
import 'package:flutter/material.dart';

enum TeamSide { home, away }
enum TacticalMentality { defensive, balanced, attacking }

class FormationSlot {
  final String position;
  final String group;
  final double nx;
  final double nz;

  const FormationSlot(this.position, this.group, this.nx, this.nz);
}

const Map<String, List<FormationSlot>> formations = {
  '4-3-3': [
    FormationSlot('GK', 'GK', -.92, 0), FormationSlot('LB', 'DEF', -.58, -.68),
    FormationSlot('CB', 'DEF', -.64, -.24), FormationSlot('CB', 'DEF', -.64, .24),
    FormationSlot('RB', 'DEF', -.58, .68), FormationSlot('CDM', 'MID', -.30, 0),
    FormationSlot('CM', 'MID', -.10, -.40), FormationSlot('CM', 'MID', -.10, .40),
    FormationSlot('LW', 'FWD', .32, -.66), FormationSlot('ST', 'FWD', .44, 0),
    FormationSlot('RW', 'FWD', .32, .66),
  ],
  '4-4-2': [
    FormationSlot('GK', 'GK', -.92, 0), FormationSlot('LB', 'DEF', -.60, -.68),
    FormationSlot('CB', 'DEF', -.65, -.24), FormationSlot('CB', 'DEF', -.65, .24),
    FormationSlot('RB', 'DEF', -.60, .68), FormationSlot('LM', 'MID', -.10, -.72),
    FormationSlot('CM', 'MID', -.18, -.22), FormationSlot('CM', 'MID', -.18, .22),
    FormationSlot('RM', 'MID', -.10, .72), FormationSlot('ST', 'FWD', .36, -.24),
    FormationSlot('ST', 'FWD', .36, .24),
  ],
  '3-5-2': [
    FormationSlot('GK', 'GK', -.92, 0), FormationSlot('CB', 'DEF', -.64, -.45),
    FormationSlot('CB', 'DEF', -.68, 0), FormationSlot('CB', 'DEF', -.64, .45),
    FormationSlot('LWB', 'MID', -.22, -.76), FormationSlot('CDM', 'MID', -.34, -.22),
    FormationSlot('CDM', 'MID', -.34, .22), FormationSlot('CAM', 'MID', .08, 0),
    FormationSlot('RWB', 'MID', -.22, .76), FormationSlot('ST', 'FWD', .38, -.26),
    FormationSlot('ST', 'FWD', .38, .26),
  ],
};

/// Port of shared/formations.ts getDynamicAnchor for the mobile pitch.
Offset dynamicFormationAnchor({
  required String formation,
  required int slotIndex,
  required TeamSide side,
  required Offset ball,
  required bool hasPossession,
  TacticalMentality mentality = TacticalMentality.balanced,
  bool kickoff = false,
}) {
  const halfLength = 52.5;
  const halfWidth = 34.0;
  final slots = formations[formation] ?? formations['4-3-3']!;
  final slot = slots[slotIndex.clamp(0, slots.length - 1)];
  final dir = side == TeamSide.home ? 1.0 : -1.0;
  if (slot.group == 'GK') {
    final goalX = -dir * (halfLength - 3.2);
    final ballX = ball.dx * 105 - halfLength;
    final ballZ = ball.dy * 68 - halfWidth;
    final ballPullX = ((ballX - goalX) * .08).clamp(-4.0, 4.0).toDouble();
    final goalZ = (ballZ * .22).clamp(-3.16, 3.16).toDouble();
    final x = kickoff ? -dir * (halfLength - 2.5) : goalX + ballPullX;
    final z = kickoff ? 0.0 : goalZ;
    return Offset((x / 105) + .5, (z / 68) + .5);
  }

  var baseX = slot.nx * (halfLength * .84);
  final baseZ = slot.nz * (halfWidth * .86);
  if (kickoff) {
    baseX = math.min(-2.5, baseX * .55 - 12);
    var baseZKickoff = baseZ;
    if (slotIndex == 9) {
      baseX = -1.2;
      baseZKickoff = 0;
    }
    final x = baseX * dir;
    final z = baseZKickoff * dir;
    return Offset((x / 105) + .5, (z / 68) + .5);
  }

  final mentalityShift = switch (mentality) {
    TacticalMentality.attacking => 7.5,
    TacticalMentality.defensive => -7.0,
    TacticalMentality.balanced => 0.0,
  };
  final possessionShift = hasPossession ? 8.0 : -6.5;
  final ballX = ball.dx * 105 - halfLength;
  final ballZ = ball.dy * 68 - halfWidth;
  final ballNormalizedX = (ballX * dir) / halfLength;
  final ballShiftX = ballNormalizedX * 18.0;
  final ballShiftZ = (ballZ * dir) * .34;
  var targetLocalX = baseX + mentalityShift + possessionShift + ballShiftX;
  var targetLocalZ = baseZ + ballShiftZ;
  if (slot.group == 'DEF') {
    targetLocalX = targetLocalX.clamp(-halfLength + 9, 18).toDouble();
  } else if (slot.group == 'MID') {
    targetLocalX = targetLocalX
        .clamp(-halfLength + 14, halfLength - 12)
        .toDouble();
  } else {
    targetLocalX = targetLocalX.clamp(-16, halfLength - 5).toDouble();
  }
  targetLocalZ =
      targetLocalZ.clamp(-halfWidth + 3.5, halfWidth - 3.5).toDouble();
  return Offset((targetLocalX * dir / 105) + .5,
      (targetLocalZ * dir / 68) + .5);
}
