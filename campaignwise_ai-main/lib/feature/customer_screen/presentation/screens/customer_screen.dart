 
import 'package:campaignwise_ai/core/AppColors.dart';
import 'package:flutter/material.dart';

class CustomerScreen extends StatelessWidget {
  final Map<String, dynamic>? customer;
  final VoidCallback? onBackToResults;

  const CustomerScreen({
    super.key,
    this.customer,
    this.onBackToResults,
  });

  @override
  Widget build(BuildContext context) {
    if (customer == null) {
      return Scaffold(
        backgroundColor: AppColors.pagecolor,
        body: const Center(
          child: Text('Select a customer from Results first.'),
        ),
      );
    }

    final probabilityValue = customer!['probability'];
    final probability = probabilityValue is num
        ? (probabilityValue.toDouble() * 100).clamp(0.0, 100.0)
        : 0.0;

    final customerId =
        customer!['customer_id']?.toString() ?? 'Unknown';

    final rank = customer!['rank']?.toString() ?? '-';

    final raises =
        customer!['raises_probability']?.toString() ?? '';

    final lowers =
        customer!['lowers_probability']?.toString() ?? '';

    final positiveFactors = _getFactors(raises);
    final negativeFactors = _getFactors(lowers);

    final otherDetails = customer!.entries.where((entry) {
      const excludedKeys = {
        'customer_id',
        'rank',
        'probability',
        'raises_probability',
        'lowers_probability',
      };

      return !excludedKeys.contains(entry.key) &&
          entry.value != null &&
          entry.value.toString().trim().isNotEmpty;
    }).toList();

    final mainReason = positiveFactors.isNotEmpty
        ? positiveFactors.first
        : 'No specific reason is available for this customer.';

    return Scaffold(
      backgroundColor: AppColors.pagecolor,

      appBar: AppBar(
        backgroundColor: AppColors.surfacecardcolor,
        foregroundColor: AppColors.textcolor,
        elevation: 0,
        title: const Text(
          'Customer Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Customer Header
            Text(
              'CampaignWise AI',
              style: TextStyle(
                color: AppColors.brandprimary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Customer $customerId',
              style: TextStyle(
                color: AppColors.textcolor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            // Probability Card
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Why this customer is ranked high',
                    style: TextStyle(
                      color: AppColors.textcolor,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'A simple explanation of this customer’s response prediction.',
                    style: TextStyle(
                      color: AppColors.textmutedcolor,
                      fontSize: 13,
                    ),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'Response probability',
                    style: TextStyle(
                      color: AppColors.textmutedcolor,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    '${probability.toStringAsFixed(0)}%',
                    style: TextStyle(
                      color: AppColors.brandprimary,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: probability / 100,
                      minHeight: 12,
                      backgroundColor: AppColors.neutraltrack,
                      color: AppColors.brandprimary,
                    ),
                  ),

                  const SizedBox(height: 14),

                  Text(
                    'This customer has an estimated '
                    '${probability.toStringAsFixed(0)}% chance of responding.',
                    style: TextStyle(
                      color: AppColors.textcolor,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 18),

                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.brandtint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          color: AppColors.brandprimary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'The biggest positive reason: $mainReason',
                            style: TextStyle(
                              color: AppColors.textcolor,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Rank: #$rank',
                    style: TextStyle(
                      color: AppColors.textmutedcolor,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Factors
            _buildFactorsCard(
              title: 'Factors increasing probability',
              content: raises,
              color: AppColors.successmain,
              background: AppColors.successbg,
              icon: Icons.trending_up,
            ),

            const SizedBox(height: 14),

            _buildFactorsCard(
              title: 'Factors decreasing probability',
              content: lowers,
              color: AppColors.errormain,
              background: AppColors.errorbg,
              icon: Icons.trending_down,
            ),

            const SizedBox(height: 10),

            Text(
              'Longer bars indicate a larger effect. '
              'Blue represents an increase in probability.',
              style: TextStyle(
                color: AppColors.textmutedcolor,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 20),

            // Customer Details
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Customer details',
                    style: TextStyle(
                      color: AppColors.textcolor,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 16),

                  _detailRow('Customer ID', customerId),
                  _detailRow('Rank', '#$rank'),

                  if (otherDetails.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Additional customer information is not '
                        'included in the prediction response.',
                        style: TextStyle(
                          color: AppColors.textmutedcolor,
                          fontSize: 13,
                        ),
                      ),
                    )
                  else
                    ...otherDetails.map(
                      (entry) => _detailRow(
                        _formatLabel(entry.key),
                        entry.value.toString(),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            Text(
              'Probabilities are estimates based on past campaigns, '
              'not guarantees.',
              style: TextStyle(
                color: AppColors.textmutedcolor,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 24),

            // Back Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onBackToResults,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Back to results'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandprimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  List<String> _getFactors(String content) {
    return content
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  String _formatLabel(String value) {
    return value
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) =>
            word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfacecardcolor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.bordercolor),
      ),
      child: child,
    );
  }

  Widget _detailRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: AppColors.textmutedcolor,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: AppColors.textcolor,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFactorsCard({
    required String title,
    required String content,
    required Color color,
    required Color background,
    required IconData icon,
  }) {
    final factors = _getFactors(content);

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          if (factors.isEmpty)
            Text(
              'No factors available.',
              style: TextStyle(
                color: AppColors.textmutedcolor,
                fontSize: 13,
              ),
            )
          else
            ...factors.map(
              (factor) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.circle, size: 7, color: color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        factor,
                        style: TextStyle(
                          color: AppColors.textcolor,
                          fontSize: 14,
                        ),
                      ),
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
