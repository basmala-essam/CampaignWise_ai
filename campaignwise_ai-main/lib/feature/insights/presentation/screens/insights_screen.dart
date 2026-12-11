 
import 'dart:math' as math;

import 'package:campaignwise_ai/core/AppColors.dart';
import 'package:campaignwise_ai/feature/upload/presentation/cubit/upload_cubit.dart';
import 'package:campaignwise_ai/feature/upload/presentation/cubit/uploadstate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  final Set<String> selectedSegments = {'High', 'Medium', 'Low'};

  double contactPercent = 30;

  String selectedDatePreset = 'All time';

  DateTime? startDate;
  DateTime? endDate;

  static const Color highColor = Color(0xFF16A36A);
  static const Color mediumColor = Color(0xFFF2A93B);
  static const Color lowColor = Color(0xFFE35D5B);

  double? getProbability(dynamic value) {
    if (value == null) return null;

    final number = double.tryParse(value.toString());

    if (number == null || !number.isFinite) return null;

    return (number > 1 ? number / 100 : number)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  DateTime? parseDate(dynamic value) {
    if (value == null) return null;

    final text = value.toString().trim();

    if (text.isEmpty) return null;

    final standardDate = DateTime.tryParse(text);

    if (standardDate != null) {
      return DateTime(
        standardDate.year,
        standardDate.month,
        standardDate.day,
      );
    }

    final parts = text.split(RegExp(r'[-/]'));

    if (parts.length == 3) {
      final first = int.tryParse(parts[0]);
      final second = int.tryParse(parts[1]);
      final third = int.tryParse(parts[2]);

      if (first != null && second != null && third != null) {
        int day;
        int month;
        int year;

        if (parts[0].length == 4) {
          year = first;
          month = second;
          day = third;
        } else {
          day = first;
          month = second;
          year = third;
        }

        if (year < 100) year += 2000;

        final date = DateTime(year, month, day);

        if (date.year == year &&
            date.month == month &&
            date.day == day) {
          return date;
        }
      }
    }

    return null;
  }

  String getSegment(double probability) {
    if (probability >= 0.7) return 'High';
    if (probability >= 0.4) return 'Medium';
    return 'Low';
  }

  List<Map<String, dynamic>> getCustomerData(
    List<dynamic> results,
    UploadCubit cubit,
  ) {
    final customers = <Map<String, dynamic>>[];

    for (final item in results) {
      if (item is! Map) continue;

      final prediction = Map<String, dynamic>.from(item);

      final original = cubit.getCustomerById(
        prediction['customer_id'],
      );

      final probability = getProbability(
        prediction['probability'],
      );

      if (probability == null) continue;

      customers.add({
        ...?original,
        ...prediction,
        '_probability': probability,
        '_date': parseDate(original?['Dt_Customer']),
      });
    }

    customers.sort((a, b) {
      return (b['_probability'] as double)
          .compareTo(a['_probability'] as double);
    });

    return customers;
  }

  int getContactCount(int total) {
    if (total == 0 || contactPercent == 0) return 0;

    return math.min(
      total,
      (total * contactPercent / 100).ceil(),
    );
  }

  double getExpectedResponders(
    List<Map<String, dynamic>> customers,
  ) {
    return customers.fold<double>(
      0,
      (sum, customer) =>
          sum + (customer['_probability'] as double),
    );
  }

  void resetFilters() {
    setState(() {
      selectedSegments
        ..clear()
        ..addAll({'High', 'Medium', 'Low'});

      contactPercent = 30;
      selectedDatePreset = 'All time';
      startDate = null;
      endDate = null;
    });
  }

  void applyPreset(String preset, DateTime? latestDate) {
    setState(() {
      selectedDatePreset = preset;

      if (preset == 'All time' || latestDate == null) {
        startDate = null;
        endDate = null;
        return;
      }

      if (preset == 'Last 7 days') {
        startDate = latestDate.subtract(
          const Duration(days: 6),
        );
        endDate = latestDate;
      } else if (preset == 'Last 30 days') {
        startDate = latestDate.subtract(
          const Duration(days: 29),
        );
        endDate = latestDate;
      } else if (preset == 'Month to date') {
        startDate = DateTime(
          latestDate.year,
          latestDate.month,
          1,
        );
        endDate = latestDate;
      }
    });
  }

  Future<void> chooseCustomDateRange(
    BuildContext context,
    DateTime? latestDate,
  ) async {
    final now = latestDate ?? DateTime.now();

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: startDate != null && endDate != null
          ? DateTimeRange(
              start: startDate!,
              end: endDate!,
            )
          : DateTimeRange(
              start: DateTime(now.year, now.month, 1),
              end: now,
            ),
    );

    if (picked == null) return;

    setState(() {
      selectedDatePreset = 'Custom';
      startDate = picked.start;
      endDate = picked.end;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pagecolor,
      appBar: AppBar(
        backgroundColor: AppColors.surfacecardcolor,
        title: const Text(
          'CampaignWise AI',
          style: TextStyle(
            color: AppColors.textcolor,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: BlocBuilder<UploadCubit, UploadState>(
        builder: (context, state) {
          if (state is UploadInitial) {
            return const Center(
              child: Text('Upload a CSV file to see insights'),
            );
          }

          if (state is UploadLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (state is UploadFailure) {
            return const Center(
              child: Text('Unable to load insights'),
            );
          }

          if (state is! UploadSuccess) {
            return const SizedBox();
          }

          final results =
              state.responseData['results'] as List? ?? [];

          final cubit = context.read<UploadCubit>();

          final allCustomers = getCustomerData(results, cubit);

          final datedCustomers = allCustomers
              .where((c) => c['_date'] is DateTime)
              .toList();

          DateTime? latestDate;

          if (datedCustomers.isNotEmpty) {
            latestDate = datedCustomers
                .map((c) => c['_date'] as DateTime)
                .reduce((a, b) => a.isAfter(b) ? a : b);
          }

          final filteredCustomers = allCustomers.where((customer) {
            final probability =
                customer['_probability'] as double;

            if (!selectedSegments.contains(
              getSegment(probability),
            )) {
              return false;
            }

            if (startDate != null || endDate != null) {
              final date = customer['_date'];

              if (date is! DateTime) return false;

              if (startDate != null && date.isBefore(startDate!)) {
                return false;
              }

              if (endDate != null &&
                  date.isAfter(endDate!)) {
                return false;
              }
            }

            return true;
          }).toList();

          final total = filteredCustomers.length;

          final average = total == 0
              ? 0.0
              : getExpectedResponders(filteredCustomers) / total;

          final high = filteredCustomers
              .where((c) =>
                  getSegment(c['_probability']) == 'High')
              .length;

          final medium = filteredCustomers
              .where((c) =>
                  getSegment(c['_probability']) == 'Medium')
              .length;

          final low = filteredCustomers
              .where((c) =>
                  getSegment(c['_probability']) == 'Low')
              .length;

          final expectedTotal =
              getExpectedResponders(filteredCustomers);

          final contactCount = getContactCount(total);

          final contactedCustomers =
              filteredCustomers.take(contactCount).toList();

          final expectedContacted =
              getExpectedResponders(contactedCustomers);

          final capturedShare = expectedTotal == 0
              ? 0.0
              : expectedContacted / expectedTotal;

          final top30Count = total == 0
              ? 0
              : (total * 0.30).ceil();

          final top30Customers =
              filteredCustomers.take(top30Count).toList();

          final top30Expected =
              getExpectedResponders(top30Customers);

          final targetPercentage = expectedTotal == 0
              ? 0.0
              : top30Expected / expectedTotal * 100;

          final targetAchieved = targetPercentage >= 60;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Campaign insights',
                  style: TextStyle(
                    color: AppColors.textcolor,
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 6),

                const Text(
                  'Understand and optimize your campaign targeting.',
                  style: TextStyle(
                    color: AppColors.textmutedcolor,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 22),

                _sectionTitle('Customer segment'),

                const SizedBox(height: 10),

                Wrap(
                  spacing: 8,
                  children: ['High', 'Medium', 'Low'].map((segment) {
                    return FilterChip(
                      label: Text(segment),
                      selected: selectedSegments.contains(segment),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            selectedSegments.add(segment);
                          } else {
                            selectedSegments.remove(segment);
                          }
                        });
                      },
                      selectedColor:
                          AppColors.brandprimary.withOpacity(0.12),
                      checkmarkColor: AppColors.brandprimary,
                    );
                  }).toList(),
                ),

                const SizedBox(height: 20),

                _sectionTitle('Date range'),

                const SizedBox(height: 10),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    'All time',
                    'Last 7 days',
                    'Last 30 days',
                    'Month to date',
                  ].map((preset) {
                    return ChoiceChip(
                      label: Text(preset),
                      selected: selectedDatePreset == preset,
                      onSelected: (_) {
                        applyPreset(preset, latestDate);
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 8),

                OutlinedButton.icon(
                  onPressed: () =>
                      chooseCustomDateRange(context, latestDate),
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                    selectedDatePreset == 'Custom' &&
                            startDate != null &&
                            endDate != null
                        ? '${startDate!.day}/${startDate!.month}/${startDate!.year} - ${endDate!.day}/${endDate!.month}/${endDate!.year}'
                        : 'Custom date range',
                  ),
                ),

                const SizedBox(height: 8),

                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: resetFilters,
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Reset filters'),
                  ),
                ),

                const SizedBox(height: 16),

                if (filteredCustomers.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppColors.surfacecardcolor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.bordercolor,
                      ),
                    ),
                    child: const Center(
                      child: Text(
                        'مفيش عملاء بالمواصفات دي',
                        style: TextStyle(
                          color: AppColors.textcolor,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                else ...[
                  _sectionTitle('Targeting'),

                  const SizedBox(height: 12),

                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Contact percentage',
                          style: _headingStyle,
                        ),

                        const SizedBox(height: 8),

                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Customers to contact',
                              style: TextStyle(
                                color: AppColors.textmutedcolor,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              '${contactPercent.round()}%',
                              style: const TextStyle(
                                color: AppColors.brandprimary,
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                          ],
                        ),

                        Slider(
                          value: contactPercent,
                          min: 0,
                          max: 100,
                          divisions: 100,
                          activeColor: AppColors.brandprimary,
                          label: '${contactPercent.round()}%',
                          onChanged: (value) {
                            setState(() {
                              contactPercent = value;
                            });
                          },
                        ),

                        Text(
                          '$contactCount of $total customers',
                          style: const TextStyle(
                            color: AppColors.textmutedcolor,
                            fontSize: 12,
                          ),
                        ),

                        const SizedBox(height: 24),

                        const Text(
                          'Targeting curve',
                          style: _headingStyle,
                        ),

                        const SizedBox(height: 12),

                        SizedBox(
                          height: 230,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _TargetingChartPainter(
                              probabilities: filteredCustomers
                                  .map((c) =>
                                      c['_probability'] as double)
                                  .toList(),
                              contactPercent: contactPercent,
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        _resultLine(
                          'Expected responders contacted',
                          expectedContacted.toStringAsFixed(1),
                        ),

                        const SizedBox(height: 12),

                        _resultLine(
                          'Share of all expected responders',
                          '${(capturedShare * 100).toStringAsFixed(1)}%',
                        ),

                        const Divider(height: 28),

                        Text(
                          'If you contact only the top '
                          '${contactPercent.round()}% of customers, '
                          'you are expected to reach '
                          '${(capturedShare * 100).toStringAsFixed(1)}% '
                          'of all responders.',
                          style: const TextStyle(
                            color: AppColors.textcolor,
                            fontSize: 13,
                            height: 1.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),

                        const SizedBox(height: 14),

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: targetAchieved
                                ? highColor.withOpacity(0.10)
                                : lowColor.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Top 30% target: '
                            '${targetPercentage.toStringAsFixed(1)}% '
                            '(Goal: 60%+)',
                            style: TextStyle(
                              color: targetAchieved
                                  ? highColor
                                  : lowColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  _sectionTitle('Campaign overview'),

                  const SizedBox(height: 12),

                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _MetricCard(
                        title: 'Total Customers',
                        value: '$total',
                        icon: Icons.people_outline,
                      ),
                      _MetricCard(
                        title: 'Average Probability',
                        value:
                            '${(average * 100).toStringAsFixed(1)}%',
                        icon: Icons.analytics_outlined,
                      ),
                      _MetricCard(
                        title: 'High Potential',
                        value: '$high',
                        icon: Icons.trending_up,
                      ),
                      _MetricCard(
                        title: 'Low Potential',
                        value: '$low',
                        icon: Icons.trending_down,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  _sectionTitle('Response distribution'),

                  const SizedBox(height: 12),

                  _card(
                    child: Column(
                      children: [
                        _ProbabilityBar(
                          title: 'High (70%+)',
                          count: high,
                          total: total,
                          color: highColor,
                        ),
                        const SizedBox(height: 20),
                        _ProbabilityBar(
                          title: 'Medium (40–69%)',
                          count: medium,
                          total: total,
                          color: mediumColor,
                        ),
                        const SizedBox(height: 20),
                        _ProbabilityBar(
                          title: 'Low (Below 40%)',
                          count: low,
                          total: total,
                          color: lowColor,
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                const Text(
                  'Responders are estimates based on model probabilities.',
                  style: TextStyle(
                    color: AppColors.textmutedcolor,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static const TextStyle _headingStyle = TextStyle(
    color: AppColors.textcolor,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.textcolor,
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfacecardcolor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.bordercolor,
        ),
      ),
      child: child,
    );
  }

  Widget _resultLine(String title, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.textmutedcolor,
              fontSize: 12,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textcolor,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 44) / 2,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfacecardcolor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.bordercolor,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: AppColors.brandprimary,
              size: 24,
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textcolor,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textmutedcolor,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProbabilityBar extends StatelessWidget {
  final String title;
  final int count;
  final int total;
  final Color color;

  const _ProbabilityBar({
    required this.title,
    required this.count,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = total == 0 ? 0.0 : count / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textcolor,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              '$count customers',
              style: const TextStyle(
                color: AppColors.textmutedcolor,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: percentage,
            minHeight: 10,
            backgroundColor: AppColors.pagecolor,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _TargetingChartPainter extends CustomPainter {
  final List<double> probabilities;
  final double contactPercent;

  _TargetingChartPainter({
    required this.probabilities,
    required this.contactPercent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const left = 42.0;
    const right = 12.0;
    const top = 16.0;
    const bottom = 30.0;

    final chart = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );

    final sorted = [...probabilities]
      ..sort((a, b) => b.compareTo(a));

    final total = sorted.fold<double>(
      0,
      (sum, value) => sum + value,
    );

    final gridPaint = Paint()
      ..color = AppColors.bordercolor
      ..strokeWidth = 1;

    for (int i = 0; i <= 5; i++) {
      final y = chart.bottom - chart.height * i / 5;

      canvas.drawLine(
        Offset(chart.left, y),
        Offset(chart.right, y),
        gridPaint,
      );

      _drawText(
        canvas,
        '${i * 20}%',
        Offset(0, y - 7),
        size: 10,
      );
    }

    final axisPaint = Paint()
      ..color = AppColors.textmutedcolor
      ..strokeWidth = 1.2;

    canvas.drawLine(
      Offset(chart.left, chart.top),
      Offset(chart.left, chart.bottom),
      axisPaint,
    );

    canvas.drawLine(
      Offset(chart.left, chart.bottom),
      Offset(chart.right, chart.bottom),
      axisPaint,
    );

    for (int i = 0; i <= 5; i++) {
      final x = chart.left + chart.width * i / 5;

      _drawText(
        canvas,
        '${i * 20}%',
        Offset(x - 10, chart.bottom + 8),
        size: 10,
      );
    }

    final targetY = chart.bottom - chart.height * 0.6;

    canvas.drawLine(
      Offset(chart.left, targetY),
      Offset(chart.right, targetY),
      Paint()
        ..color = Colors.orange
        ..strokeWidth = 1.5,
    );

    if (sorted.isEmpty || total == 0) return;

    final path = Path();
    path.moveTo(chart.left, chart.bottom);

    double cumulative = 0;

    for (int i = 0; i < sorted.length; i++) {
      cumulative += sorted[i];

      final x = chart.left +
          chart.width * (i + 1) / sorted.length;

      final y = chart.bottom -
          chart.height * (cumulative / total);

      path.lineTo(x, y);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.brandprimary
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final top30X = chart.left + chart.width * 0.3;

    canvas.drawLine(
      Offset(top30X, chart.top),
      Offset(top30X, chart.bottom),
      Paint()
        ..color = Colors.orange.withOpacity(0.65)
        ..strokeWidth = 1,
    );

    _drawText(
      canvas,
      '30%',
      Offset(top30X - 10, chart.top - 13),
      size: 9,
    );

    final selectedX = chart.left +
        chart.width * contactPercent / 100;

    final count = contactPercent == 0
        ? 0
        : math.min(
            sorted.length,
            (sorted.length * contactPercent / 100).ceil(),
          );

    final captured = sorted
        .take(count)
        .fold<double>(0, (sum, value) => sum + value);

    final capturedRatio = captured / total;

    final selectedY = chart.bottom -
        chart.height * capturedRatio;

    canvas.drawLine(
      Offset(selectedX, chart.top),
      Offset(selectedX, chart.bottom),
      Paint()
        ..color = AppColors.brandprimary.withOpacity(0.45)
        ..strokeWidth = 1.5,
    );

    canvas.drawCircle(
      Offset(selectedX, selectedY),
      9,
      Paint()
        ..color = AppColors.brandprimary.withOpacity(0.15),
    );

    canvas.drawCircle(
      Offset(selectedX, selectedY),
      5,
      Paint()..color = AppColors.brandprimary,
    );
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset, {
    double size = 11,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: AppColors.textmutedcolor,
          fontSize: size,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    painter.layout();
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(
    covariant _TargetingChartPainter oldDelegate,
  ) {
    return oldDelegate.contactPercent != contactPercent ||
        oldDelegate.probabilities != probabilities;
  }
}

