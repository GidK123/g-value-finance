import 'dart:convert';

import 'package:crypto/crypto.dart';

String normalizeMemberId(String value) => value.trim().toUpperCase();

bool isValidMemberId(String value) =>
    RegExp(r'^[A-Z0-9][A-Z0-9-]{2,63}$').hasMatch(normalizeMemberId(value));

String memberIdMappingKey(String value) =>
    sha256.convert(utf8.encode(value)).toString();
