 
import 'dart:developer';

import 'package:campaignwise_ai/feature/upload/data/remotedata.dart';
import 'package:campaignwise_ai/feature/upload/presentation/cubit/uploadstate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UploadCubit extends Cubit<UploadState> {
  final UploadRemoteData uploadRemoteData = UploadRemoteData();

  UploadCubit() : super(UploadInitial());

  List<String> csvHeaders = [];
  List<Map<String, dynamic>> originalCustomers = [];

  void saveCsvData(List<List<dynamic>> rows) {
    if (rows.isEmpty) return;

    csvHeaders = rows.first.map((e) => e.toString().trim()).toList();

    originalCustomers = rows.skip(1).map((row) {
      final customer = <String, dynamic>{};

      for (int i = 0; i < csvHeaders.length; i++) {
        customer[csvHeaders[i]] =
            i < row.length ? row[i] : null;
      }

      return customer;
    }).toList();
  }

  Map<String, dynamic>? getCustomerById(dynamic id) {
    if (id == null) return null;

    for (final customer in originalCustomers) {
      if (customer['ID'].toString().trim() ==
          id.toString().trim()) {
        return customer;
      }
    }

    return null;
  }

  Future<void> uploadfile(String filepath) async {
    emit(UploadLoading());

    try {
      final result = await uploadRemoteData.uploadFile(filepath);
      emit(UploadSuccess(responseData: result));
    } catch (e, stackTrace) {
      log("UPLOAD ERROR: $e");
      log("STACK TRACE: $stackTrace");

      emit(UploadFailure(errorMessage: e.toString()));
    }
  }
}
