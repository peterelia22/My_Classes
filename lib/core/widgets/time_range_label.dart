import 'package:flutter/material.dart';
import 'package:my_classes/core/constants/app_constants.dart';

class TimeRangeLabel extends StatelessWidget {
  const TimeRangeLabel({
    super.key,
    required this.startTime,
    required this.endTime,
    required this.style,
  });

  final String startTime;
  final String endTime;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final start = _TimeParts.from(startTime);
    final end = _TimeParts.from(endTime);
    final sharePeriod = start.period != null && start.period == end.period;
    final range = sharePeriod
        ? '\u2066${start.clock}\u2069-\u2066${end.clock}\u2069 ${end.period}'
        : '\u2066${start.clock}\u2069 ${start.period ?? ''}-'
              '\u2066${end.clock}\u2069 ${end.period ?? ''}';

    return Text(
      range.trim(),
      style: style,
      textDirection: TextDirection.rtl,
      maxLines: 1,
      softWrap: false,
    );
  }
}

class _TimeParts {
  const _TimeParts({required this.clock, required this.period});

  final String clock;
  final String? period;

  factory _TimeParts.from(String time) {
    final formattedTime = AppConstants.formatTimeForDisplay(time);
    final period = formattedTime.endsWith(' م')
        ? 'م'
        : formattedTime.endsWith(' ص')
        ? 'ص'
        : null;

    return _TimeParts(
      clock: period == null
          ? formattedTime
          : formattedTime.substring(0, formattedTime.length - 2),
      period: period,
    );
  }
}
