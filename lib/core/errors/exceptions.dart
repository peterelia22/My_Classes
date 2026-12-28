class CustomException implements Exception {
  final String message;
  final bool isNetworkError;

  CustomException({required this.message, this.isNetworkError = false});
  @override
  String toString() {
    return message;
  }
}
