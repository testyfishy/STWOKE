import '../../domain/models/nihss_models.dart';

/// Backward-compatible alias for [NihssAssessment].
typedef NihssExam = NihssAssessment;

/// Generates a concise, attending-ready plain-English deficit summary from an
/// NIHSS exam (e.g., `'Exam not started'`, `'No focal deficit'`,
/// `'L hemibody weakness · profound neglect · dysarthria'`,
/// `'R arm weakness · severe aphasia'`) instead of generic `'Minor'`/`'Moderate'`.
String summarizeNihssDeficits(NihssExam exam) {
  if (exam.completedItemCount == 0) {
    return 'Exam not started';
  }

  int s(String code) {
    if (exam.untestableItems.contains(code)) return 0;
    final v = exam.scores[code] ?? 0;
    return (v < 0 || v >= 99) ? 0 : v;
  }

  if (exam.totalScore <= 0) {
    if (exam.untestableItems.isNotEmpty) {
      return 'No focal deficit (${exam.untestableItems.length} UN)';
    }
    return 'No focal deficit';
  }

  // 1. Level of consciousness (1a)
  // Per NINDS March 2025 rules, coma (1a == 3) auto-populates default scores
  // on 1b/1c/4/5a/5b/6a/6b/8/9/11. Do NOT report those mandatory coma defaults
  // as focal findings such as "global aphasia" or "profound neglect".
  final loc = s('1a');
  if (loc >= 3) {
    final comaParts = <String>['Comatose (LOC 3)'];
    if (s('2') >= 2) {
      comaParts.add('forced gaze deviation');
    }
    if (exam.untestableItems.contains('10')) {
      comaParts.add('intubated/UN');
    }
    return comaParts.join(' · ');
  }

  final deficits = <String>[];

  if (loc == 2) {
    deficits.add('stuporous');
  } else if (loc == 1) {
    deficits.add('drowsy');
  }

  // 2. Motor strength (5a L arm, 5b R arm, 6a L leg, 6b R leg)
  final lArm = s('5a');
  final rArm = s('5b');
  final lLeg = s('6a');
  final rLeg = s('6b');
  final hasLeftMotor = lArm > 0 || lLeg > 0;
  final hasRightMotor = rArm > 0 || rLeg > 0;

  if (hasLeftMotor && hasRightMotor) {
    final leftSum = lArm + lLeg;
    final rightSum = rArm + rLeg;
    if (leftSum - rightSum >= 2) {
      deficits.add('bilateral weakness (L > R)');
    } else if (rightSum - leftSum >= 2) {
      deficits.add('bilateral weakness (R > L)');
    } else {
      deficits.add('bilateral weakness');
    }
  } else if (lArm > 0 && lLeg > 0) {
    deficits.add('L hemibody weakness');
  } else if (rArm > 0 && rLeg > 0) {
    deficits.add('R hemibody weakness');
  } else if (lArm > 0) {
    deficits.add('L arm weakness');
  } else if (rArm > 0) {
    deficits.add('R arm weakness');
  } else if (lLeg > 0) {
    deficits.add('L leg weakness');
  } else if (rLeg > 0) {
    deficits.add('R leg weakness');
  }

  // 3. Language / Aphasia (9)
  final lang = s('9');
  if (lang >= 3) {
    deficits.add('global aphasia');
  } else if (lang == 2) {
    deficits.add('severe aphasia');
  } else if (lang == 1) {
    deficits.add('mild-mod aphasia');
  }

  // 4. Extinction & Inattention / Neglect (11)
  final neglect = s('11');
  if (neglect >= 2) {
    deficits.add('profound neglect');
  } else if (neglect == 1) {
    deficits.add('hemi-inattention');
  }

  // 5. Best Gaze (2)
  final gaze = s('2');
  if (gaze >= 2) {
    deficits.add('forced gaze deviation');
  } else if (gaze == 1) {
    deficits.add('partial gaze palsy');
  }

  // 6. Visual Fields (3)
  final visual = s('3');
  if (visual >= 3) {
    deficits.add('bilateral blindness');
  } else if (visual == 2) {
    deficits.add('complete hemianopia');
  } else if (visual == 1) {
    deficits.add('partial hemianopia');
  }

  // 7. Facial Palsy (4)
  final facial = s('4');
  if (facial >= 3) {
    deficits.add('complete facial palsy');
  } else if (facial >= 1) {
    deficits.add('facial droop');
  }

  // 8. Dysarthria (10)
  final dysarthria = s('10');
  if (dysarthria >= 2) {
    deficits.add('severe dysarthria');
  } else if (dysarthria == 1) {
    deficits.add('dysarthria');
  }

  // 9. Limb Ataxia (7)
  if (s('7') > 0) {
    deficits.add('limb ataxia');
  }

  // 10. Sensory (8)
  final sensory = s('8');
  if (sensory >= 2) {
    deficits.add('severe sensory loss');
  } else if (sensory == 1) {
    deficits.add('sensory loss');
  }

  // 11. Orientation / commands if not already explained by LOC/aphasia
  if (deficits.isEmpty) {
    final locQ = s('1b');
    final locC = s('1c');
    if (locQ > 0 && locC > 0) {
      deficits.add('disoriented & impaired commands');
    } else if (locQ > 0) {
      deficits.add('disoriented');
    } else if (locC > 0) {
      deficits.add('impaired commands');
    }
  }

  if (deficits.isEmpty) {
    if (exam.untestableItems.isNotEmpty) {
      return 'No focal deficit (${exam.untestableItems.length} UN)';
    }
    return 'No focal deficit';
  }

  final visible = deficits.length > 4
      ? [...deficits.take(3), '+${deficits.length - 3} more']
      : deficits;
  final raw = visible.join(' · ');
  return '${raw[0].toUpperCase()}${raw.substring(1)}';
}
