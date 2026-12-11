 
import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:cross_file/cross_file.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import 'package:campaignwise_ai/core/AppColors.dart';

class ResultFilters extends StatefulWidget {
  final List<dynamic> results;
  final List<dynamic> selectedResults;
  final Function(List<dynamic>) onFilterChanged;

  const ResultFilters({
    super.key,
    required this.results,
    required this.onFilterChanged,
    required this.selectedResults,
  });

  @override
  State<ResultFilters> createState() => _ResultFiltersState();
}

class _ResultFiltersState extends State<ResultFilters> {
  double selectedPercentage = 30.0;
  double minimumProbability = 60.0;

  late TextEditingController probabilityController;

  @override
  void initState() {
    super.initState();

    probabilityController = TextEditingController(text: '60');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      applyFilters();
    });
  }

  @override
  void dispose() {
    probabilityController.dispose();
    super.dispose();
  }

  void applyFilters() {
    List<dynamic> filteredResults = widget.results.where((customer) {
      final probability =
          (customer['probability'] as num).toDouble();

      return probability >= minimumProbability / 100;
    }).toList();

    filteredResults.sort((a, b) {
      return (b['probability'] as num)
          .compareTo(a['probability'] as num);
    });

    int count =
        (filteredResults.length * selectedPercentage / 100).ceil();

    List<dynamic> selectedResults =
        filteredResults.take(count).toList();

    widget.onFilterChanged(selectedResults);
  }

  Future<void> exportResults() async {
    if (widget.selectedResults.isEmpty) {
      return;
    }

    List<List<dynamic>> rows = [
      [
        'Rank',
        'Customer ID',
        'Probability',
        'Raises Probability',
        'Lowers Probability',
      ],
    ];

    for (var customer in widget.selectedResults) {
      final raises = customer['raises_probability'];
      final lowers = customer['lowers_probability'];

      rows.add([
        customer['rank'],
        customer['customer_id'],
        '${((customer['probability'] as num) * 100).toStringAsFixed(2)}%',
        raises is List ? raises.join(', ') : raises.toString(),
        lowers is List ? lowers.join(', ') : lowers.toString(),
      ]);
    }

    try {
      String csvData = Csv().encode(rows);

      final file = XFile.fromData(
        Uint8List.fromList(utf8.encode('\uFEFF$csvData')),
        mimeType: 'text/csv',
        name: 'campaign_results.csv',
      );

      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          subject: 'CampaignWise AI Results',
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfacecardcolor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filters',
            style: TextStyle(
              color: AppColors.textcolor,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),

          SizedBox(height: 16),

          Text('Top % of customers'),

          Slider(
            value: selectedPercentage,
            min: 1,
            max: 100,
            activeColor: AppColors.brandprimary,
            onChanged: (value) {
              setState(() {
                selectedPercentage = value;
              });

              applyFilters();
            },
          ),

          Text(
            'Showing top ${selectedPercentage.round()}%',
            style: TextStyle(
              color: AppColors.textmutedcolor,
              fontSize: 12,
            ),
          ),

          SizedBox(height: 20),

          Text('Minimum probability'),

          SizedBox(height: 8),

          SizedBox(
            width: 110,
            height: 45,
            child: TextField(
              controller: probabilityController,
              keyboardType: TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                suffixText: '%',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              onChanged: (value) {
                final newValue = double.tryParse(value);

                if (newValue != null &&
                    newValue >= 0 &&
                    newValue <= 100) {
                  minimumProbability = newValue;
                  applyFilters();
                }
              },
            ),
          ),

          SizedBox(height: 16),

          Text(
            'Selected customers: ${widget.selectedResults.length}',
            style: TextStyle(
              color: AppColors.textmutedcolor,
              fontSize: 13,
            ),
          ),

          SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: widget.selectedResults.isEmpty
                  ? null
                  : exportResults,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandprimary,
                foregroundColor: Colors.white,
                textStyle: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text('Export as CSV'),
            ),
          ),
        ],
      ),
    );
  }
}
