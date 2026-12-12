bool isValidLoginIdentifier(String value) {
  final text = value.trim();
  final isGhanaPhone = RegExp(r'^(?:0\d{9}|\+?233\d{9})$').hasMatch(text);
  final isMemberId = RegExp(r'^[A-Za-z0-9][A-Za-z0-9-]{2,63}$').hasMatch(text);
  return isGhanaPhone || isMemberId;
}
