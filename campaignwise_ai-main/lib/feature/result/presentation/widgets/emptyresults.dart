
import 'package:campaignwise_ai/core/AppColors.dart';
import 'package:flutter/material.dart';

class EmptyResults extends StatelessWidget {
  const EmptyResults({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfacecardcolor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.brandtint,
            child: Text(
              '0',
              style: TextStyle(
                color: AppColors.brandprimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SizedBox(height: 12),
          Text(
            'No customers match these filters',
            style: TextStyle(
              color: AppColors.textcolor,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          SizedBox(height: 8),
          Text('Try lowering the minimum probability or increasing the percentage of customers to include more results.'

            , textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textmutedcolor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
