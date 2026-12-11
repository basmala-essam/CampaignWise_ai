 abstract class UploadState {
}
class UploadSuccess extends UploadState {
  final Map<String, dynamic> responseData;

  UploadSuccess({required this.responseData});
}
class UploadFailure extends UploadState {
  final String errorMessage;

  UploadFailure({required this.errorMessage});
}
class UploadInitial extends UploadState {}

class UploadLoading extends UploadState {}