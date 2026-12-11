 
import 'dart:developer';
import 'dart:io';

import 'package:campaignwise_ai/core/AppColors.dart';
import 'package:campaignwise_ai/feature/upload/presentation/cubit/upload_cubit.dart';
import 'package:campaignwise_ai/feature/upload/presentation/cubit/uploadstate.dart';
import 'package:campaignwise_ai/feature/upload/presentation/widgets/sampledatapreview.dart';
import 'package:campaignwise_ai/mainnavbar.dart';
import 'package:csv/csv.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class Uploadscreen extends StatefulWidget {
  const Uploadscreen({super.key});

  @override
  State<Uploadscreen> createState() => _UploadscreenState();
}

class _UploadscreenState extends State<Uploadscreen> {
  String? filename;
  String? filePath;
  List<List<dynamic>>? csvRows;

  final List<String> requiredColumns = [
    "ID",
    "Year_Birth",
    "Income",
    "Kidhome",
    "Teenhome",
    "Recency",
  ];

  Future<void> pickfile() async {
    var result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result != null && result.isNotEmpty) {
      log("File path: ${result.single.path}");

      File file = File(result.single.path!);
      String csvData = await file.readAsString();

      final rows = csv.decode(csvData);

      if (rows.length < 2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("CSV file is empty")),
        );
        return;
      }

      final headers =
          rows[0].map((e) => e.toString().trim()).toList();

      List<String> missingColumns = [];

      for (String column in requiredColumns) {
        if (!headers.contains(column)) {
          missingColumns.add(column);
        }
      }

      if (missingColumns.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Missing columns: ${missingColumns.join(', ')}",
            ),
            backgroundColor: AppColors.errormain,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
        return;
      }

      setState(() {
        csvRows = rows;
        filename = result.single.name;
        filePath = result.single.path;
      });

      context.read<UploadCubit>().saveCsvData(rows);

      log("CSV Rows: $rows");
      log(filename!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
      backgroundColor: AppColors.pagecolor,
      body: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 20,
        ),
        child: BlocConsumer<UploadCubit, UploadState>(
          listener: (context, state) {
            if (state is UploadFailure) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.errorMessage),
                  backgroundColor: AppColors.errormain,
                ),
              );

              log(state.errorMessage.toString());
            }

            if (state is UploadSuccess) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text(
                    "File uploaded successfully",
                  ),
                  backgroundColor: AppColors.successmain,
                ),
              );

              log(state.responseData.toString());
            }
          },
          builder: (context, state) {
            return SingleChildScrollView(
              child: Column(
                spacing: 6,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Upload customer data",
                    style: TextStyle(
                      color: AppColors.textcolor,
                      fontWeight: FontWeight.w400,
                      fontSize: 24,
                    ),
                  ),

                  const Text(
                    "One row per customer, CSV format.",
                    style: TextStyle(
                      color: AppColors.textmutedcolor,
                      fontWeight: FontWeight.w400,
                      fontSize: 14,
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.only(
                      top: 16,
                      bottom: 16,
                    ),
                    child: DottedBorder(
                      options: RoundedRectDottedBorderOptions(
                        radius: const Radius.circular(12),
                        color: AppColors.borderdashedcolor,
                        strokeWidth: 1.5,
                        dashPattern: const [8, 4],
                      ),
                      child: Container(
                        height:
                            MediaQuery.of(context).size.height * 0.18,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AppColors.surfacecardcolor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 28,
                          ),
                          child: Column(
                            spacing: 12,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                filename ?? "Tap to choose a CSV file",
                                style: const TextStyle(
                                  color: AppColors.textcolor,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 17,
                                ),
                              ),

                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: pickfile,
                                  style: ElevatedButton.styleFrom(
                                    side: const BorderSide(
                                      color: AppColors.brandprimary,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(8),
                                    ),
                                    backgroundColor:
                                        AppColors.surfacecardcolor,
                                  ),
                                  child: const Text(
                                    "Choose file",
                                    style: TextStyle(
                                      color: AppColors.brandprimary,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  Text(
                    "Required columns: ${requiredColumns.join(', ')}",
                    style: const TextStyle(
                      color: AppColors.textmutedcolor,
                      fontWeight: FontWeight.w400,
                      fontSize: 12,
                    ),
                  ),

                  const SizedBox(height: 5),

                  if (csvRows != null)
                    Text(
                      "Total customers: ${csvRows!.length - 1}",
                      style: const TextStyle(
                        color: AppColors.textcolor,
                        fontSize: 14,
                      ),
                    ),

                  if (csvRows != null && csvRows!.length > 1)
                    SampleDataPreview(csvRows: csvRows!),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: filePath == null
                          ? null
                          : () {
                              log("Run button clicked");
                              log("File path: $filePath");

                              context
                                  .read<UploadCubit>()
                                  .uploadfile(filePath!);

                              MainScreen.of(context)?.changeTab(1);
                            },
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        backgroundColor: AppColors.brandprimary,
                      ),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14.5),
                        child: Text(
                          "Run predictions",
                          style: TextStyle(
                            color: AppColors.surfacecardcolor,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
