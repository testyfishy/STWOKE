import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';

/// Zero-keyboard, to-the-minute scrollable hour & minute wheel picker with
/// 1-tap Today / Yesterday / 2 Days Ago toggle (year auto-populated implicitly).
class RapidTimePickerSheet extends StatefulWidget {
  const RapidTimePickerSheet({
    super.key,
    required this.title,
    this.initialDateTime,
    required this.use24HourClock,
  });

  final String title;
  final DateTime? initialDateTime;
  final bool use24HourClock;

  static Future<DateTime?> show(
    BuildContext context, {
    required String title,
    DateTime? initialDateTime,
    required bool use24HourClock,
  }) {
    final palette = ClinicalPalette.of(context);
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
      ),
    );
  }

  @override
  State<RapidTimePickerSheet> createState() => _RapidTimePickerSheetState();
}

class _RapidTimePickerSheetState extends State<RapidTimePickerSheet> {
  /// 0 = Today, 1 = Yesterday, 2 = 2 Days Ago
  late int _dayOffset;
  late int _hour24;
  late int _minute;
  late bool _isPm;

  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;
  FixedExtentScrollController? _amPmController;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final initial = widget.initialDateTime ?? now;

    final todayDate = DateTime(now.year, now.month, now.day);
    final initDate = DateTime(initial.year, initial.month, initial.day);
    final diffDays = todayDate.difference(initDate).inDays;
    _dayOffset = diffDays.clamp(0, 2);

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
    final now = DateTime.now();
    final baseDay = DateTime(now.year, now.month, now.day).subtract(Duration(days: _dayOffset));
    return DateTime(baseDay.year, baseDay.month, baseDay.day, _hour24, _minute);
  }

  void _jumpToNow() {
    final now = DateTime.now();
    setState(() {
      _dayOffset = 0;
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = ClinicalPalette.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final itemExtent = (44.0 * textScale.clamp(1.0, 1.35)).roundToDouble();
    final wheelHeight = (itemExtent * 4.3).clamp(188.0, 240.0);
    final amPmWidth = (80.0 * textScale.clamp(1.0, 1.25)).roundToDouble();

    final preview = _buildSelectedDateTime();
    final dayLabel = switch (_dayOffset) {
      0 => 'Today',
      1 => 'Yesterday',
      _ => DateFormat('EEE, MMM d').format(preview),
    };
    final timeStr = widget.use24HourClock
        ? DateFormat('HH:mm').format(preview)
        : DateFormat('h:mm a').format(preview);

    final hourCount = widget.use24HourClock ? 24 : 12;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: palette.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$dayLabel · $timeStr',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: palette.accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _jumpToNow,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.accent,
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.my_location, size: 16),
                  label: const Text('Now'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SegmentedButton<int>(
              showSelectedIcon: false,
              style: const ButtonStyle(
                padding: WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                ),
              ),
              segments: const [
                ButtonSegment(
                  value: 0,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Today', maxLines: 1),
                  ),
                ),
                ButtonSegment(
                  value: 1,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Yesterday', maxLines: 1),
                  ),
                ),
                ButtonSegment(
                  value: 2,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('2 Days Ago', maxLines: 1),
                  ),
                ),
              ],
              selected: {_dayOffset},
              onSelectionChanged: (s) => setState(() => _dayOffset = s.first),
            ),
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
                        color: palette.accentSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: palette.isHighContrast
                              ? palette.strongBorder
                              : palette.accent.withValues(alpha: 0.45),
                          width: palette.borderWidth,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: ListWheelScrollView.useDelegate(
                          controller: _hourController,
                          itemExtent: itemExtent,
                          perspective: 0.003,
                          diameterRatio: 1.5,
                          physics: const FixedExtentScrollPhysics(),
                          onSelectedItemChanged: (rawIndex) {
                            final idx = ((rawIndex % hourCount) + hourCount) % hourCount;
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
                                    style: theme.textTheme.headlineSmall?.copyWith(
                                      height: 1.1,
                                      fontWeight: isSelected ? FontWeight.w900 : FontWeight.w500,
                                      color: isSelected
                                          ? palette.accent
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
                          color: palette.accent,
                        ),
                      ),
                      Expanded(
                        child: ListWheelScrollView.useDelegate(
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
                                    style: theme.textTheme.headlineSmall?.copyWith(
                                      height: 1.1,
                                      fontWeight: isSelected ? FontWeight.w900 : FontWeight.w500,
                                      color: isSelected
                                          ? palette.accent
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
                                      fontWeight: !_isPm ? FontWeight.w900 : FontWeight.w500,
                                      color: !_isPm
                                          ? palette.accent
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
                                      fontWeight: _isPm ? FontWeight.w900 : FontWeight.w500,
                                      color: _isPm
                                          ? palette.accent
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
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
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
                    onPressed: () => Navigator.pop(context, _buildSelectedDateTime()),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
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
