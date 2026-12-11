import 'package:campaignwise_ai/core/AppColors.dart';
import 'package:flutter/material.dart';

class SampleDataPreview extends StatefulWidget {
  final List<List<dynamic>> csvRows;

  const SampleDataPreview({Key? key, required this.csvRows}) : super(key: key);
  @override
  State<SampleDataPreview> createState() => _SampleDataPreviewState();
}

class _SampleDataPreviewState extends State<SampleDataPreview> {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 230,
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: widget.csvRows.length - 1 < 3
            ? widget.csvRows.length - 1
            : 3,
        scrollDirection: Axis.horizontal,
        itemBuilder: ((context, index) {
          return Container(
            width: 358,
            margin: EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: AppColors.surfacecardcolor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.bordercolor, width: 1.5),
            ),
            padding: EdgeInsets.all(12),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        "File preview",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 17,
                        ),
                      ),
                      Container(
                        margin: EdgeInsets.only(left: 8),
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

                  ...List.generate(widget.csvRows[index + 1].length, (i) {
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(widget.csvRows[0][i].toString()),
                          Text(widget.csvRows[index + 1][i].toString()),
                        ],
                      ),
                    );
                  }),
                  Text(
                    "Showing ${index + 1} of 3 sample rows ",
                    style: TextStyle(
                      color: AppColors.textmutedcolor,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
