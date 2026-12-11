 
import 'package:campaignwise_ai/core/AppColors.dart';
import 'package:flutter/material.dart';

class CustomerResults extends StatelessWidget {
  final List<dynamic> customers;
  final ValueChanged<dynamic>? onCustomerTap;

  const CustomerResults({
    super.key,
    required this.customers,
    this.onCustomerTap,
  });

  @override
  Widget build(BuildContext context) {
    if (customers.isEmpty) {
      return Center(
        child: Text(
          'No customers match the selected filters.',
          style: TextStyle(
            color: AppColors.textmutedcolor,
            fontSize: 14,
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12),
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
          Text(
            'Selected Customers',
            style: TextStyle(
              color: AppColors.textcolor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          SizedBox(height: 12),

          ...customers.map((customer) {
            final probability =
                (customer['probability'] as num).toDouble() * 100;

            return Container(
              margin: EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onCustomerTap == null
                      ? null
                      : () => onCustomerTap!(customer),

                  child: Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.pagecolor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Customer #${customer['customer_id']}',
                              style: TextStyle(
                                color: AppColors.textcolor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),

                            SizedBox(height: 4),

                            Text(
                              'Rank: ${customer['rank']}',
                              style: TextStyle(
                                color: AppColors.textmutedcolor,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),

                        Text(
                          '${probability.toStringAsFixed(1)}%',
                          style: TextStyle(
                            color: AppColors.brandprimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
