import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../domain/models/case_package.dart';
import '../../domain/models/clinical_enums.dart';
import '../../guidelines/aha_2026/guideline_metadata.dart';
import '../../guidelines/aha_2026/ivt_contraindications.dart';
import '../../guidelines/engine/stroke_decision_engine.dart';
import '../../state/app_providers.dart';
import 'aspects_map_widget.dart';

Color _contrastOn(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : const Color(0xFF0F172A);

class DecisionTreeTab extends ConsumerStatefulWidget {
  const DecisionTreeTab({
    super.key,
    required this.casePackage,
    this.onOpenClockTab,
    this.onOpenNihssTab,
    this.onJumpToNihss,
  });

  final CasePackage casePackage;
  final VoidCallback? onOpenClockTab;
  final VoidCallback? onOpenNihssTab;
  final VoidCallback? onJumpToNihss;

  @override
  ConsumerState<DecisionTreeTab> createState() => _DecisionTreeTabState();
}

class _DecisionTreeTabState extends ConsumerState<DecisionTreeTab> {
  static const _engine = StrokeDecisionEngine();
  final ScrollController _scrollController = ScrollController();
  final _ivtSectionKey = GlobalKey();
  final _evtSectionKey = GlobalKey();
  bool _expandContraindicationsOverride = false;
  bool _expandRelativeAndBenefitDrawer = false;
  String _ctaSelectedSide = 'right'; // 'right' | 'left'

  late final TextEditingController _inrController;
  late final TextEditingController _apttController;
  late final FocusNode _inrFocusNode;
  late final FocusNode _apttFocusNode;

  Timer? _inrDebounce;
  Timer? _apttDebounce;
  bool _hasDraftInr = false;
  double? _draftInr;
  bool _hasDraftAptt = false;
  double? _draftAptt;
  bool _isEditingLabs = false;

  VoidCallback? get _jumpToNihss =>
      widget.onOpenNihssTab ?? widget.onJumpToNihss;

  @override
  void initState() {
    super.initState();
    final ds = widget.casePackage.decisionState;
    _inrController = TextEditingController(
      text: ds.labInr != null ? _formatLabNumber(ds.labInr!) : '',
    );
    _apttController = TextEditingController(
      text: ds.labAptt != null ? _formatLabNumber(ds.labAptt!) : '',
    );
    _inrFocusNode = FocusNode()..addListener(_handleLabFocusChanged);
    _apttFocusNode = FocusNode()..addListener(_handleLabFocusChanged);
  }

  void _handleLabFocusChanged() {
    final focused = _inrFocusNode.hasFocus || _apttFocusNode.hasFocus;
    if (!focused && (_hasDraftInr || _hasDraftAptt)) {
      _flushPendingLabEdits();
    }
    if (mounted && focused != _isEditingLabs) {
      setState(() => _isEditingLabs = focused);
    }
  }

  @override
  void didUpdateWidget(covariant DecisionTreeTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.casePackage.id != widget.casePackage.id) {
      // Cancel pending lab debounce timers without leaking Case A drafts to Case B
      _inrDebounce?.cancel();
      _apttDebounce?.cancel();
      _inrDebounce = null;
      _apttDebounce = null;
      _hasDraftInr = false;
      _draftInr = null;
      _hasDraftAptt = false;
      _draftAptt = null;
      _isEditingLabs = false;

      // Unfocus active IME keyboard & reset transient UI drawers/selection
      _inrFocusNode.unfocus();
      _apttFocusNode.unfocus();
      FocusManager.instance.primaryFocus?.unfocus();
      _expandContraindicationsOverride = false;
      _expandRelativeAndBenefitDrawer = false;
      _ctaSelectedSide = 'right';

      final ds = widget.casePackage.decisionState;
      _inrController.text =
          ds.labInr != null ? _formatLabNumber(ds.labInr!) : '';
      _apttController.text =
          ds.labAptt != null ? _formatLabNumber(ds.labAptt!) : '';

      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      return;
    }

    // Same case: sync external changes to labInr/labAptt when field is unfocused
    final ds = widget.casePackage.decisionState;
    if (!_inrFocusNode.hasFocus && !_hasDraftInr) {
      final currentParsed = double.tryParse(_inrController.text.trim());
      if (currentParsed != ds.labInr) {
        _inrController.text =
            ds.labInr != null ? _formatLabNumber(ds.labInr!) : '';
      }
    }
    if (!_apttFocusNode.hasFocus && !_hasDraftAptt) {
      final currentParsed = double.tryParse(_apttController.text.trim());
      if (currentParsed != ds.labAptt) {
        _apttController.text =
            ds.labAptt != null ? _formatLabNumber(ds.labAptt!) : '';
      }
    }
  }

  @override
  void dispose() {
    _inrDebounce?.cancel();
    _apttDebounce?.cancel();
    _inrFocusNode
      ..removeListener(_handleLabFocusChanged)
      ..dispose();
    _apttFocusNode
      ..removeListener(_handleLabFocusChanged)
      ..dispose();
    _inrController.dispose();
    _apttController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  static String _formatLabNumber(double value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toString();
  }

  CaseDecisionState _effectiveDecisionState(CaseDecisionState base) {
    var ds = base;
    if (_hasDraftInr) {
      final nextAbs = Set<String>.from(ds.hitAbsoluteContraindications);
      final triggersStop = _draftInr != null && _draftInr! > 1.7;
      if (triggersStop) {
        nextAbs.add('lab_inr_gt_1_7');
      } else {
        nextAbs.remove('lab_inr_gt_1_7');
      }
      ds = ds.copyWith(
        labInr: _draftInr,
        clearLabInr: _draftInr == null,
        hitAbsoluteContraindications: nextAbs,
        contraindicationsCleared:
            triggersStop ? false : ds.contraindicationsCleared,
      );
    }
    if (_hasDraftAptt) {
      final nextAbs = Set<String>.from(ds.hitAbsoluteContraindications);
      final triggersStop = _draftAptt != null && _draftAptt! > 40.0;
      if (triggersStop) {
        nextAbs.add('lab_aptt_gt_40s');
      } else {
        nextAbs.remove('lab_aptt_gt_40s');
      }
      ds = ds.copyWith(
        labAptt: _draftAptt,
        clearLabAptt: _draftAptt == null,
        hitAbsoluteContraindications: nextAbs,
        contraindicationsCleared:
            triggersStop ? false : ds.contraindicationsCleared,
      );
    }
    return ds;
  }

  Future<void> _updateDecision(CaseDecisionState next) async {
    final targetId = widget.casePackage.id;
    final fresh = ref.read(caseByIdProvider(targetId)) ?? widget.casePackage;
    await ref.read(casesProvider.notifier).updateCase(
          fresh.copyWith(decisionState: next),
        );
  }

  void _flushPendingLabEdits() {
    final hadInr = _hasDraftInr;
    final hadAptt = _hasDraftAptt;
    _inrDebounce?.cancel();
    _apttDebounce?.cancel();
    _inrDebounce = null;
    _apttDebounce = null;
    if (!hadInr && !hadAptt) return;

    final fresh =
        ref.read(caseByIdProvider(widget.casePackage.id)) ?? widget.casePackage;
    final merged = _effectiveDecisionState(fresh.decisionState);
    _hasDraftInr = false;
    _draftInr = null;
    _hasDraftAptt = false;
    _draftAptt = null;
    unawaited(_updateDecision(merged));
  }

  void _finishEditingLabs() {
    _flushPendingLabEdits();
    _inrFocusNode.unfocus();
    _apttFocusNode.unfocus();
    FocusScope.of(context).unfocus();
  }

  Future<void> _setOnAnticoagulant(bool onAnticoag) async {
    final ds = _effectiveDecisionState(widget.casePackage.decisionState);
    if (!onAnticoag) {
      _inrDebounce?.cancel();
      _apttDebounce?.cancel();
      _hasDraftInr = false;
      _draftInr = null;
      _hasDraftAptt = false;
      _draftAptt = null;
      _inrController.clear();
      _apttController.clear();
      final nextAbs = Set<String>.from(ds.hitAbsoluteContraindications)
        ..remove('lab_inr_gt_1_7')
        ..remove('lab_aptt_gt_40s');
      final nextRel = Set<String>.from(ds.hitRelativeContraindications)
        ..remove('doac_exposure_lt48h');
      await _updateDecision(
        ds.copyWith(
          onAnticoagulant: false,
          clearAnticoagAgent: true,
          clearAnticoagLastDose: true,
          clearLabInr: true,
          clearLabAptt: true,
          hitAbsoluteContraindications: nextAbs,
          hitRelativeContraindications: nextRel,
        ),
      );
      return;
    }
    await _updateDecision(ds.copyWith(onAnticoagulant: true));
  }

  Future<void> _setAnticoagAgentAndDose({
    String? agent,
    String? lastDose,
  }) async {
    final ds = _effectiveDecisionState(widget.casePackage.decisionState);
    final nextAgent = agent ?? ds.anticoagAgent;
    final nextDose = lastDose ?? ds.anticoagLastDose;
    final isDoacUnder48 = nextAgent == 'doac' && nextDose == 'lt_48h';
    final nextRel = Set<String>.from(ds.hitRelativeContraindications);
    if (isDoacUnder48) {
      nextRel.add('doac_exposure_lt48h');
    } else if (ds.anticoagAgent == 'doac' && ds.anticoagLastDose == 'lt_48h') {
      nextRel.remove('doac_exposure_lt48h');
    }
    await _updateDecision(
      ds.copyWith(
        onAnticoagulant: true,
        anticoagAgent: nextAgent,
        anticoagLastDose: nextDose,
        hitRelativeContraindications: nextRel,
      ),
    );
  }

  void _onLabInrChanged(String raw) {
    final trimmed = raw.trim();
    if (trimmed.endsWith('.') && trimmed != '.') {
      // Mid-decimal typing (e.g. "2.") — wait for next digit without churn
      return;
    }
    final parsed = trimmed.isEmpty ? null : double.tryParse(trimmed);
    if (trimmed.isNotEmpty && parsed == null) return;
    final baseInr = widget.casePackage.decisionState.labInr;
    if (!_hasDraftInr && parsed == baseInr) return;

    setState(() {
      _hasDraftInr = true;
      _draftInr = parsed;
    });

    _inrDebounce?.cancel();
    _inrDebounce = Timer(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      _flushPendingLabEdits();
    });
  }

  void _onLabApttChanged(String raw) {
    final trimmed = raw.trim();
    if (trimmed.endsWith('.') && trimmed != '.') {
      return;
    }
    final parsed = trimmed.isEmpty ? null : double.tryParse(trimmed);
    if (trimmed.isNotEmpty && parsed == null) return;
    final baseAptt = widget.casePackage.decisionState.labAptt;
    if (!_hasDraftAptt && parsed == baseAptt) return;

    setState(() {
      _hasDraftAptt = true;
      _draftAptt = parsed;
    });

    _apttDebounce?.cancel();
    _apttDebounce = Timer(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      _flushPendingLabEdits();
    });
  }

  Future<void> _setAspectsLoss(bool hasLoss) async {
    final ds = widget.casePackage.decisionState;
    if (!hasLoss) {
      await _updateDecision(
        ds.copyWith(
          hasAspectsLoss: false,
          aspectsScore: 10,
          aspectsRegions: const {},
          aspectsBand: AspectsBand.high6To10,
        ),
      );
      return;
    }
    final nextScore = ds.aspectsScore == 10 ? 9 : ds.aspectsScore;
    await _updateDecision(
      ds.copyWith(
        hasAspectsLoss: true,
        aspectsScore: nextScore,
        aspectsBand: AspectsBand.fromScore(nextScore),
      ),
    );
  }

  Future<void> _setAspectsScore(int nextScore) async {
    final clamped = nextScore.clamp(0, 10);
    final ds = widget.casePackage.decisionState;
    await _updateDecision(
      ds.copyWith(
        hasAspectsLoss: clamped < 10 ? true : ds.hasAspectsLoss,
        aspectsScore: clamped,
        aspectsBand: AspectsBand.fromScore(clamped),
      ),
    );
  }

  Future<void> _toggleAspectsRegion(String code) async {
    final ds = widget.casePackage.decisionState;
    final nextRegions = Set<String>.from(ds.aspectsRegions);
    if (nextRegions.contains(code)) {
      nextRegions.remove(code);
    } else {
      nextRegions.add(code);
    }
    final nextScore = computeAspectsScore(nextRegions);
    await _updateDecision(
      ds.copyWith(
        hasAspectsLoss: true,
        aspectsRegions: nextRegions,
        aspectsScore: nextScore,
        aspectsBand: AspectsBand.fromScore(nextScore),
      ),
    );
  }

  Future<void> _toggleCtaOcclusion(String key) async {
    final ds = widget.casePackage.decisionState;
    final next = Set<String>.from(ds.ctaOcclusions);
    if (next.contains(key)) {
      next.remove(key);
    } else {
      next.add(key);
    }
    final derivedType = CtaVesselCatalog.primaryVesselType(
      next,
      m2IsDominant: ds.m2Dominance,
      fallback: VesselOcclusionType.pending,
    );
    await _updateDecision(
      ds.copyWith(
        ctaOcclusions: next,
        vesselOcclusion: derivedType,
      ),
    );
  }

  Future<void> _setCtaNoOcclusion() async {
    final ds = widget.casePackage.decisionState;
    await _updateDecision(
      ds.copyWith(
        ctaOcclusions: const {},
        vesselOcclusion: VesselOcclusionType.none,
      ),
    );
  }

  Future<void> _setCtaPending() async {
    final ds = widget.casePackage.decisionState;
    await _updateDecision(
      ds.copyWith(
        ctaOcclusions: const {},
        vesselOcclusion: VesselOcclusionType.pending,
      ),
    );
  }

  Future<void> _toggleAbsoluteContraindication(String id) async {
    final ds = _effectiveDecisionState(widget.casePackage.decisionState);
    final wasActive = ds.effectiveAbsoluteContraindications.contains(id);
    final adding = !wasActive;
    final clearedInr =
        wasActive && id == 'lab_inr_gt_1_7' && ds.labInr != null && ds.labInr! > 1.7;
    final clearedAptt =
        wasActive && id == 'lab_aptt_gt_40s' && ds.labAptt != null && ds.labAptt! > 40.0;

    if (clearedInr) {
      _inrDebounce?.cancel();
      _hasDraftInr = false;
      _draftInr = null;
      _inrController.clear();
    }
    if (clearedAptt) {
      _apttDebounce?.cancel();
      _hasDraftAptt = false;
      _draftAptt = null;
      _apttController.clear();
    }

    var nextDs = ds.toggleAbsoluteContraindication(id);
    if (id == 'ich_on_ncct') {
      nextDs = nextDs.copyWith(ncctShowsIch: adding);
    }

    await _updateDecision(nextDs);
    if (!mounted) return;

    if (clearedInr || clearedAptt) {
      final clearedLabel = clearedInr ? 'INR > 1.7' : 'aPTT > 40 s';
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Cleared $clearedLabel override and Anticoagulation Gate lab value.',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
    }

    if (adding) {
      setState(() => _expandContraindicationsOverride = false);
      // Immediately jump clinician focus to EVT / Next Steps on absolute short-circuit.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _evtSectionKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
  }

  Future<void> _toggleRelativeContraindication(String id) async {
    final ds = _effectiveDecisionState(widget.casePackage.decisionState);
    final clearedDoac = id == 'doac_exposure_lt48h' &&
        ds.autoWiredRelativeContraindications.contains('doac_exposure_lt48h');
    final nextDs = ds.toggleRelativeContraindication(id);
    await _updateDecision(nextDs);
    if (!mounted) return;
    if (clearedDoac) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Cleared DOAC < 48 h caution (updated Anticoagulation Gate timing to Unknown).',
            ),
            duration: Duration(seconds: 2),
          ),
        );
    }
  }

  Future<void> _toggleRelativeGroup(List<String> ids) async {
    final ds = _effectiveDecisionState(widget.casePackage.decisionState);
    final anySelected = ids.any(ds.effectiveRelativeContraindications.contains);
    var nextDs = ds;
    bool clearedDoac = false;
    if (anySelected) {
      for (final id in ids) {
        if (nextDs.effectiveRelativeContraindications.contains(id)) {
          if (id == 'doac_exposure_lt48h' &&
              nextDs.autoWiredRelativeContraindications
                  .contains('doac_exposure_lt48h')) {
            clearedDoac = true;
          }
          nextDs = nextDs.toggleRelativeContraindication(id);
        }
      }
    } else {
      final nextRel = Set<String>.from(ds.hitRelativeContraindications)
        ..addAll(ids);
      nextDs = ds.copyWith(hitRelativeContraindications: nextRel);
    }
    await _updateDecision(nextDs);
    if (!mounted) return;
    if (clearedDoac) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Cleared DOAC < 48 h caution (updated Anticoagulation Gate timing to Unknown).',
            ),
            duration: Duration(seconds: 2),
          ),
        );
    }
  }

  Future<void> _handleClearExclusionsForIvt() async {
    final ds = _effectiveDecisionState(widget.casePackage.decisionState);
    var clearAutoWiredLabs = false;

    if (ds.hasAutoWiredAbsoluteContraindication) {
      final reasons = ds.autoWiredExclusionBlockReasons.join('\n• ');
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Elevated Lab Override Active'),
          content: Text(
            'The Anticoagulation Gate currently blocks IVT due to:\n• $reasons\n\nClear these elevated lab value(s) as well to mark exclusions negative?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep Lab Override'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Clear Lab & Mark Clear'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      clearAutoWiredLabs = true;
      if (ds.labInr != null && ds.labInr! > 1.7) {
        _inrDebounce?.cancel();
        _hasDraftInr = false;
        _draftInr = null;
        _inrController.clear();
      }
      if (ds.labAptt != null && ds.labAptt! > 40.0) {
        _apttDebounce?.cancel();
        _hasDraftAptt = false;
        _draftAptt = null;
        _apttController.clear();
      }
    }

    final nextDs = ds
        .clearExclusionsForIvt(clearAutoWiredLabs: clearAutoWiredLabs)
        .copyWith(
          ncctShowsIch: ds.ncctShowsIch == true ? false : ds.ncctShowsIch,
        );
    await _updateDecision(nextDs);
    if (!mounted) return;
    setState(() => _expandContraindicationsOverride = false);
  }

  void _scrollToKey(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  String _shortIvtSummaryLabel(IvtDecisionStatus status) => switch (status) {
        IvtDecisionStatus.hemorrhageStop => 'ICH Stop',
        IvtDecisionStatus.contraindicatedShortCircuit => 'Stopped',
        IvtDecisionStatus.eligibleAcuteWindow => 'Criteria Met',
        IvtDecisionStatus.eligibleExtendedOrWakeUp => 'Extended Met',
        IvtDecisionStatus.needsAdvancedImaging => 'Needs Imaging',
        IvtDecisionStatus.pediatricSpecialistReview => 'Peds Review',
        IvtDecisionStatus.minorNonDisablingNoIvt => 'Minor · No IVT',
        IvtDecisionStatus.outsideIvtWindow => '> 24 h',
        IvtDecisionStatus.pendingInputs => 'Pending',
      };

  String _shortEvtSummaryLabel(EvtDecisionStatus status) => switch (status) {
        EvtDecisionStatus.candidateEarlyWindow ||
        EvtDecisionStatus.candidateExtendedWindow ||
        EvtDecisionStatus.candidateLargeCore ||
        EvtDecisionStatus.candidateBasilarPosterior ||
        EvtDecisionStatus.candidateDominantM2 =>
          'Candidate',
        EvtDecisionStatus.pediatricEvtConsult => 'Peds Consult',
        EvtDecisionStatus.hemorrhageStop => 'ICH Stop',
        EvtDecisionStatus.notRecommendedNoBenefit => 'No Benefit',
        EvtDecisionStatus.insufficientDataIdd => 'IDD',
        EvtDecisionStatus.pendingCta => 'CTA Pending',
        EvtDecisionStatus.pendingSelectionCriteria => 'Pending',
        EvtDecisionStatus.noTargetOcclusion => 'No LVO',
        EvtDecisionStatus.unlikelyBeyond24h => '> 24 h',
      };

  String _formatLkwStripValue(LkwWindowCategory? window, int? elapsedMinutes) {
    if (window == null) return 'Not set';
    if (elapsedMinutes != null &&
        window != LkwWindowCategory.wakeUpUnknown) {
      final safeMins = elapsedMinutes < 0 ? 0 : elapsedMinutes;
      final hours = safeMins ~/ 60;
      final mins = safeMins % 60;
      final elapsedLabel = hours == 0
          ? '${mins}m'
          : (mins == 0 ? '${hours}h' : '${hours}h ${mins}m');
      return '$elapsedLabel · ${window.shortLabel}';
    }
    return window.shortLabel;
  }

  @override
  Widget build(BuildContext context) {
    final pkg = widget.casePackage;
    final ds = _effectiveDecisionState(pkg.decisionState);
    final latestNihss = pkg.latestNihss?.totalScore;
    final window = pkg.metrics.effectiveWindow();
    final elapsedLkwMins = pkg.metrics.elapsedSinceLkwMinutes();
    final lkwStripText = _formatLkwStripValue(window, elapsedLkwMins);
    final settings = ref.watch(privacySettingsProvider);
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    final batheStatusText = switch (ds.disablingDeficit) {
      true => 'Disabling',
      false => 'Non-Disabling',
      null => 'Pending',
    };
    final batheStatusColor = switch (ds.disablingDeficit) {
      true => palette.caution,
      false => palette.accent,
      null => palette.mutedText,
    };
    final batheStatusSurface = switch (ds.disablingDeficit) {
      true => palette.cautionSurface,
      false => palette.accentSurface,
      null => palette.surface,
    };

    final eval = _engine.evaluate(
      pathwayMode: pkg.pathwayMode,
      latestNihss: latestNihss,
      window: window,
      state: ds,
    );

    final isPeds = pkg.pathwayMode == PathwayMode.pediatric;
    final isHemorrhageStop = eval.ivtStatus == IvtDecisionStatus.hemorrhageStop;
    final showPathwayToggle = settings.enablePediatricSection || isPeds;
    final normalizedPedAgeBand =
        PediatricAgeBandIds.normalizeLegacy(ds.pediatricAgeBand);

    // Keep open while editing numeric labs so typing INR/aPTT never causes
    // sudden mid-keystroke layout collapse below the TextField.
    final showAbsoluteWall = _expandContraindicationsOverride ||
        (!eval.isIvtShortCircuited && !ds.contraindicationsCleared) ||
        (_isEditingLabs && !ds.contraindicationsCleared);

    final showContraindicationsCard =
        eval.ivtStatus != IvtDecisionStatus.minorNonDisablingNoIvt &&
            eval.ivtStatus != IvtDecisionStatus.outsideIvtWindow &&
            !isHemorrhageStop;

    // Hide Advanced Imaging (CTP / MRI) completely when LKW window is < 4.5 h;
    // show automatically when > 4.5 h (4.5-6h, 6-9h, 9-24h, >24h, Wake-Up, or unset).
    final showAdvancedImagingCard = !isPeds &&
        !isHemorrhageStop &&
        window != LkwWindowCategory.under4_5h;

    final effectiveAbsHits = ds.effectiveAbsoluteContraindications;
    final effectiveRelHits = ds.effectiveRelativeContraindications;
    final effectiveAspects = ds.effectiveAspectsBand;

    final hasAnteriorLvoSelected = ds.ctaOcclusions.isNotEmpty
        ? ds.ctaOcclusions.any(CtaVesselCatalog.anteriorLvoKeys.contains)
        : ds.vesselOcclusion == VesselOcclusionType.anteriorLvo;
    final hasBasilarSelected = ds.ctaOcclusions.isNotEmpty
        ? ds.ctaOcclusions.contains(CtaVesselCatalog.basilarKey)
        : ds.vesselOcclusion == VesselOcclusionType.basilarPosterior;
    final hasM2Selected = ds.ctaOcclusions.any(CtaVesselCatalog.m2Keys.contains);
    final hasDominantM2Selected = ds.ctaOcclusions.isNotEmpty
        ? (hasM2Selected && ds.m2Dominance == true)
        : ds.vesselOcclusion == VesselOcclusionType.dominantProxM2;
    final hasAnyEvtTarget = ds.hasAnyEvtTargetOcclusion;

    final showLargeCoreGate = !isPeds &&
        hasAnteriorLvoSelected &&
        ds.preStrokeMrs == PreStrokeMrsBand.mrs0To1 &&
        window != null &&
        ((window.isEarlyEvt0To6h &&
                effectiveAspects == AspectsBand.veryLarge0To2) ||
            (window.isLateEvt6To24h &&
                effectiveAspects == AspectsBand.largeCore3To5));

    final showEvtAvailabilityToggle = !isPeds &&
        ds.hasAnteriorLvoOrM2Occlusion &&
        (window == LkwWindowCategory.h4_5To6 ||
            window == LkwWindowCategory.h6To9 ||
            window == LkwWindowCategory.h9To24 ||
            window == LkwWindowCategory.wakeUpUnknown);

    final showPediatricSalvageableGate = isPeds &&
        ds.hasAnteriorLvoOcclusion &&
        window != LkwWindowCategory.over24h &&
        (normalizedPedAgeBand == PediatricAgeBandIds.youngChild28dTo5y ||
            (normalizedPedAgeBand == PediatricAgeBandIds.child6To17y &&
                window != null &&
                window.isLateEvt6To24h));

    final ivtPillColor = _ivtColor(eval.ivtStatus, palette);
    final ivtPillSurface = _ivtSurface(eval.ivtStatus, palette);
    final evtPillColor = _evtColor(eval.evtStatus, palette);
    final evtPillSurface = _evtSurface(eval.evtStatus, palette);

    final topBannerText = isHemorrhageStop
        ? (isPeds
            ? 'Pediatric Hemorrhagic Stroke Transition · ${eval.metadata.citation}'
            : '2022 AHA/ASA ICH Protocol · ${eval.metadata.citation}')
        : '${eval.metadata.auditStatus.badgeLabel} · ${eval.metadata.citation}';

    return Column(
      children: [
        // Compact Pinned Live Verdict Summary Strip (IVT + EVT at a glance without scrolling)
        Container(
          key: const Key('decision_tree_verdict_strip'),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border(
              bottom: BorderSide(
                color: palette.isHighContrast
                    ? palette.strongBorder
                    : palette.border,
                width: palette.borderWidth,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: _VerdictQuickChip(
                  key: const Key('verdict_strip_ivt_pill'),
                  prefix: 'IVT',
                  statusText: _shortIvtSummaryLabel(eval.ivtStatus),
                  icon: _ivtIcon(eval.ivtStatus),
                  color: ivtPillColor,
                  surface: ivtPillSurface,
                  onTap: () => _scrollToKey(_ivtSectionKey),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _VerdictQuickChip(
                  key: const Key('verdict_strip_evt_pill'),
                  prefix: 'EVT',
                  statusText: _shortEvtSummaryLabel(eval.evtStatus),
                  icon: _evtIcon(eval.evtStatus),
                  color: evtPillColor,
                  surface: evtPillSurface,
                  onTap: () => _scrollToKey(_evtSectionKey),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            key: const Key('decision_tree_list'),
            controller: _scrollController,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
        // Guideline Reference Status Banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isHemorrhageStop
                ? palette.criticalSurface
                : palette.clearSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isHemorrhageStop ? palette.critical : palette.clear,
              width: palette.borderWidth,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isHemorrhageStop
                    ? Icons.emergency_outlined
                    : Icons.menu_book_outlined,
                size: 16,
                color: isHemorrhageStop ? palette.critical : palette.clear,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  topBannerText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isHemorrhageStop ? palette.critical : palette.clear,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // 1. Synced Case Context + Binary CT Bleed / Glucose Gate (Zero Duplicate Time Entry)
        Card(
          key: const Key('decision_tree_context_card'),
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    Text(
                      'Case Context & CT Gate',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (showPathwayToggle)
                      SegmentedButton<PathwayMode>(
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                        ),
                        segments: const [
                          ButtonSegment(
                            value: PathwayMode.adult,
                            label: Text('Adult'),
                          ),
                          ButtonSegment(
                            value: PathwayMode.pediatric,
                            label: Text('Peds'),
                          ),
                        ],
                        selected: {pkg.pathwayMode},
                        onSelectionChanged: (s) async {
                          final mode = s.first;
                          final updatedHistory = pkg.nihssHistory
                              .map(
                                (n) => n.copyWith(
                                  isPediatric: mode == PathwayMode.pediatric,
                                ),
                              )
                              .toList();
                          await ref.read(casesProvider.notifier).updateCase(
                                pkg.copyWith(
                                  pathwayMode: mode,
                                  nihssHistory: updatedHistory,
                                ),
                              );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                // Synced Case Package Status Strip: LKW Window, NIHSS, BATHE
                Wrap(
                  key: const Key('decision_tree_synced_strip'),
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _SyncedStatusPill(
                      key: const Key('tree_status_lkw'),
                      icon: Icons.schedule,
                      label: 'LKW Window',
                      value: lkwStripText,
                      accentColor: window == null
                          ? palette.caution
                          : (window == LkwWindowCategory.under4_5h
                              ? palette.clear
                              : palette.caution),
                      surfaceColor: window == null
                          ? palette.cautionSurface
                          : (window == LkwWindowCategory.under4_5h
                              ? palette.clearSurface
                              : palette.cautionSurface),
                      onTap: widget.onOpenClockTab,
                    ),
                    if (window == null && widget.onOpenClockTab != null)
                      ActionChip(
                        key: const Key('tree_set_time_in_clock_chip'),
                        visualDensity: VisualDensity.compact,
                        backgroundColor: palette.accentSurface,
                        side: BorderSide(
                          color: palette.accent,
                          width: palette.borderWidth,
                        ),
                        avatar: Icon(
                          Icons.schedule_outlined,
                          size: 16,
                          color: palette.accent,
                        ),
                        label: Text(
                          'Set Time in Clock →',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: palette.accent,
                          ),
                        ),
                        onPressed: widget.onOpenClockTab,
                      ),
                    _SyncedStatusPill(
                      key: const Key('tree_status_nihss'),
                      icon: Icons.fact_check_outlined,
                      label: isPeds ? 'PedNIHSS' : 'NIHSS',
                      value: latestNihss != null ? '$latestNihss' : 'Pending',
                      accentColor: latestNihss != null
                          ? (isPeds ? palette.pediatric : palette.accent)
                          : palette.mutedText,
                      surfaceColor: latestNihss != null
                          ? (isPeds
                              ? palette.pediatricSurface
                              : palette.accentSurface)
                          : palette.surface,
                      onTap: _jumpToNihss,
                    ),
                    _SyncedStatusPill(
                      key: const Key('tree_status_bathe'),
                      icon: Icons.accessibility_new,
                      label: 'BATHE',
                      value: batheStatusText,
                      accentColor: batheStatusColor,
                      surfaceColor: batheStatusSurface,
                      onTap: _jumpToNihss,
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Single Clean Binary Intracranial Bleed Gate + POC Glucose Checked
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _BinaryCtBleedGate(
                      value: ds.ncctShowsIch,
                      onChanged: (showsIch) => _updateDecision(
                        ds.copyWith(
                          ncctShowsIch: showsIch,
                          hitAbsoluteContraindications: showsIch
                              ? ds.hitAbsoluteContraindications
                              : (Set<String>.from(
                                  ds.hitAbsoluteContraindications,
                                )..remove('ich_on_ncct')),
                        ),
                      ),
                    ),
                    FilterChip(
                      key: const Key('tree_poc_glucose_chip'),
                      avatar: Icon(
                        ds.glucoseChecked
                            ? Icons.check_circle
                            : Icons.bloodtype_outlined,
                        size: 16,
                        color: ds.glucoseChecked
                            ? palette.clear
                            : palette.mutedText,
                      ),
                      label: const Text('POC Glucose Checked'),
                      selected: ds.glucoseChecked,
                      selectedColor: palette.clearSurface,
                      onSelected: (v) =>
                          _updateDecision(ds.copyWith(glucoseChecked: v)),
                    ),
                  ],
                ),

                // NCCT ASPECTS Loss Gate + Numeric Stepper + Collapsible 10-Region ASPECTS Map
                if (!isPeds && ds.ncctShowsIch != true) ...[
                  const SizedBox(height: 10),
                  _AspectsLossGateSection(
                    caseId: pkg.id,
                    decisionState: ds,
                    onSetAspectsLoss: _setAspectsLoss,
                    onSetSide: (side) =>
                        _updateDecision(ds.copyWith(aspectsSide: side)),
                    onSetScore: _setAspectsScore,
                    onToggleRegion: _toggleAspectsRegion,
                    onResetRegions: () => _updateDecision(
                      ds.copyWith(
                        aspectsRegions: const {},
                        aspectsScore: 10,
                        aspectsBand: AspectsBand.high6To10,
                      ),
                    ),
                  ),
                ],

                // Anticoagulation Case Context Gate (Auto-wires INR > 1.7, aPTT > 40, DOAC < 48h)
                if (ds.ncctShowsIch != true) ...[
                  const SizedBox(height: 10),
                  _AnticoagulationGateSection(
                    decisionState: ds,
                    inrController: _inrController,
                    apttController: _apttController,
                    inrFocusNode: _inrFocusNode,
                    apttFocusNode: _apttFocusNode,
                    isEditingLabs: _isEditingLabs,
                    onDoneEditingLabs: _finishEditingLabs,
                    onSetOnAnticoagulant: _setOnAnticoagulant,
                    onSelectAgent: (agent) =>
                        _setAnticoagAgentAndDose(agent: agent),
                    onSelectLastDose: (dose) =>
                        _setAnticoagAgentAndDose(lastDose: dose),
                    onInrChanged: _onLabInrChanged,
                    onApttChanged: _onLabApttChanged,
                  ),
                ],

                // Pediatric Categorical Age Band Chips (Zero DOB / Exact Age) + SCD Alert
                if (isPeds) ...[
                  const Divider(height: 22),
                  Text(
                    'Pediatric Age Band (Figure 3 · Categorical Only, Zero DOB)',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.pediatric,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final band in PediatricAgeBandIds.all)
                        ChoiceChip(
                          label: Text(band.label),
                          selected: normalizedPedAgeBand == band.id,
                          selectedColor: palette.pediatricSurface,
                          onSelected: (_) => _updateDecision(
                            ds.copyWith(pediatricAgeBand: band.id),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Sickle Cell Disease (SCD) Alert',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: palette.pediatric,
                      ),
                    ),
                    subtitle: const Text(
                      'IVT risk/benefit unknown in <18y (Knowledge Gap) · Urgent Pediatric Hematology consult',
                    ),
                    value: ds.pediatricSickleCellAlert,
                    onChanged: (v) => _updateDecision(
                      ds.copyWith(pediatricSickleCellAlert: v),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 8),

        // 1B. RAPID CODE ICH STOP-GATE (Adult 2022 ICH vs Dedicated Pediatric Hemorrhagic Transition)
        if (!isPeds && isHemorrhageStop) ...[
          _IchRapidStopGateCard(
            decisionState: ds,
            bpGuidance: _engine.evaluateIchPeakBp(ds.ichPeakSbpRange),
            onSelectPeakSbp: (range) => _updateDecision(
              ds.copyWith(ichPeakSbpRange: range),
            ),
            onToggleAnticoagulant: (onAnticoag) =>
                _setOnAnticoagulant(onAnticoag),
            onSelectAgent: (agent) => _setAnticoagAgentAndDose(agent: agent),
          ),
          const SizedBox(height: 12),
        ] else if (isPeds && isHemorrhageStop) ...[
          const _PediatricIchTransitionCard(),
          const SizedBox(height: 12),
        ],

        // 2. RAPID IVT EXCLUSION SCREEN — TOP PRIORITY ("Fastest Way to Contraindicate IVT")
        // Row A: Objective Lab & Vital Instant-Exclusion Chips
        // Row B: Continuous Rapid-Fire 2026 Table 8 Absolute Contraindications + Clear CTA
        // Row C: High-Yield 2026 Relative Exclusions Quick Strip (Amber) + All 18 Relative & 9 Benefit > Risk Drawer
        if (showContraindicationsCard) ...[
          Card(
            key: const Key('rapid_exclusion_card'),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: eval.isIvtShortCircuited
                    ? palette.critical
                    : (ds.contraindicationsCleared
                        ? palette.clear
                        : palette.critical),
                width: palette.isHighContrast ? 2.0 : 1.4,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        eval.isIvtShortCircuited
                            ? Icons.block
                            : (ds.contraindicationsCleared
                                ? Icons.verified_outlined
                                : Icons.bolt_rounded),
                        color: eval.isIvtShortCircuited
                            ? palette.critical
                            : (ds.contraindicationsCleared
                                ? palette.clear
                                : palette.critical),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Rapid IVT Exclusion Screen',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton(
                        key: const Key('rapid_exclusion_edit_toggle'),
                        onPressed: () => setState(
                          () => _expandContraindicationsOverride =
                              !showAbsoluteWall,
                        ),
                        child: Text(showAbsoluteWall ? 'Hide' : 'Edit'),
                      ),
                    ],
                  ),
                  if (eval.isIvtShortCircuited && !showAbsoluteWall) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Short-circuited due to: ${eval.shortCircuitReasons.join(" · ")}. Moved straight to EVT below.',
                      style: TextStyle(
                        color: palette.critical,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ] else if (ds.contraindicationsCleared &&
                      !showAbsoluteWall) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Objective labs/BP & all Table 8 absolute contraindications screened negative.',
                      style: TextStyle(
                        color: palette.clear,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  if (showAbsoluteWall) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Tap ANY objective lab/BP cutoff or Table 8 absolute exclusion to stop IVT and jump straight to EVT.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.mutedText,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // ROW A — Objective Lab & Vital Instant-Exclusion Chips
                    Text(
                      'Objective Labs & BP (1-Tap Instant IVT Stop)',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.critical,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      key: const Key('rapid_exclusion_row_a'),
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final item in kObjectiveInstantExclusions)
                          _QuickExclusionChip(
                            key: Key('exclusion_chip_${item.id}'),
                            label: item.chipLabel ?? item.shortTitle,
                            selected: effectiveAbsHits.contains(item.id),
                            icon: effectiveAbsHits.contains(item.id)
                                ? Icons.cancel
                                : Icons.warning_amber_rounded,
                            accentColor: palette.critical,
                            surfaceColor: palette.criticalSurface,
                            emphasizeUnselected: true,
                            onTap: () =>
                                _toggleAbsoluteContraindication(item.id),
                          ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // ROW B — Continuous Rapid-Fire 2026 Table 8 Absolute Contraindications (8 remaining)
                    Text(
                      '2026 Table 8 Absolute Contraindications',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.critical,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Column(
                      key: const Key('rapid_exclusion_row_b'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final item
                            in kRapidFireAbsoluteContraindications) ...[
                          _Table8ContraTile(
                            item: item,
                            isSelected: effectiveAbsHits.contains(item.id),
                            onTap: () =>
                                _toggleAbsoluteContraindication(item.id),
                          ),
                          const SizedBox(height: 6),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (ds.hasAutoWiredAbsoluteContraindication) ...[
                      Container(
                        key: const Key('clear_ivt_autowired_warning'),
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: palette.criticalSurface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: palette.critical,
                            width: palette.borderWidth,
                          ),
                        ),
                        child: Text(
                          'Auto-wired IVT stop active: ${ds.autoWiredExclusionBlockReasons.join(' · ')}. Tap the highlighted chip above or confirm below to clear.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: palette.critical,
                          ),
                        ),
                      ),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('clear_for_ivt_button'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          backgroundColor: palette.clear,
                          foregroundColor: _contrastOn(palette.clear),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        onPressed: _handleClearExclusionsForIvt,
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('NO SELECTED EXCLUSIONS PRESENT'),
                      ),
                    ),
                  ],

                  // ROW C — High-Yield 2026 Relative Exclusions Quick Strip (Amber — Does NOT auto-short-circuit)
                  const Divider(height: 22),
                  Text(
                    'High-Yield Relative Exclusions (Individualize · Does NOT Auto-Stop IVT)',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: palette.caution,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    key: const Key('rapid_exclusion_row_c'),
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final spec in kHighYieldRelativeChips)
                        _QuickExclusionChip(
                          key: Key('relative_quick_${spec.keyId}'),
                          label: spec.label,
                          selected: spec.relativeIds.any(
                            effectiveRelHits.contains,
                          ),
                          icon: spec.relativeIds.any(
                            effectiveRelHits.contains,
                          )
                              ? Icons.warning_amber_rounded
                              : Icons.info_outline,
                          accentColor: palette.caution,
                          surfaceColor: palette.cautionSurface,
                          emphasizeUnselected: false,
                          onTap: () => _toggleRelativeGroup(spec.relativeIds),
                        ),
                    ],
                  ),

                  // 1-Tap Collapsible All 18 Relative & 9 Benefit > Risk Drawer
                  const SizedBox(height: 10),
                  InkWell(
                    key: const Key('all_relative_benefit_drawer_toggle'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(
                      () => _expandRelativeAndBenefitDrawer =
                          !_expandRelativeAndBenefitDrawer,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 6,
                        horizontal: 4,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.playlist_add_check_outlined,
                            size: 20,
                            color: palette.caution,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'All 18 Relative & 9 Benefit > Risk',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  effectiveRelHits.isEmpty
                                      ? '2026 Table 8 Tiers 2 & 1 · Tap to inspect or flag cautions'
                                      : '${effectiveRelHits.length} relative caution(s) flagged for individualized review',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: effectiveRelHits.isEmpty
                                        ? palette.mutedText
                                        : palette.caution,
                                    fontWeight: effectiveRelHits.isEmpty
                                        ? FontWeight.w400
                                        : FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            _expandRelativeAndBenefitDrawer
                                ? Icons.expand_less
                                : Icons.expand_more,
                            color: palette.mutedText,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_expandRelativeAndBenefitDrawer) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Tier 2 — Relative Contraindications (18 · Individualized Risk-Benefit)',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.caution,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap any item to flag for bedside discussion (does NOT short-circuit IVT).',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.mutedText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final item in kIvtRelativeContraindications) ...[
                      _Table8ContraTile(
                        item: item,
                        isSelected: effectiveRelHits.contains(item.id),
                        onTap: () => _toggleRelativeContraindication(item.id),
                      ),
                      const SizedBox(height: 6),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      'Tier 1 — Benefits Generally > Risks of Bleeding (9 · Reference)',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.accent,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final item in kIvtBenefitGreaterThanRisk) ...[
                      _Table8ContraTile(
                        item: item,
                        isSelected: false,
                        onTap: null,
                      ),
                      const SizedBox(height: 6),
                    ],
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // 3. IVT VERDICT BANNER (BATHE is exclusively in the NIHSS tab & mirrored in the top status strip)
        Container(
          key: _ivtSectionKey,
          child: _VerdictBannerCard(
            key: ValueKey('${pkg.id}_ivt_verdict'),
            title: isPeds
                ? 'PEDIATRIC IV THROMBOLYSIS (ALTEPLASE ONLY)'
                : 'IV THROMBOLYSIS (TENECTEPLASE / ALTEPLASE)',
            headline: eval.ivtHeadline,
            detail: eval.ivtDetail,
            evidence: eval.ivtEvidence,
            metadata: eval.metadata,
            accentColor: _ivtColor(eval.ivtStatus, palette),
            surfaceColor: _ivtSurface(eval.ivtStatus, palette),
            icon: _ivtIcon(eval.ivtStatus),
            flaggedRelativeItems: eval.relativeCautionTitles,
          ),
        ),

        const SizedBox(height: 12),

        // 4. Conditional Extended / Wake-Up Advanced Selection Imaging Card
        // Hidden completely when LKW window is < 4.5 h; shown automatically otherwise.
        if (showAdvancedImagingCard) ...[
          Card(
            key: const Key('advanced_imaging_card'),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Advanced Selection Imaging (Table 3 · CTP / Rapid MRI)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Wake-up ≤4.5h recognition: MRI DWI <1/3 MCA + no FLAIR (COR 2a). 4.5–9h non-EVT: perfusion ratio >1.2, mismatch >10 mL, core <70 mL (COR 2a). 4.5–24h LVO no EVT: ratio >1.8, mismatch >15 mL, core <70 mL (COR 2b).',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.mutedText,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final opt in AdvancedImagingResult.values)
                        ChoiceChip(
                          label: Text(opt.label),
                          selected: ds.advancedImaging == opt,
                          onSelected: (_) =>
                              _updateDecision(ds.copyWith(advancedImaging: opt)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // 5. SMART PROGRESSIVE DISCLOSURE EVT SECTION (Short-circuit scroll target)
        Container(
          key: _evtSectionKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (eval.evtStatus != EvtDecisionStatus.hemorrhageStop) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPeds
                              ? 'Pediatric Endovascular Thrombectomy (EVT · Sec 4.7.5)'
                              : 'Endovascular Thrombectomy (EVT · Figure 3)',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _BilateralCtaVesselSelector(
                          selectedSide: _ctaSelectedSide,
                          onSelectSide: (s) =>
                              setState(() => _ctaSelectedSide = s),
                          ctaOcclusions: ds.ctaOcclusions,
                          vesselOcclusion: ds.vesselOcclusion,
                          m2Dominance: ds.m2Dominance,
                          onToggleVessel: _toggleCtaOcclusion,
                          onSelectNoOcclusion: _setCtaNoOcclusion,
                          onSelectPending: _setCtaPending,
                          onSetM2Dominant: (dominant) {
                            final derived = CtaVesselCatalog.primaryVesselType(
                              ds.ctaOcclusions,
                              m2IsDominant: dominant,
                              fallback: ds.vesselOcclusion,
                            );
                            _updateDecision(
                              ds.copyWith(
                                m2IsDominant: dominant,
                                vesselOcclusion: derived,
                              ),
                            );
                          },
                        ),

                        // Progressive Disclosure 1: Pre-Stroke mRS (Adult target vessels)
                        if (!isPeds && hasAnyEvtTarget) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Pre-Stroke Functional Baseline (mRS)',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.mutedText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final mrs in PreStrokeMrsBand.values)
                                ChoiceChip(
                                  label: Text(mrs.label),
                                  selected: ds.preStrokeMrs == mrs,
                                  onSelected: (_) => _updateDecision(
                                    ds.copyWith(preStrokeMrs: mrs),
                                  ),
                                ),
                            ],
                          ),
                        ],

                        // Progressive Disclosure 2: Anterior ASPECTS Band (synced with NCCT ASPECTS Gate)
                        if (!isPeds &&
                            (hasAnteriorLvoSelected ||
                                hasDominantM2Selected)) ...[
                          const SizedBox(height: 12),
                          Text(
                            ds.hasAspectsLoss
                                ? 'Baseline NCCT ASPECTS Band (Synced: ${formatAspectsReadout(side: ds.aspectsSide, score: ds.aspectsScore, regions: ds.aspectsRegions)})'
                                : 'Baseline NCCT / MRI ASPECTS Band',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.mutedText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final asp in AspectsBand.values)
                                ChoiceChip(
                                  label: Text(asp.label),
                                  selected: effectiveAspects == asp,
                                  onSelected: (_) {
                                    final mappedScore = switch (asp) {
                                      AspectsBand.veryLarge0To2 => 2,
                                      AspectsBand.largeCore3To5 => 4,
                                      AspectsBand.high6To10 => 10,
                                      AspectsBand.unknown => 10,
                                    };
                                    _updateDecision(
                                      ds.copyWith(
                                        aspectsBand: asp,
                                        hasAspectsLoss:
                                            asp == AspectsBand.largeCore3To5 ||
                                                asp ==
                                                    AspectsBand.veryLarge0To2,
                                        aspectsScore: mappedScore,
                                        aspectsRegions: const {},
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ],

                        // Progressive Disclosure 3: Large-Core Recs 4.7.2.3 & 4.7.2.4 Gate
                        if (showLargeCoreGate) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: palette.cautionSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: palette.caution,
                                width: palette.borderWidth,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mandatory Large-Core Check (Recs 4.7.2.3–4): Age < 80 AND No Significant Mass Effect?',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: palette.caution,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    ChoiceChip(
                                      label: const Text(
                                        'Yes — Age <80 & No Mass Effect',
                                      ),
                                      selected:
                                          ds.largeCoreEligibleProfile == true,
                                      selectedColor: palette.clearSurface,
                                      onSelected: (_) => _updateDecision(
                                        ds.copyWith(
                                          largeCoreEligibleProfile: true,
                                        ),
                                      ),
                                    ),
                                    ChoiceChip(
                                      label: const Text(
                                        'No — Age ≥80 or Mass Effect',
                                      ),
                                      selected:
                                          ds.largeCoreEligibleProfile == false,
                                      selectedColor: palette.criticalSurface,
                                      onSelected: (_) => _updateDecision(
                                        ds.copyWith(
                                          largeCoreEligibleProfile: false,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],

                        // Progressive Disclosure 4: Basilar PC-ASPECTS >= 6 Gate
                        if (!isPeds && hasBasilarSelected) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: palette.accentSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: palette.accent,
                                width: palette.borderWidth,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'PC-ASPECTS (10-pt Scale · Figure 2)',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: palette.accent,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Start at 10; deduct Pons (−2), Midbrain (−2), Thalami (−1 ea), Occipital lobes (−1 ea), Cerebellar hemispheres (−1 ea).',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: palette.mutedText,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    ChoiceChip(
                                      label: const Text(
                                        'PC-ASPECTS ≥ 6 (Mild Injury)',
                                      ),
                                      selected: ds.pcAspectsGe6 == true,
                                      selectedColor: palette.clearSurface,
                                      onSelected: (_) => _updateDecision(
                                        ds.copyWith(pcAspectsGe6: true),
                                      ),
                                    ),
                                    ChoiceChip(
                                      label: const Text(
                                        'PC-ASPECTS < 6 (Extensive)',
                                      ),
                                      selected: ds.pcAspectsGe6 == false,
                                      selectedColor: palette.criticalSurface,
                                      onSelected: (_) => _updateDecision(
                                        ds.copyWith(pcAspectsGe6: false),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],

                        // Progressive Disclosure 5: EVT Availability Toggle (TRACE-III 4.5-24h IVT)
                        if (showEvtAvailabilityToggle) ...[
                          const SizedBox(height: 10),
                          SwitchListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Timely EVT Available',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              ds.evtAvailable
                                  ? 'Turn OFF if EVT is unavailable or delayed to evaluate TRACE-III 4.5–24h IVT (COR 2b B-R).'
                                  : 'EVT marked unavailable/delayed — TRACE-III 4.5–24h perfusion IVT pathway activated above.',
                            ),
                            value: ds.evtAvailable,
                            onChanged: (v) =>
                                _updateDecision(ds.copyWith(evtAvailable: v)),
                          ),
                        ],

                        // Progressive Disclosure 6: Pediatric Salvageable Tissue Gate
                        if (showPediatricSalvageableGate) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: palette.pediatricSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: palette.pediatric,
                                width: palette.borderWidth,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Potentially Salvageable Brain Tissue? (Sec 4.7.5.2–3)',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: palette.pediatric,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    ChoiceChip(
                                      label: const Text('Yes — Salvageable'),
                                      selected:
                                          ds.pediatricSalvageableTissue == true,
                                      selectedColor: palette.clearSurface,
                                      onSelected: (_) => _updateDecision(
                                        ds.copyWith(
                                          pediatricSalvageableTissue: true,
                                        ),
                                      ),
                                    ),
                                    ChoiceChip(
                                      label: const Text('No — Completed Infarct'),
                                      selected:
                                          ds.pediatricSalvageableTissue == false,
                                      selectedColor: palette.criticalSurface,
                                      onSelected: (_) => _updateDecision(
                                        ds.copyWith(
                                          pediatricSalvageableTissue: false,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              _VerdictBannerCard(
                key: ValueKey('${pkg.id}_evt_verdict'),
                title: isPeds
                    ? 'PEDIATRIC THROMBECTOMY (EVT)'
                    : 'ENDOVASCULAR THROMBECTOMY (EVT)',
                headline: eval.evtHeadline,
                detail: eval.evtDetail,
                evidence: eval.evtEvidence,
                metadata: eval.metadata,
                accentColor: _evtColor(eval.evtStatus, palette),
                surfaceColor: _evtSurface(eval.evtStatus, palette),
                icon: _evtIcon(eval.evtStatus),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 6. Recommended Imaging Steps
        if (eval.imagingActions.isNotEmpty) ...[
          Text(
            isHemorrhageStop && isPeds
                ? 'Pediatric Vascular & Neuroimaging Workup'
                : 'Imaging Pathway Recommendations',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          for (final act in eval.imagingActions) ...[
            _ActionCardWidget(action: act),
            const SizedBox(height: 8),
          ],
        ],

        // 8. Immediate Next Clinical Steps (incl. exact Sec 4.3 BP Targets / 2022 ICH Bundle / Pediatric ICH)
        if (eval.nextSteps.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            isHemorrhageStop
                ? (isPeds
                    ? 'Pediatric Hemorrhagic Stroke Stabilization & Vascular Workup'
                    : '2022 AHA/ASA Acute ICH Stabilization Bundle')
                : 'Immediate Next Steps & BP Targets',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          for (final act in eval.nextSteps) ...[
            _ActionCardWidget(action: act),
            const SizedBox(height: 8),
          ],
        ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Color _ivtColor(IvtDecisionStatus status, ClinicalPalette p) =>
      switch (status) {
        IvtDecisionStatus.hemorrhageStop => p.critical,
        IvtDecisionStatus.contraindicatedShortCircuit => p.critical,
        IvtDecisionStatus.eligibleAcuteWindow => p.clear,
        IvtDecisionStatus.eligibleExtendedOrWakeUp => p.clear,
        IvtDecisionStatus.needsAdvancedImaging => p.caution,
        IvtDecisionStatus.pediatricSpecialistReview => p.pediatric,
        IvtDecisionStatus.minorNonDisablingNoIvt => p.accent,
        _ => p.caution,
      };

  Color _ivtSurface(IvtDecisionStatus status, ClinicalPalette p) =>
      switch (status) {
        IvtDecisionStatus.hemorrhageStop => p.criticalSurface,
        IvtDecisionStatus.contraindicatedShortCircuit => p.criticalSurface,
        IvtDecisionStatus.eligibleAcuteWindow => p.clearSurface,
        IvtDecisionStatus.eligibleExtendedOrWakeUp => p.clearSurface,
        IvtDecisionStatus.needsAdvancedImaging => p.cautionSurface,
        IvtDecisionStatus.pediatricSpecialistReview => p.pediatricSurface,
        IvtDecisionStatus.minorNonDisablingNoIvt => p.accentSurface,
        _ => p.cautionSurface,
      };

  IconData _ivtIcon(IvtDecisionStatus status) => switch (status) {
        IvtDecisionStatus.hemorrhageStop => Icons.dangerous_outlined,
        IvtDecisionStatus.contraindicatedShortCircuit => Icons.block,
        IvtDecisionStatus.eligibleAcuteWindow => Icons.check_circle_outline,
        IvtDecisionStatus.eligibleExtendedOrWakeUp =>
          Icons.check_circle_outline,
        IvtDecisionStatus.pediatricSpecialistReview => Icons.child_care,
        IvtDecisionStatus.minorNonDisablingNoIvt => Icons.medication_outlined,
        _ => Icons.pending_actions,
      };

  Color _evtColor(EvtDecisionStatus status, ClinicalPalette p) =>
      switch (status) {
        EvtDecisionStatus.candidateEarlyWindow ||
        EvtDecisionStatus.candidateExtendedWindow ||
        EvtDecisionStatus.candidateLargeCore ||
        EvtDecisionStatus.candidateBasilarPosterior ||
        EvtDecisionStatus.candidateDominantM2 =>
          p.clear,
        EvtDecisionStatus.pediatricEvtConsult => p.pediatric,
        EvtDecisionStatus.hemorrhageStop ||
        EvtDecisionStatus.notRecommendedNoBenefit =>
          p.critical,
        EvtDecisionStatus.pendingSelectionCriteria ||
        EvtDecisionStatus.insufficientDataIdd =>
          p.caution,
        _ => p.accent,
      };

  Color _evtSurface(EvtDecisionStatus status, ClinicalPalette p) =>
      switch (status) {
        EvtDecisionStatus.candidateEarlyWindow ||
        EvtDecisionStatus.candidateExtendedWindow ||
        EvtDecisionStatus.candidateLargeCore ||
        EvtDecisionStatus.candidateBasilarPosterior ||
        EvtDecisionStatus.candidateDominantM2 =>
          p.clearSurface,
        EvtDecisionStatus.pediatricEvtConsult => p.pediatricSurface,
        EvtDecisionStatus.hemorrhageStop ||
        EvtDecisionStatus.notRecommendedNoBenefit =>
          p.criticalSurface,
        EvtDecisionStatus.pendingSelectionCriteria ||
        EvtDecisionStatus.insufficientDataIdd =>
          p.cautionSurface,
        _ => p.accentSurface,
      };

  IconData _evtIcon(EvtDecisionStatus status) => switch (status) {
        EvtDecisionStatus.hemorrhageStop => Icons.dangerous_outlined,
        EvtDecisionStatus.notRecommendedNoBenefit => Icons.do_not_disturb_alt,
        EvtDecisionStatus.insufficientDataIdd => Icons.help_outline,
        EvtDecisionStatus.pendingSelectionCriteria => Icons.rule_outlined,
        EvtDecisionStatus.pediatricEvtConsult => Icons.child_care,
        _ => Icons.hub_outlined,
      };
}

class _Table8ContraTile extends StatelessWidget {
  const _Table8ContraTile({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final ContraindicationItem item;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);

    final tierColor = switch (item.tier) {
      ContraindicationTier.tier3Absolute => palette.critical,
      ContraindicationTier.tier2Relative => palette.caution,
      ContraindicationTier.tier1BenefitOverRisk => palette.accent,
    };
    final tierSurface = switch (item.tier) {
      ContraindicationTier.tier3Absolute => palette.criticalSurface,
      ContraindicationTier.tier2Relative => palette.cautionSurface,
      ContraindicationTier.tier1BenefitOverRisk => palette.accentSurface,
    };

    final iconData = switch (item.tier) {
      ContraindicationTier.tier3Absolute =>
        isSelected ? Icons.cancel : Icons.radio_button_unchecked,
      ContraindicationTier.tier2Relative =>
        isSelected ? Icons.warning_amber_rounded : Icons.check_box_outline_blank,
      ContraindicationTier.tier1BenefitOverRisk => Icons.info_outline,
    };

    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isSelected ? tierSurface : palette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isSelected
              ? tierColor
              : (palette.isHighContrast ? palette.strongBorder : palette.border),
          width: isSelected ? 1.8 : palette.borderWidth,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              iconData,
              color: isSelected ||
                      item.tier == ContraindicationTier.tier1BenefitOverRisk
                  ? tierColor
                  : palette.mutedText,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.shortTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: isSelected ? tierColor : palette.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.mutedText,
                    height: 1.3,
                  ),
                ),
                if (item.fdaLabelNote != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: palette.cautionSurface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: palette.caution,
                        width: palette.borderWidth,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.label_important_outline,
                          size: 14,
                          color: palette.caution,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            item.fdaLabelNote!,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: palette.caution,
                              height: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: content,
    );
  }
}

class _VerdictBannerCard extends StatefulWidget {
  const _VerdictBannerCard({
    super.key,
    required this.title,
    required this.headline,
    required this.detail,
    required this.evidence,
    required this.metadata,
    required this.accentColor,
    required this.surfaceColor,
    required this.icon,
    this.flaggedRelativeItems = const [],
  });

  final String title;
  final String headline;
  final String detail;
  final EvidenceTag evidence;
  final GuidelineMetadata metadata;
  final Color accentColor;
  final Color surfaceColor;
  final IconData icon;
  final List<String> flaggedRelativeItems;

  @override
  State<_VerdictBannerCard> createState() => _VerdictBannerCardState();
}

class _VerdictBannerCardState extends State<_VerdictBannerCard> {
  bool _basisExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);

    return Card(
      color: widget.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: widget.accentColor,
          width: palette.isHighContrast ? 2.0 : 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.icon, color: widget.accentColor, size: 20),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        widget.title,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: widget.accentColor,
                        ),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: widget.accentColor,
                          width: palette.borderWidth,
                        ),
                      ),
                      child: Text(
                        widget.evidence.compactLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: widget.accentColor,
                        ),
                      ),
                    ),
                    if (widget.evidence.fdaLabelNote != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: palette.cautionSurface,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: palette.caution,
                            width: palette.borderWidth,
                          ),
                        ),
                        child: Text(
                          'FDA Note',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: palette.caution,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              widget.headline,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: palette.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.detail,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.35,
                color: palette.onSurface,
              ),
            ),
            if (widget.flaggedRelativeItems.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: palette.cautionSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: palette.caution,
                    width: palette.borderWidth,
                  ),
                ),
                child: Text(
                  'Flagged Relative Cautions (Individualize): ${widget.flaggedRelativeItems.join(" · ")}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: palette.caution,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            // 1-Tap Expandable Guideline Basis Drawer Trigger
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _basisExpanded = !_basisExpanded),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: palette.surface.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: palette.isHighContrast
                        ? palette.strongBorder
                        : palette.border,
                    width: palette.borderWidth,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.menu_book_outlined,
                      size: 16,
                      color: widget.accentColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _basisExpanded
                            ? 'Hide Guideline Basis'
                            : 'Guideline Basis · ${widget.evidence.section}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                    Icon(
                      _basisExpanded ? Icons.expand_less : Icons.expand_more,
                      size: 18,
                      color: palette.mutedText,
                    ),
                  ],
                ),
              ),
            ),
            if (_basisExpanded) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: palette.border,
                    width: palette.borderWidth,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BasisLine(
                      label: 'Section',
                      value: widget.evidence.section,
                    ),
                    _BasisLine(
                      label: 'Strength',
                      value: widget.evidence.compactLabel,
                    ),
                    if (widget.evidence.trials.isNotEmpty)
                      _BasisLine(
                        label: 'Key Trials',
                        value: widget.evidence.trials,
                      ),
                    if (widget.evidence.rationaleSummary != null)
                      _BasisLine(
                        label: 'Rationale',
                        value: widget.evidence.rationaleSummary!,
                      ),
                    _BasisLine(
                      label: 'Source',
                      value: widget.metadata.citation,
                    ),
                    if (widget.evidence.fdaLabelNote != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: palette.cautionSurface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: palette.caution,
                            width: palette.borderWidth,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.label_important_outline,
                              size: 16,
                              color: palette.caution,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                widget.evidence.fdaLabelNote!,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: palette.caution,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BasisLine extends StatelessWidget {
  const _BasisLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: palette.mutedText,
              ),
            ),
            TextSpan(
              text: value,
              style: TextStyle(
                fontSize: 12,
                color: palette.onSurface,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCardWidget extends StatelessWidget {
  const _ActionCardWidget({required this.action});

  final ClinicalActionCard action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);

    final color = switch (action.urgency) {
      ActionUrgency.critical => palette.critical,
      ActionUrgency.caution => palette.caution,
      ActionUrgency.recommended => palette.accent,
      ActionUrgency.info => palette.mutedText,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          action.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: palette.onSurface,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: color,
                              width: palette.borderWidth,
                            ),
                          ),
                          child: Text(
                            action.evidence.compactLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      action.detail,
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.35,
                        color: palette.onSurface,
                      ),
                    ),
                    if (action.evidence.section.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${action.evidence.section}${action.evidence.trials.isNotEmpty ? " · ${action.evidence.trials}" : ""}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                    ],
                    if (action.evidence.fdaLabelNote != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: palette.cautionSurface,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: palette.caution,
                            width: palette.borderWidth,
                          ),
                        ),
                        child: Text(
                          action.evidence.fdaLabelNote!,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: palette.caution,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerdictQuickChip extends StatelessWidget {
  const _VerdictQuickChip({
    super.key,
    required this.prefix,
    required this.statusText,
    required this.icon,
    required this.color,
    required this.surface,
    required this.onTap,
  });

  final String prefix;
  final String statusText;
  final IconData icon;
  final Color color;
  final Color surface;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return Semantics(
      button: true,
      label: '$prefix status: $statusText. Tap to jump to $prefix verdict.',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: palette.isHighContrast
                  ? color
                  : color.withValues(alpha: 0.65),
              width: palette.isHighContrast ? 1.8 : 1.2,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '$prefix: $statusText',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_downward_rounded,
                size: 14,
                color: color.withValues(alpha: 0.85),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PediatricIchTransitionCard extends StatelessWidget {
  const _PediatricIchTransitionCard();

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    return Card(
      key: const Key('pediatric_ich_transition_card'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: palette.critical,
          width: palette.isHighContrast ? 2.2 : 1.8,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.emergency_rounded, size: 20, color: palette.critical),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'PEDIATRIC HEMORRHAGIC STROKE TRANSITION',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                      color: palette.critical,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.criticalSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: palette.critical,
                  width: palette.borderWidth,
                ),
              ),
              child: Text(
                'Adult 2022 AHA/ASA ICH SBP targets (130 to <140 mm Hg) do NOT apply to children. '
                'Activate STAT Pediatric Neurosurgery & PICU, manage BP using age-appropriate pediatric percentiles, '
                'obtain emergent vascular imaging (MRA/CTA/DSA for AVM, cavernoma, aneurysm, CVST), and reverse coagulopathy/factor deficiencies.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.onSurface,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SyncedStatusPill extends StatelessWidget {
  const _SyncedStatusPill({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
    required this.surfaceColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;
  final Color surfaceColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final pill = Container(
      constraints: const BoxConstraints(minHeight: 34),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: palette.isHighContrast
              ? accentColor
              : accentColor.withValues(alpha: 0.55),
          width: palette.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: accentColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: palette.mutedText,
                    ),
                  ),
                  TextSpan(
                    text: value,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 2),
            Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: accentColor,
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return pill;
    return Semantics(
      button: true,
      label: '$label: $value',
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: pill,
      ),
    );
  }
}

class _BinaryCtBleedGate extends StatelessWidget {
  const _BinaryCtBleedGate({
    required this.value,
    required this.onChanged,
  });

  /// `null` = unselected initially; `false` = No ICH; `true` = ICH PRESENT.
  final bool? value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final borderColor = switch (value) {
      true => palette.critical,
      false => palette.clear,
      null => palette.isHighContrast ? palette.strongBorder : palette.border,
    };

    return Container(
      key: const Key('ct_bleed_toggle'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: switch (value) {
          true => palette.criticalSurface.withValues(alpha: 0.45),
          false => palette.clearSurface.withValues(alpha: 0.45),
          null => palette.surface,
        },
        borderRadius: BorderRadius.circular(10),
        border: value != null || palette.isHighContrast
            ? Border.all(
                color: borderColor,
                width: value != null ? 1.6 : palette.borderWidth,
              )
            : null,
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                value == true
                    ? Icons.emergency_outlined
                    : (value == false
                        ? Icons.check_circle_outline
                        : Icons.medical_information_outlined),
                size: 16,
                color: value == true
                    ? palette.critical
                    : (value == false ? palette.clear : palette.mutedText),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Intracranial Bleed on CT?',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: palette.onSurface,
                  ),
                ),
              ),
            ],
          ),
          Container(
            decoration: BoxDecoration(
              color: palette.cardSurface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: palette.isHighContrast
                    ? palette.strongBorder
                    : palette.border,
                width: palette.borderWidth,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: IntrinsicHeight(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CtBleedSegment(
                    key: const Key('ct_bleed_no'),
                    label: 'No',
                    selected: value == false,
                    activeColor: palette.clear,
                    activeSurface: palette.clearSurface,
                    onTap: () => onChanged(false),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: palette.isHighContrast
                        ? palette.strongBorder
                        : palette.border,
                  ),
                  _CtBleedSegment(
                    key: const Key('ct_bleed_yes'),
                    label: 'YES',
                    selected: value == true,
                    activeColor: palette.critical,
                    activeSurface: palette.criticalSurface,
                    onTap: () => onChanged(true),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CtBleedSegment extends StatelessWidget {
  const _CtBleedSegment({
    super.key,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.activeSurface,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final Color activeSurface;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 56, minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          alignment: Alignment.center,
          color: selected ? activeSurface : Colors.transparent,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: selected ? activeColor : palette.mutedText,
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickExclusionChip extends StatelessWidget {
  const _QuickExclusionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.icon,
    required this.accentColor,
    required this.surfaceColor,
    required this.emphasizeUnselected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final IconData icon;
  final Color accentColor;
  final Color surfaceColor;
  final bool emphasizeUnselected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final bgColor = selected
        ? surfaceColor
        : (emphasizeUnselected
            ? surfaceColor.withValues(
                alpha: palette.isHighContrast ? 0.5 : 0.35,
              )
            : palette.surface);
    final borderColor = selected || emphasizeUnselected
        ? accentColor
        : (palette.isHighContrast
            ? accentColor
            : accentColor.withValues(alpha: 0.55));

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: borderColor,
              width: selected ? 2.0 : palette.borderWidth,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: accentColor),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        emphasizeUnselected || selected ? FontWeight.w800 : FontWeight.w700,
                    color: selected ? accentColor : palette.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// NCCT ASPECTS Loss binary toggle + Left/Right hemisphere toggle + 0–10
/// numeric stepper + collapsible Interactive 10-Region ASPECTS Map.
class _AspectsLossGateSection extends StatelessWidget {
  const _AspectsLossGateSection({
    required this.caseId,
    required this.decisionState,
    required this.onSetAspectsLoss,
    required this.onSetSide,
    required this.onSetScore,
    required this.onToggleRegion,
    required this.onResetRegions,
  });

  final String caseId;
  final CaseDecisionState decisionState;
  final ValueChanged<bool> onSetAspectsLoss;
  final ValueChanged<String> onSetSide;
  final ValueChanged<int> onSetScore;
  final ValueChanged<String> onToggleRegion;
  final VoidCallback onResetRegions;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    final hasLoss = decisionState.hasAspectsLoss;
    final score = decisionState.aspectsScore;
    final side = decisionState.aspectsSide;
    final regions = decisionState.aspectsRegions;

    final isExplicitNoLoss =
        !hasLoss && decisionState.aspectsBand == AspectsBand.high6To10;
    final scoreColor = score >= 6
        ? palette.clear
        : (score >= 3 ? palette.caution : palette.critical);
    final scoreSurface = score >= 6
        ? palette.clearSurface
        : (score >= 3 ? palette.cautionSurface : palette.criticalSurface);

    return Container(
      key: const Key('aspects_loss_toggle'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: hasLoss
            ? scoreSurface.withValues(alpha: 0.35)
            : (isExplicitNoLoss
                ? palette.clearSurface.withValues(alpha: 0.35)
                : palette.surface),
        borderRadius: BorderRadius.circular(10),
        border: hasLoss || isExplicitNoLoss || palette.isHighContrast
            ? Border.all(
                color: hasLoss
                    ? scoreColor
                    : (isExplicitNoLoss
                        ? palette.clear
                        : palette.strongBorder),
                width: hasLoss || isExplicitNoLoss ? 1.5 : palette.borderWidth,
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.grid_view_rounded,
                    size: 16,
                    color: hasLoss ? scoreColor : palette.mutedText,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'ASPECTS Loss on NCCT?',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              Container(
                decoration: BoxDecoration(
                  color: palette.cardSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: palette.isHighContrast
                        ? palette.strongBorder
                        : palette.border,
                    width: palette.borderWidth,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: IntrinsicHeight(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _CtBleedSegment(
                        key: const Key('aspects_loss_no'),
                        label: 'No (10)',
                        selected: isExplicitNoLoss,
                        activeColor: palette.clear,
                        activeSurface: palette.clearSurface,
                        onTap: () => onSetAspectsLoss(false),
                      ),
                      VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: palette.isHighContrast
                            ? palette.strongBorder
                            : palette.border,
                      ),
                      _CtBleedSegment(
                        key: const Key('aspects_loss_yes'),
                        label: 'Yes',
                        selected: hasLoss,
                        activeColor: palette.caution,
                        activeSurface: palette.cautionSurface,
                        onTap: () => onSetAspectsLoss(true),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (hasLoss) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Left / Right Hemisphere toggle
                Container(
                  decoration: BoxDecoration(
                    color: palette.cardSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: palette.isHighContrast
                          ? palette.strongBorder
                          : palette.border,
                      width: palette.borderWidth,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: IntrinsicHeight(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _CtBleedSegment(
                          key: const Key('aspects_side_left'),
                          label: 'Left',
                          selected: side != 'right',
                          activeColor: palette.accent,
                          activeSurface: palette.accentSurface,
                          onTap: () => onSetSide('left'),
                        ),
                        VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: palette.isHighContrast
                              ? palette.strongBorder
                              : palette.border,
                        ),
                        _CtBleedSegment(
                          key: const Key('aspects_side_right'),
                          label: 'Right',
                          selected: side == 'right',
                          activeColor: palette.accent,
                          activeSurface: palette.accentSurface,
                          onTap: () => onSetSide('right'),
                        ),
                      ],
                    ),
                  ),
                ),
                // Numeric 0-10 ASPECTS Stepper
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: palette.cardSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: scoreColor,
                      width: palette.borderWidth,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: const Key('aspects_score_decrement'),
                        tooltip: 'Decrease ASPECTS',
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.remove, size: 18),
                        onPressed:
                            score > 0 ? () => onSetScore(score - 1) : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          'ASPECTS $score',
                          key: const Key('aspects_score_value'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: scoreColor,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const Key('aspects_score_increment'),
                        tooltip: 'Increase ASPECTS',
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.add, size: 18),
                        onPressed:
                            score < 10 ? () => onSetScore(score + 1) : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${formatAspectsReadout(side: side, score: score, regions: regions)} · ${AspectsBand.fromScore(score).label}',
              key: const Key('aspects_summary_line'),
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: scoreColor,
              ),
            ),
            const SizedBox(height: 8),
            KeyedSubtree(
              key: ValueKey('aspects_map_wrap_$caseId'),
              child: Material(
                color: palette.cardSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: palette.isHighContrast
                      ? BorderSide(
                          color: palette.strongBorder,
                          width: palette.borderWidth,
                        )
                      : BorderSide.none,
                ),
                clipBehavior: Clip.antiAlias,
                child: Theme(
                  data: theme.copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    key: const Key('aspects_map_expansion_tile'),
                    initiallyExpanded: false,
                    tilePadding: const EdgeInsets.symmetric(horizontal: 10),
                    childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                    leading: Icon(
                      Icons.map_outlined,
                      size: 18,
                      color: palette.accent,
                    ),
                    title: Text(
                      'Interactive 10-Region ASPECTS Map',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.onSurface,
                      ),
                    ),
                    subtitle: Text(
                      regions.isEmpty
                          ? 'Tap regions (C, L, IC, I, M1–M6) to auto-score'
                          : '${regions.length} region(s) marked · Tap to adjust',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.mutedText,
                      ),
                    ),
                    children: [
                      AspectsMapWidget(
                        side: side,
                        selectedRegions: regions,
                        score: score,
                        onToggleRegion: onToggleRegion,
                        onClearAll: onResetRegions,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Anticoagulation Case Context Gate: reveals Agent, Last Dose, and strictly
/// numeric INR & aPTT (s) fields when `Yes`, auto-wiring INR > 1.7, aPTT > 40,
/// and DOAC < 48 h into the IVT contraindication engine & exclusion wall.
class _AnticoagulationGateSection extends StatelessWidget {
  const _AnticoagulationGateSection({
    required this.decisionState,
    required this.inrController,
    required this.apttController,
    required this.inrFocusNode,
    required this.apttFocusNode,
    required this.isEditingLabs,
    required this.onDoneEditingLabs,
    required this.onSetOnAnticoagulant,
    required this.onSelectAgent,
    required this.onSelectLastDose,
    required this.onInrChanged,
    required this.onApttChanged,
  });

  final CaseDecisionState decisionState;
  final TextEditingController inrController;
  final TextEditingController apttController;
  final FocusNode inrFocusNode;
  final FocusNode apttFocusNode;
  final bool isEditingLabs;
  final VoidCallback onDoneEditingLabs;
  final ValueChanged<bool> onSetOnAnticoagulant;
  final ValueChanged<String> onSelectAgent;
  final ValueChanged<String> onSelectLastDose;
  final ValueChanged<String> onInrChanged;
  final ValueChanged<String> onApttChanged;

  static const _agents = [
    (id: 'warfarin', label: 'Warfarin'),
    (id: 'doac', label: 'DOAC'),
    (id: 'heparin_lmwh', label: 'Heparin/LMWH'),
    (id: 'other', label: 'Other'),
  ];

  static const _doses = [
    (id: 'lt_48h', label: '< 48 h'),
    (id: 'gte_48h', label: '≥ 48 h'),
    (id: 'unknown', label: 'Unknown'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    final onAnticoag = decisionState.onAnticoagulant;
    final inrHigh =
        decisionState.labInr != null && decisionState.labInr! > 1.7;
    final apttHigh =
        decisionState.labAptt != null && decisionState.labAptt! > 40.0;
    final doacRecent = onAnticoag == true &&
        decisionState.anticoagAgent == 'doac' &&
        decisionState.anticoagLastDose == 'lt_48h';
    final hasStop = inrHigh || apttHigh;

    final borderColor = hasStop
        ? palette.critical
        : (onAnticoag == true
            ? palette.caution
            : (onAnticoag == false
                ? palette.clear
                : (palette.isHighContrast
                    ? palette.strongBorder
                    : palette.border)));

    return Container(
      key: const Key('anticoag_gate_toggle'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: hasStop
            ? palette.criticalSurface.withValues(alpha: 0.4)
            : (onAnticoag == true
                ? palette.cautionSurface.withValues(alpha: 0.35)
                : (onAnticoag == false
                    ? palette.clearSurface.withValues(alpha: 0.35)
                    : palette.surface)),
        borderRadius: BorderRadius.circular(10),
        border: onAnticoag != null || palette.isHighContrast
            ? Border.all(
                color: borderColor,
                width: onAnticoag != null ? 1.5 : palette.borderWidth,
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.medication_liquid_outlined,
                    size: 16,
                    color: hasStop
                        ? palette.critical
                        : (onAnticoag == true
                            ? palette.caution
                            : (onAnticoag == false
                                ? palette.clear
                                : palette.mutedText)),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'On Blood Thinner / Anticoagulant?',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              Container(
                decoration: BoxDecoration(
                  color: palette.cardSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: palette.isHighContrast
                        ? palette.strongBorder
                        : palette.border,
                    width: palette.borderWidth,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: IntrinsicHeight(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _CtBleedSegment(
                        key: const Key('anticoag_no'),
                        label: 'No',
                        selected: onAnticoag == false,
                        activeColor: palette.clear,
                        activeSurface: palette.clearSurface,
                        onTap: () => onSetOnAnticoagulant(false),
                      ),
                      VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: palette.isHighContrast
                            ? palette.strongBorder
                            : palette.border,
                      ),
                      _CtBleedSegment(
                        key: const Key('anticoag_yes'),
                        label: 'Yes',
                        selected: onAnticoag == true,
                        activeColor:
                            hasStop ? palette.critical : palette.caution,
                        activeSurface: hasStop
                            ? palette.criticalSurface
                            : palette.cautionSurface,
                        onTap: () => onSetOnAnticoagulant(true),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (onAnticoag == true) ...[
            const SizedBox(height: 10),
            Text(
              'Anticoagulant Agent',
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.mutedText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final a in _agents)
                  ChoiceChip(
                    key: Key('anticoag_agent_${a.id}'),
                    label: Text(a.label),
                    selected: decisionState.anticoagAgent == a.id,
                    selectedColor: palette.cautionSurface,
                    onSelected: (_) => onSelectAgent(a.id),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Last Dose Timing',
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.mutedText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final d in _doses)
                  ChoiceChip(
                    key: Key('anticoag_dose_${d.id}'),
                    label: Text(d.label),
                    selected: decisionState.anticoagLastDose == d.id,
                    selectedColor: palette.cautionSurface,
                    onSelected: (_) => onSelectLastDose(d.id),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final stackLabs =
                    constraints.maxWidth < 360 || textScale >= 1.15;
                final inrField = _NumericLabField(
                  fieldKey: const Key('anticoag_inr_input'),
                  controller: inrController,
                  focusNode: inrFocusNode,
                  textInputAction: TextInputAction.next,
                  label: 'INR (> 1.7)',
                  hint: 'e.g. 1.2',
                  isAlert: inrHigh,
                  alertLabel: 'INR > 1.7 · IVT Stop',
                  onChanged: onInrChanged,
                  onSubmitted: (_) => apttFocusNode.requestFocus(),
                );
                final apttField = _NumericLabField(
                  fieldKey: const Key('anticoag_aptt_input'),
                  controller: apttController,
                  focusNode: apttFocusNode,
                  textInputAction: TextInputAction.done,
                  label: 'aPTT s (> 40)',
                  hint: 'e.g. 32',
                  isAlert: apttHigh,
                  alertLabel: 'aPTT > 40 s · IVT Stop',
                  onChanged: onApttChanged,
                  onSubmitted: (_) => onDoneEditingLabs(),
                );
                final doneButton = isEditingLabs
                    ? FilledButton.tonalIcon(
                        key: const Key('anticoag_labs_done_button'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(64, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          backgroundColor: palette.accentSurface,
                          foregroundColor: palette.accent,
                        ),
                        onPressed: onDoneEditingLabs,
                        icon: const Icon(Icons.keyboard_hide_rounded, size: 18),
                        label: const Text(
                          'Done',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      )
                    : null;

                if (stackLabs) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      inrField,
                      const SizedBox(height: 8),
                      apttField,
                      if (doneButton != null) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: doneButton,
                        ),
                      ],
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: inrField),
                    const SizedBox(width: 8),
                    Expanded(child: apttField),
                    if (doneButton != null) ...[
                      const SizedBox(width: 8),
                      doneButton,
                    ],
                  ],
                );
              },
            ),
            if (doacRecent) ...[
              const SizedBox(height: 8),
              Container(
                key: const Key('anticoag_doac_lt48h_banner'),
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: palette.cautionSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: palette.caution,
                    width: palette.borderWidth,
                  ),
                ),
                child: Text(
                  'Auto-flagged in Table 8 Relative Cautions: DOAC < 48 h (individualize risk-benefit; check anti-Xa / thrombin time / reversal).',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: palette.caution,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _NumericLabField extends StatelessWidget {
  const _NumericLabField({
    required this.fieldKey,
    required this.controller,
    required this.focusNode,
    required this.textInputAction,
    required this.label,
    required this.hint,
    required this.isAlert,
    required this.alertLabel,
    required this.onChanged,
    this.onSubmitted,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final FocusNode focusNode;
  final TextInputAction textInputAction;
  final String label;
  final String hint;
  final bool isAlert;
  final String alertLabel;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return TextField(
      key: fieldKey,
      controller: controller,
      focusNode: focusNode,
      textInputAction: textInputAction,
      scrollPadding: const EdgeInsets.only(bottom: 160),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*$')),
      ],
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      style: TextStyle(
        fontWeight: FontWeight.w700,
        color: isAlert ? palette.critical : palette.onSurface,
      ),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: isAlert ? palette.criticalSurface : palette.cardSurface,
        labelText: label,
        hintText: hint,
        helperText: isAlert ? alertLabel : null,
        helperStyle: TextStyle(
          color: palette.critical,
          fontWeight: FontWeight.w800,
          fontSize: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: isAlert ? palette.critical : palette.border,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: isAlert ? palette.critical : palette.border,
            width: isAlert ? 1.8 : palette.borderWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: isAlert ? palette.critical : palette.accent,
            width: 1.8,
          ),
        ),
      ),
    );
  }
}

/// Bilateral Multi-Vessel CTA / MRA Occlusion Selector supporting simultaneous
/// bilateral and multi-territory clots (e.g., R ICA + L P1, R M1 + Basilar).
class _BilateralCtaVesselSelector extends StatelessWidget {
  const _BilateralCtaVesselSelector({
    required this.selectedSide,
    required this.onSelectSide,
    required this.ctaOcclusions,
    required this.vesselOcclusion,
    required this.m2Dominance,
    required this.onToggleVessel,
    required this.onSelectNoOcclusion,
    required this.onSelectPending,
    required this.onSetM2Dominant,
  });

  final String selectedSide; // 'right' | 'left'
  final ValueChanged<String> onSelectSide;
  final Set<String> ctaOcclusions;
  final VesselOcclusionType vesselOcclusion;
  final bool? m2Dominance;
  final ValueChanged<String> onToggleVessel;
  final VoidCallback onSelectNoOcclusion;
  final VoidCallback onSelectPending;
  final ValueChanged<bool> onSetM2Dominant;

  static const _anteriorVessels = [
    (suffix: 'ICA', label: 'ICA'),
    (suffix: 'M1', label: 'M1'),
    (suffix: 'M2', label: 'M2'),
    (suffix: 'M3', label: 'M3'),
    (suffix: 'ACA', label: 'ACA'),
  ];

  static const _posteriorVessels = [
    (suffix: 'VERT', label: 'Vertebral'),
    (suffix: 'P1', label: 'P1'),
    (suffix: 'P2', label: 'P2'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    final sidePrefix = selectedSide == 'left' ? 'L' : 'R';
    final orderedActive = CtaVesselCatalog.orderedKeys(ctaOcclusions);
    final isPending =
        ctaOcclusions.isEmpty && vesselOcclusion == VesselOcclusionType.pending;
    final isNone =
        ctaOcclusions.isEmpty && vesselOcclusion == VesselOcclusionType.none;
    final hasM2 = ctaOcclusions.any(CtaVesselCatalog.m2Keys.contains);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CTA / MRA Vessel Occlusion (Multi-Vessel Bilateral Selector)',
          style: theme.textTheme.labelSmall?.copyWith(
            color: palette.mutedText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),

        // Quick Pending / No Occlusion pills + Right / Left Hemisphere toggle
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChoiceChip(
              key: const Key('cta_occlusion_pending'),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              label: const Text('CTA Pending'),
              selected: isPending,
              onSelected: (_) => onSelectPending(),
            ),
            ChoiceChip(
              key: const Key('cta_occlusion_none'),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              label: const Text('No Occlusion'),
              selected: isNone,
              selectedColor: palette.clearSurface,
              onSelected: (_) => onSelectNoOcclusion(),
            ),
            Container(
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: palette.isHighContrast
                      ? palette.strongBorder
                      : palette.border,
                  width: palette.borderWidth,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: IntrinsicHeight(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CtBleedSegment(
                      key: const Key('cta_side_right'),
                      label: 'Right',
                      selected: selectedSide != 'left',
                      activeColor: palette.accent,
                      activeSurface: palette.accentSurface,
                      onTap: () => onSelectSide('right'),
                    ),
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: palette.isHighContrast
                          ? palette.strongBorder
                          : palette.border,
                    ),
                    _CtBleedSegment(
                      key: const Key('cta_side_left'),
                      label: 'Left',
                      selected: selectedSide == 'left',
                      activeColor: palette.accent,
                      activeSurface: palette.accentSurface,
                      onTap: () => onSelectSide('left'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Anterior multi-select (for active Right/Left hemisphere)
        Text(
          '${selectedSide == "left" ? "Left" : "Right"} Anterior Circulation',
          style: theme.textTheme.labelSmall?.copyWith(
            color: palette.mutedText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final v in _anteriorVessels) ...[
              Builder(
                builder: (_) {
                  final vesselKey = '${sidePrefix}_${v.suffix}';
                  final selected = ctaOcclusions.contains(vesselKey);
                  return FilterChip(
                    key: Key('cta_vessel_$vesselKey'),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    label: Text('$sidePrefix ${v.label}'),
                    selected: selected,
                    selectedColor: palette.accentSurface,
                    onSelected: (_) => onToggleVessel(vesselKey),
                  );
                },
              ),
            ],
          ],
        ),

        const SizedBox(height: 8),

        // Posterior multi-select (active Right/Left hemisphere) + Midline Basilar
        Text(
          '${selectedSide == "left" ? "Left" : "Right"} Posterior & Midline',
          style: theme.textTheme.labelSmall?.copyWith(
            color: palette.mutedText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            FilterChip(
              key: const Key('cta_vessel_BASILAR'),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              label: const Text('Basilar'),
              selected: ctaOcclusions.contains(CtaVesselCatalog.basilarKey),
              selectedColor: palette.cautionSurface,
              onSelected: (_) => onToggleVessel(CtaVesselCatalog.basilarKey),
            ),
            for (final v in _posteriorVessels) ...[
              Builder(
                builder: (_) {
                  final vesselKey = '${sidePrefix}_${v.suffix}';
                  final selected = ctaOcclusions.contains(vesselKey);
                  return FilterChip(
                    key: Key('cta_vessel_$vesselKey'),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    label: Text('$sidePrefix ${v.label}'),
                    selected: selected,
                    selectedColor: palette.accentSurface,
                    onSelected: (_) => onToggleVessel(vesselKey),
                  );
                },
              ),
            ],
          ],
        ),

        // Active Occlusion Chips Strip (e.g. R ICA, L P1, Basilar)
        if (orderedActive.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            key: const Key('cta_active_occlusions_strip'),
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: palette.accentSurface.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: palette.accent,
                width: palette.borderWidth,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Active Occlusions (${orderedActive.length})',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final key in orderedActive)
                      InputChip(
                        key: Key('cta_active_chip_$key'),
                        label: Text(
                          CtaVesselCatalog.displayLabel(key),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: palette.accent,
                          ),
                        ),
                        backgroundColor: palette.cardSurface,
                        side: BorderSide(
                          color: palette.accent,
                          width: palette.borderWidth,
                        ),
                        onDeleted: () => onToggleVessel(key),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],

        // M2 dominance selector when R_M2 or L_M2 is active (explicit tri-state confirmation)
        if (hasM2) ...[
          const SizedBox(height: 8),
          if (m2Dominance == null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                'Confirm M2 dominance to classify EVT (COR 2a vs COR 3: No Benefit):',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.caution,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ChoiceChip(
                key: const Key('cta_m2_dominant_yes'),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                label: const Text('Dominant Prox M2 (≥50% MCA)'),
                selected: m2Dominance == true,
                selectedColor: palette.clearSurface,
                onSelected: (_) => onSetM2Dominant(true),
              ),
              ChoiceChip(
                key: const Key('cta_m2_dominant_no'),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                label: const Text('Nondominant / Codominant M2'),
                selected: m2Dominance == false,
                selectedColor: palette.criticalSurface,
                onSelected: (_) => onSetM2Dominant(false),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Immediate Code ICH Stop-Gate Card:
/// Surfaces 1-tap Peak SBP Observed chips (zero typing) right at the very top,
/// dynamically displays the tailored 2022 AHA/ASA ICH + 2025 AHA/ACC HTN acute BP
/// target banner, and renders a 1-glance immediate action checklist with automatic
/// crimson highlighting when [CaseDecisionState.onAnticoagulant] is true.
class _IchRapidStopGateCard extends StatelessWidget {
  const _IchRapidStopGateCard({
    required this.decisionState,
    required this.bpGuidance,
    required this.onSelectPeakSbp,
    required this.onToggleAnticoagulant,
    required this.onSelectAgent,
  });

  final CaseDecisionState decisionState;
  final IchPeakBpGuidance bpGuidance;
  final ValueChanged<IchPeakSbpRange> onSelectPeakSbp;
  final ValueChanged<bool> onToggleAnticoagulant;
  final ValueChanged<String> onSelectAgent;

  static const _ichAgents = [
    (id: 'warfarin', label: 'Warfarin'),
    (id: 'doac', label: 'DOAC'),
    (id: 'heparin_lmwh', label: 'Heparin/LMWH'),
    (id: 'other', label: 'Other'),
  ];

  static const _sbpOptions = [
    IchPeakSbpRange.under150,
    IchPeakSbpRange.range150To180,
    IchPeakSbpRange.range181To220,
    IchPeakSbpRange.over220,
  ];

  String _formatAnticoagContext() {
    final parts = <String>[];
    final agentLabel = switch (decisionState.anticoagAgent) {
      'warfarin' => 'Warfarin',
      'doac' => 'DOAC',
      'heparin_lmwh' => 'Heparin/LMWH',
      'other' => 'Other Anticoagulant',
      _ => null,
    };
    if (agentLabel != null) parts.add(agentLabel);
    final doseLabel = switch (decisionState.anticoagLastDose) {
      'lt_48h' => 'Last dose <48 h',
      'gte_48h' => 'Last dose ≥48 h',
      'unknown' => 'Last dose unknown',
      _ => null,
    };
    if (doseLabel != null) parts.add(doseLabel);
    if (decisionState.labInr != null) {
      parts.add('INR ${decisionState.labInr}');
    }
    if (decisionState.labAptt != null) {
      parts.add('aPTT ${decisionState.labAptt}s');
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);
    final selectedRange = decisionState.ichPeakSbpRange;
    final onAnticoag = decisionState.onAnticoagulant == true;
    final anticoagContext = _formatAnticoagContext();

    final (bpColor, bpSurface, bpIcon) = switch (selectedRange) {
      IchPeakSbpRange.under150 => (
          palette.clear,
          palette.clearSurface,
          Icons.check_circle_outline,
        ),
      IchPeakSbpRange.range150To180 => (
          palette.caution,
          palette.cautionSurface,
          Icons.trending_down_rounded,
        ),
      IchPeakSbpRange.range181To220 => (
          palette.critical,
          palette.criticalSurface,
          Icons.warning_amber_rounded,
        ),
      IchPeakSbpRange.over220 => (
          palette.critical,
          palette.criticalSurface,
          Icons.emergency_outlined,
        ),
      IchPeakSbpRange.unknown => (
          palette.accent,
          palette.accentSurface,
          Icons.touch_app_outlined,
        ),
    };

    return Card(
      key: const Key('ich_stop_gate_card'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: palette.critical,
          width: palette.isHighContrast ? 2.2 : 1.8,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Crimson Stop-Gate Header
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.emergency_rounded,
                      size: 18,
                      color: palette.critical,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'IMMEDIATE CODE ICH STOP-GATE',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                          color: palette.critical,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: palette.criticalSurface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: palette.critical,
                      width: palette.borderWidth,
                    ),
                  ),
                  child: Text(
                    '2022 ICH · 2025 HTN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: palette.critical,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // 1-Tap Peak SBP Observed Selector (Zero Free-Typing)
            Text(
              'Peak SBP Observed (mm Hg) — 1-Tap BP Target',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: palette.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final singleRow =
                    constraints.maxWidth >= 300 && textScale <= 1.15;
                if (singleRow) {
                  return Row(
                    key: const Key('ich_peak_sbp_selector'),
                    children: [
                      for (var i = 0; i < _sbpOptions.length; i++) ...[
                        Expanded(
                          child: _IchPeakSbpChip(
                            key: Key('ich_peak_sbp_${_sbpOptions[i].name}'),
                            range: _sbpOptions[i],
                            selected: selectedRange == _sbpOptions[i],
                            onTap: () => onSelectPeakSbp(_sbpOptions[i]),
                          ),
                        ),
                        if (i < _sbpOptions.length - 1) const SizedBox(width: 6),
                      ],
                    ],
                  );
                }
                return Wrap(
                  key: const Key('ich_peak_sbp_selector'),
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final range in _sbpOptions)
                      _IchPeakSbpChip(
                        key: Key('ich_peak_sbp_${range.name}'),
                        range: range,
                        selected: selectedRange == range,
                        onTap: () => onSelectPeakSbp(range),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 10),

            // Dynamic Color-Coded Immediate BP Target Banner
            Container(
              key: const Key('ich_bp_target_banner'),
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: bpSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: bpColor,
                  width: palette.isHighContrast ? 2.0 : 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(bpIcon, size: 17, color: bpColor),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'IMMEDIATE BP TARGET',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.4,
                                color: bpColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surface.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: bpColor,
                            width: palette.borderWidth,
                          ),
                        ),
                        child: Text(
                          bpGuidance.badgeLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: bpColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    bpGuidance.headline,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: palette.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    bpGuidance.detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.onSurface,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Super-Fast Immediate Next-Step Bullets (2-Second Scan)
            Text(
              'Immediate ICH Action Checklist',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: palette.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Column(
              key: const Key('ich_immediate_checklist'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _IchChecklistBulletTile(
                  icon: Icons.block_rounded,
                  accentColor: palette.critical,
                  title: 'STOP IVT / Antithrombotics',
                  body:
                      'Absolute contraindication to IV thrombolysis; immediately hold all anticoagulants and antiplatelets.',
                ),
                const SizedBox(height: 6),

                // Urgent Anticoagulant Reversal — Auto-Highlighted in Bold Crimson if onAnticoagulant == true
                Container(
                  key: const Key('ich_anticoag_reversal_tile'),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: onAnticoag
                        ? palette.criticalSurface
                        : palette.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: onAnticoag
                          ? palette.critical
                          : (palette.isHighContrast
                              ? palette.strongBorder
                              : palette.border),
                      width: onAnticoag ? 2.2 : palette.borderWidth,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (onAnticoag) ...[
                        Container(
                          key: const Key('ich_anticoag_crimson_banner'),
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: palette.critical,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.warning_rounded,
                                size: 16,
                                color: _contrastOn(palette.critical),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  anticoagContext.isNotEmpty
                                      ? 'ACTIVE ANTICOAGULANT ($anticoagContext) — REVERSE STAT (DO NOT WAIT FOR LABS)'
                                      : 'ACTIVE ANTICOAGULANT — REVERSE STAT (DO NOT WAIT FOR LABS)',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                    color: _contrastOn(palette.critical),
                                    height: 1.25,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.medication_liquid_outlined,
                                size: 17,
                                color: onAnticoag
                                    ? palette.critical
                                    : palette.caution,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Urgent Anticoagulant Reversal',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: onAnticoag
                                        ? palette.critical
                                        : palette.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          FilterChip(
                            key: const Key('ich_anticoag_quick_toggle'),
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            label: Text(
                              onAnticoag
                                  ? 'On Anticoagulant: YES'
                                  : 'On Anticoagulant?',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: onAnticoag
                                    ? palette.critical
                                    : palette.onSurface,
                              ),
                            ),
                            selected: onAnticoag,
                            selectedColor: palette.criticalSurface,
                            onSelected: onToggleAnticoagulant,
                          ),
                        ],
                      ),
                      if (onAnticoag) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final a in _ichAgents)
                              ChoiceChip(
                                key: Key('ich_anticoag_agent_${a.id}'),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.padded,
                                label: Text(a.label),
                                selected: decisionState.anticoagAgent == a.id,
                                selectedColor: palette.criticalSurface,
                                onSelected: (_) => onSelectAgent(a.id),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 5),
                      Text(
                        '• Warfarin (VKA): 4F-PCC over FFP for INR ≥2.0 (COR 1 B-R; may consider for INR 1.3–1.9, COR 2b C-LD) + IV Vitamin K 5–10 mg (COR 1 C-LD).\n'
                        '• Apixaban / Rivaroxaban / Edoxaban (FXa): Andexanet alfa (COR 2a B-NR) or 4F-PCC / aPCC (COR 2b B-NR); consider activated charcoal if recent dose (<2–8 h).\n'
                        '• Dabigatran: Idarucizumab 5 g IV (COR 2a B-NR; aPCC/PCC or RRT if unavailable; activated charcoal if <2–8 h).\n'
                        '• Heparin (UFH/LMWH): IV Protamine (COR 2a UFH, max 50 mg over 10 min; COR 2b partial LMWH).\n'
                        '• Antiplatelet-only: Avoid routine platelet transfusion outside emergent surgery (PATCH · COR 3: Harm B-R).',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.onSurface,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                _IchChecklistBulletTile(
                  icon: Icons.monitor_heart_outlined,
                  accentColor: palette.caution,
                  title: 'Arterial Line (A-Line) & IV Drip',
                  body:
                      'Place arterial line for beat-to-beat titration on continuous IV nicardipine or clevidipine (avoid nitroglycerin); frequent neuro/GCS/pupil checks; HOB 30°.',
                ),
                const SizedBox(height: 6),

                _IchChecklistBulletTile(
                  icon: Icons.medical_services_outlined,
                  accentColor: palette.critical,
                  title: 'Stat Neurosurgery Consult',
                  body:
                      'Evaluate for EVD (hydrocephalus / large IVH + impaired LOC, COR 1), cerebellar ICH >3 cm (≥15 mL) / brainstem compression (COR 1), or surgical/MIS evacuation (>20–30 mL, GCS 5–12, COR 2a).',
                ),
                const SizedBox(height: 6),

                _IchChecklistBulletTile(
                  icon: Icons.notifications_active_outlined,
                  accentColor: palette.critical,
                  title: 'Activate Hemorrhagic Stroke Alert / Neuro-ICU',
                  body:
                      'Activate institutional hemorrhagic stroke / Code ICH alert and arrange Neuro-ICU or dedicated stroke unit bed (COR 1 A); secure airway if GCS ≤8.',
                ),
                const SizedBox(height: 6),

                _IchChecklistBulletTile(
                  icon: Icons.biotech_outlined,
                  accentColor: palette.accent,
                  title: 'Stat CTA Head & Baseline Labs',
                  body:
                      'CTA ± CTV for spot sign & vascular malformation (AVM, aneurysm, dAVF, CVST; COR 1 B-NR high-risk / COR 2a unselected); coags/CBC/type & screen; normoglycemia (<180–200, treat <40–60 COR 1); normothermia (COR 2b).',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _IchPeakSbpChip extends StatelessWidget {
  const _IchPeakSbpChip({
    super.key,
    required this.range,
    required this.selected,
    required this.onTap,
  });

  final IchPeakSbpRange range;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final (accent, surface) = switch (range) {
      IchPeakSbpRange.under150 => (palette.clear, palette.clearSurface),
      IchPeakSbpRange.range150To180 => (palette.caution, palette.cautionSurface),
      IchPeakSbpRange.range181To220 => (palette.critical, palette.criticalSurface),
      IchPeakSbpRange.over220 => (palette.critical, palette.criticalSurface),
      IchPeakSbpRange.unknown => (palette.accent, palette.accentSurface),
    };

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minWidth: 64, minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? surface : palette.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? accent
                  : (palette.isHighContrast
                      ? palette.strongBorder
                      : palette.border),
              width: selected ? 2.0 : palette.borderWidth,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  Icon(Icons.check_circle, size: 14, color: accent),
                  const SizedBox(width: 4),
                ],
                Text(
                  range.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: selected ? accent : palette.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IchChecklistBulletTile extends StatelessWidget {
  const _IchChecklistBulletTile({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: palette.isHighContrast ? palette.strongBorder : palette.border,
          width: palette.borderWidth,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 17, color: accentColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: palette.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.onSurface,
                    height: 1.32,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
