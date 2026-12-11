 
import 'package:campaignwise_ai/core/AppColors.dart';
import 'package:flutter/material.dart';

class ResultSummary extends StatelessWidget {
  final Map<String, dynamic> responseData;

  const ResultSummary({
    super.key,
    required this.responseData,
  });

  @override
  Widget build(BuildContext context) {
    final summaryData = [
      {
        'title': 'Customers scored',
        'value': responseData['total_customers'].toString(),
      },
      {
        'title': 'Selected to contact',
        'value': responseData['selected_customers'].toString(),
      },
      {
        'title': 'Selected percentage',
        'value': '${responseData['selected_percentage']}%',
      },
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfacecardcolor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListView.builder(
        shrinkWrap: true,
        physics: NeverScrollableScrollPhysics(),
        itemCount: summaryData.length,
        itemBuilder: (context, index) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                summaryData[index]['title']!,
                style: TextStyle(
                  color: AppColors.textmutedcolor,
                  fontSize: 14,
                ),
              ),
              Text(
                summaryData[index]['value']!,
                style: TextStyle(
                  color: AppColors.textcolor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
