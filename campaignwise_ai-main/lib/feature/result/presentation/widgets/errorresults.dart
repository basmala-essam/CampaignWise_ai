
import 'package:campaignwise_ai/core/AppColors.dart';
import 'package:flutter/material.dart';

class ErrorResults extends StatelessWidget {
  const ErrorResults({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfacecardcolor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Column(
        children: [
          Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 36,
          ),
          SizedBox(height: 12),
          Text(
            "We couldn't score your customers",
            style: TextStyle(
              color: AppColors.textcolor,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          Text(
            'Something went wrong on our side. Your file is safe and nothing was lost. Try again, and if the problem continues, contact support.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textmutedcolor,
              fontSize: 12,
            ),
          ),
          SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {},
              child: Text('Try again'),
            ),
          ),
          SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {},
              child: Text('Back to upload'),
            ),
          ),
        ],
      ),
    );
  }
}

