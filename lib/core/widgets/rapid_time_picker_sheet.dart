import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../utils/calendar_date_utils.dart';

enum _DayChoice { today, yesterday, custom }

/// Zero-keyboard, to-the-minute scrollable hour & minute wheel picker with
/// Today / Yesterday / Custom date selection and a hard no-future guardrail.
class RapidTimePickerSheet extends StatefulWidget {
  const RapidTimePickerSheet({
    super.key,
    required this.title,
    this.initialDateTime,
    required this.use24HourClock,
    this.nowProvider,
    this.isDialog = false,
  });

  final String title;
  final DateTime? initialDateTime;
  final bool use24HourClock;

  /// Optional clock source for deterministic testing of future-time blocking.
  final DateTime Function()? nowProvider;

  /// True when presented in a centered/hinge-docked dialog on wide displays.
  final bool isDialog;

  static Rect? _findVerticalHinge(BuildContext context, Size size) {
    final features = MediaQuery.displayFeaturesOf(context);
    for (final DisplayFeature f in features) {
      final isFoldOrHinge =
          f.type == DisplayFeatureType.hinge || f.type == DisplayFeatureType.fold;
      if (!isFoldOrHinge) continue;
      final b = f.bounds;
      final spansVertically =
          b.height >= size.height * 0.80 && b.left > 0 && b.right < size.width;
      if (spansVertically &&
          (f.type == DisplayFeatureType.hinge ||
              f.state == DisplayFeatureState.postureHalfOpened ||
              f.state == DisplayFeatureState.postureFlat)) {
        return b;
      }
    }
    return null;
  }

  static Future<DateTime?> show(
    BuildContext context, {
    required String title,
    DateTime? initialDateTime,
    required bool use24HourClock,
    DateTime Function()? nowProvider,
  }) {
    final palette = ClinicalPalette.of(context);
    final size = MediaQuery.sizeOf(context);
    final verticalHinge = _findVerticalHinge(context, size);

    if (size.width >= 640 || verticalHinge != null) {
      return showDialog<DateTime>(
        context: context,
        builder: (dialogCtx) {
          final sheet = RapidTimePickerSheet(
            title: title,
            initialDateTime: initialDateTime,
            use24HourClock: use24HourClock,
            nowProvider: nowProvider,
            isDialog: true,
          );
          final card = Material(
            color: palette.surface,
            elevation: palette.isHighContrast ? 0 : 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: palette.isHighContrast
                    ? palette.strongBorder
                    : palette.border,
                width: palette.isHighContrast ? 1.5 : 1.0,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: sheet,
          );

          // Flutter's `showDialog` automatically wraps routes in
          // `DisplayFeatureSubScreen`, confining the dialog to a single screen
          // half whenever a vertical hinge/fold is present (never straddling
          // the physical crease) while centering cleanly at maxWidth: 520 on
          // standard wide displays.
          return Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: card,
            ),
          );
        },
      );
    }

    return showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: palette.isHighContrast
            ? BorderSide(color: palette.strongBorder, width: 1.5)
            : BorderSide.none,
      ),
      builder: (_) => RapidTimePickerSheet(
        title: title,
        initialDateTime: initialDateTime,
        use24HourClock: use24HourClock,
        nowProvider: nowProvider,
      ),
    );
  }

  @override
  State<RapidTimePickerSheet> createState() => _RapidTimePickerSheetState();
}

class _RapidTimePickerSheetState extends State<RapidTimePickerSheet> {
  late DateTime _selectedDate;
  late int _hour24;
  late int _minute;
  late bool _isPm;

  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;
  FixedExtentScrollController? _amPmController;

  DateTime _now() => (widget.nowProvider ?? DateTime.now)();

  DateTime _dateOnly(DateTime dt) => CalendarDateUtils.dateOnly(dt);

  DateTime _minuteFloor(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day, dt.hour, dt.minute);

  @override
  void initState() {
    super.initState();
    final now = _now();
    final today = _dateOnly(now);
    final earliest = CalendarDateUtils.subtractCalendarDays(today, 30);
    final initial = widget.initialDateTime ?? now;

    var initDate = _dateOnly(initial);
    if (initDate.isBefore(earliest)) {
      initDate = earliest;
    } else if (initDate.isAfter(today)) {
      initDate = today;
    }
    _selectedDate = initDate;

    _hour24 = initial.hour;
    _minute = initial.minute;
    _isPm = _hour24 >= 12;

    if (widget.use24HourClock) {
      _hourController = FixedExtentScrollController(initialItem: _hour24);
    } else {
      final h12 = _hour24 % 12; // 0 => 12, 1..11 => 1..11
      _hourController = FixedExtentScrollController(initialItem: h12);
      _amPmController = FixedExtentScrollController(initialItem: _isPm ? 1 : 0);
    }
    _minuteController = FixedExtentScrollController(initialItem: _minute);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    _amPmController?.dispose();
    super.dispose();
  }

  DateTime _buildSelectedDateTime() {
    return CalendarDateUtils.combineDateAndTime(_selectedDate, _hour24, _minute);
  }

  bool _isInFuture(DateTime candidate, DateTime now) {
    return candidate.isAfter(_minuteFloor(now));
  }

  _DayChoice _currentDayChoice(DateTime now) {
    final diffDays = CalendarDateUtils.calendarDayDifference(now, _selectedDate);
    if (diffDays == 0) return _DayChoice.today;
    if (diffDays == 1) return _DayChoice.yesterday;
    return _DayChoice.custom;
  }

  void _selectToday() {
    final today = _dateOnly(_now());
    setState(() => _selectedDate = today);
  }

  void _selectYesterday() {
    final yesterday = CalendarDateUtils.yesterdayOf(_now());
    setState(() => _selectedDate = yesterday);
  }

  Future<void> _pickCustomDate() async {
    final now = _now();
    final today = _dateOnly(now);
    final firstDate = CalendarDateUtils.subtractCalendarDays(today, 30);
    final initialDate = _selectedDate.isBefore(firstDate)
        ? firstDate
        : (_selectedDate.isAfter(today) ? today : _selectedDate);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: today,
      helpText: 'Select date (up to 30 days ago)',
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = _dateOnly(picked);
      });
    }
  }

  void _jumpToNow() {
    final now = _now();
    setState(() {
      _selectedDate = _dateOnly(now);
      _hour24 = now.hour;
      _minute = now.minute;
      _isPm = _hour24 >= 12;
    });
    if (widget.use24HourClock) {
      _hourController.jumpToItem(_hour24);
    } else {
      _hourController.jumpToItem(_hour24 % 12);
      _amPmController?.jumpToItem(_isPm ? 1 : 0);
    }
    _minuteController.jumpToItem(_minute);
  }

  void _handleSave() {
    final now = _now();
    final candidate = _buildSelectedDateTime();
    if (_isInFuture(candidate, now)) {
      setState(() {});
      return;
    }
    Navigator.pop(context, candidate);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final itemExtent = (44.0 * textScale.clamp(1.0, 1.35)).roundToDouble();
    final wheelHeight = (itemExtent * 4.3).clamp(188.0, 240.0);
    final amPmWidth = (80.0 * textScale.clamp(1.0, 1.25)).roundToDouble();

    final now = _now();
    final preview = _buildSelectedDateTime();
    final isFuture = _isInFuture(preview, now);
    final dayChoice = _currentDayChoice(now);

    final dayLabel = switch (dayChoice) {
      _DayChoice.today => 'Today',
      _DayChoice.yesterday => 'Yesterday',
      _DayChoice.custom => DateFormat('EEE, MMM d').format(preview),
    };
    final customChipLabel = dayChoice == _DayChoice.custom
        ? DateFormat('MMM d').format(_selectedDate)
        : 'Custom';

    final timeStr = widget.use24HourClock
        ? DateFormat('HH:mm').format(preview)
        : DateFormat('h:mm a').format(preview);

    final hourCount = widget.use24HourClock ? 24 : 12;
    final activeAccent = isFuture ? palette.critical : palette.accent;
    final activeSurface =
        isFuture ? palette.criticalSurface : palette.accentSurface;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.isDialog) ...[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.mutedText.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Set Time',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: palette.mutedText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: palette.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$dayLabel · $timeStr',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: activeAccent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  key: const Key('rapid_time_now_button'),
                  onPressed: _jumpToNow,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.accent,
                    minimumSize: const Size(48, 44),
                    tapTargetSize: MaterialTapTargetSize.padded,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.my_location, size: 16),
                  label: const Text('Now'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Clean 3-segment date selector: Today | Yesterday | Custom (calendar)
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: palette.cardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: palette.isHighContrast
                      ? palette.strongBorder
                      : palette.border,
                  width: palette.borderWidth,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _DaySegmentButton(
                      key: const Key('rapid_time_day_today'),
                      label: 'Today',
                      selected: dayChoice == _DayChoice.today,
                      onTap: _selectToday,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _DaySegmentButton(
                      key: const Key('rapid_time_day_yesterday'),
                      label: 'Yesterday',
                      selected: dayChoice == _DayChoice.yesterday,
                      onTap: _selectYesterday,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _DaySegmentButton(
                      key: const Key('rapid_time_day_custom'),
                      label: customChipLabel,
                      icon: Icons.calendar_today_outlined,
                      selected: dayChoice == _DayChoice.custom,
                      onTap: _pickCustomDate,
                    ),
                  ),
                ],
              ),
            ),
            if (isFuture) ...[
              const SizedBox(height: 10),
              Container(
                key: const Key('rapid_time_future_warning'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: palette.criticalSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: palette.critical,
                    width: palette.borderWidth,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: palette.critical,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Time cannot be in the future',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.critical,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    TextButton(
                      key: const Key('rapid_time_set_to_now_button'),
                      onPressed: _jumpToNow,
                      style: TextButton.styleFrom(
                        foregroundColor: palette.critical,
                        minimumSize: const Size(48, 44),
                        tapTargetSize: MaterialTapTargetSize.padded,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      child: const Text(
                        'Set to Now',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            // Tactile Scrollable Hour & Minute Wheel with center highlight band
            SizedBox(
              height: wheelHeight,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  IgnorePointer(
                    child: Container(
                      height: itemExtent + 4,
                      decoration: BoxDecoration(
                        color: activeSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: palette.isHighContrast
                              ? (isFuture
                                  ? palette.critical
                                  : palette.strongBorder)
                              : activeAccent.withValues(alpha: 0.45),
                          width: palette.borderWidth,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: ListWheelScrollView.useDelegate(
                          key: const Key('rapid_time_hour_wheel'),
                          controller: _hourController,
                          itemExtent: itemExtent,
                          perspective: 0.003,
                          diameterRatio: 1.5,
                          physics: const FixedExtentScrollPhysics(),
                          onSelectedItemChanged: (rawIndex) {
                            final idx =
                                ((rawIndex % hourCount) + hourCount) % hourCount;
                            setState(() {
                              if (widget.use24HourClock) {
                                _hour24 = idx;
                              } else {
                                _hour24 = _isPm ? idx + 12 : idx;
                              }
                            });
                          },
                          childDelegate: ListWheelChildLoopingListDelegate(
                            children: List.generate(hourCount, (i) {
                              final display = widget.use24HourClock
                                  ? i.toString().padLeft(2, '0')
                                  : (i == 0 ? '12' : i.toString());
                              final isSelected = widget.use24HourClock
                                  ? _hour24 == i
                                  : (_hour24 % 12) == i;
                              return Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    display,
                                    style:
                                        theme.textTheme.headlineSmall?.copyWith(
                                      height: 1.1,
                                      fontWeight: isSelected
                                          ? FontWeight.w900
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? activeAccent
                                          : palette.mutedText,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                      Text(
                        ':',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: activeAccent,
                        ),
                      ),
                      Expanded(
                        child: ListWheelScrollView.useDelegate(
                          key: const Key('rapid_time_minute_wheel'),
                          controller: _minuteController,
                          itemExtent: itemExtent,
                          perspective: 0.003,
                          diameterRatio: 1.5,
                          physics: const FixedExtentScrollPhysics(),
                          onSelectedItemChanged: (rawIndex) {
                            final idx = ((rawIndex % 60) + 60) % 60;
                            setState(() => _minute = idx);
                          },
                          childDelegate: ListWheelChildLoopingListDelegate(
                            children: List.generate(60, (m) {
                              final isSelected = _minute == m;
                              return Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    m.toString().padLeft(2, '0'),
                                    style:
                                        theme.textTheme.headlineSmall?.copyWith(
                                      height: 1.1,
                                      fontWeight: isSelected
                                          ? FontWeight.w900
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? activeAccent
                                          : palette.mutedText,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                      if (!widget.use24HourClock)
                        SizedBox(
                          width: amPmWidth,
                          child: ListWheelScrollView(
                            key: const Key('rapid_time_ampm_wheel'),
                            controller: _amPmController,
                            itemExtent: itemExtent,
                            perspective: 0.003,
                            diameterRatio: 1.5,
                            physics: const FixedExtentScrollPhysics(),
                            onSelectedItemChanged: (index) {
                              setState(() {
                                _isPm = index == 1;
                                final h12 = _hour24 % 12;
                                _hour24 = _isPm ? h12 + 12 : h12;
                              });
                            },
                            children: [
                              Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'AM',
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      height: 1.1,
                                      fontWeight: !_isPm
                                          ? FontWeight.w900
                                          : FontWeight.w500,
                                      color: !_isPm
                                          ? activeAccent
                                          : palette.mutedText,
                                    ),
                                  ),
                                ),
                              ),
                              Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'PM',
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      height: 1.1,
                                      fontWeight: _isPm
                                          ? FontWeight.w900
                                          : FontWeight.w500,
                                      color: _isPm
                                          ? activeAccent
                                          : palette.mutedText,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 8,
                      ),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Cancel', maxLines: 1),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    key: const Key('rapid_time_save_button'),
                    onPressed: isFuture ? null : _handleSave,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 10,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: const Icon(Icons.check),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Save $timeStr', maxLines: 1),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DaySegmentButton extends StatelessWidget {
  const _DaySegmentButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = ClinicalPalette.of(context);
    return Material(
      color: selected ? palette.accentSurface : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: selected
                ? Border.all(
                    color: palette.isHighContrast
                        ? palette.accent
                        : palette.accent.withValues(alpha: 0.55),
                    width: palette.borderWidth,
                  )
                : null,
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 14,
                    color: selected ? palette.accent : palette.mutedText,
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? palette.accent : palette.onSurface,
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
