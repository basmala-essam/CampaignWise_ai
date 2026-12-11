import 'package:campaignwise_ai/core/AppColors.dart';
import 'package:campaignwise_ai/feature/result/presentation/widgets/customerresults.dart';
import 'package:campaignwise_ai/feature/result/presentation/widgets/emptyresults.dart';
import 'package:campaignwise_ai/feature/result/presentation/widgets/errorresults.dart';
import 'package:campaignwise_ai/feature/result/presentation/widgets/resultfilters.dart';
import 'package:campaignwise_ai/feature/result/presentation/widgets/resultsummary.dart';
import 'package:campaignwise_ai/feature/upload/presentation/cubit/upload_cubit.dart';
import 'package:campaignwise_ai/feature/upload/presentation/cubit/uploadstate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ResultScreen extends StatefulWidget {
  final ValueChanged<dynamic>? onCustomerSelected;
  const ResultScreen({super.key, this.onCustomerSelected});
  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  List<dynamic> selectedResults = [];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: AppColors.pagecolor,
        appBar: AppBar(
          backgroundColor: AppColors.surfacecardcolor,
          title: Text(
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
            // Initial state
            if (state is UploadInitial) {
              return Center(child: Text("Upload a CSV file first"));
            }

            // Loading state
            if (state is UploadLoading) {
              return Center(child: CircularProgressIndicator());
            }

            // Error state
            if (state is UploadFailure) {
              return ErrorResults();
            }

            // Success state
            if (state is UploadSuccess) {
              return SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Screen title
                      Row(
                        children: [
                          Text(
                            "Prediction results",
                            style: TextStyle(
                              color: AppColors.textcolor,
                              fontWeight: FontWeight.w400,
                              fontSize: 24,
                            ),
                          ),

                          SizedBox(width: 8),

                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.brandtint,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              "Sample data",
                              style: TextStyle(
                                color: AppColors.brandprimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: 6),

                      // Screen subtitle
                      Text(
                        "Customers ranked by probability of responding to the campaign.",
                        style: TextStyle(
                          color: AppColors.textmutedcolor,
                          fontWeight: FontWeight.w400,
                          fontSize: 14,
                        ),
                      ),

                      SizedBox(height: 16),

                      // Result summary
                      ResultSummary(responseData: state.responseData),

                      SizedBox(height: 12),

                      // Filters
                      ResultFilters(
                        results: state.responseData['results'] ?? [],
                        selectedResults: selectedResults,
                        onFilterChanged: (results) {
                          setState(() {
                            selectedResults = results;
                          });
                        },
                      ),

                      SizedBox(height: 12),

                      // Customer results or empty state
                      if (selectedResults.isEmpty)
                        EmptyResults()
                      else
                        CustomerResults(
                          customers: selectedResults,
                          onCustomerTap: widget.onCustomerSelected,
                        ),
                      SizedBox(height: 12),
                    ],
                  ),
                ),
              );
            }

            return Container();
          },
        ),
      ),
    );
  }
}
