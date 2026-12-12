import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../repositories/hive_transaction_repository.dart';
import '../repositories/transaction_repository.dart';

class SecureHiveInitializer {
  static const _boxName = 'mpesa_transactions';
  static const _keyName = 'mizani_hive_key';

  static Future<TransactionRepository> open({
    FlutterSecureStorage secureStorage = const FlutterSecureStorage(),
  }) async {
    await Hive.initFlutter();
    final key = await _readOrCreateKey(secureStorage);
    final box = await Hive.openBox<String>(
      _boxName,
      encryptionCipher: HiveAesCipher(key),
    );
    return HiveTransactionRepository(box);
  }

  static Future<List<int>> _readOrCreateKey(
    FlutterSecureStorage secureStorage,
  ) async {
    final storedKey = await secureStorage.read(key: _keyName);
    if (storedKey != null) {
      final key = base64Decode(storedKey);
      if (key.length != 32) {
        throw const FormatException('The local encryption key is invalid.');
      }
      return key;
    }

    final random = Random.secure();
    final key = List<int>.generate(32, (_) => random.nextInt(256));
    await secureStorage.write(key: _keyName, value: base64Encode(key));
    return key;
  }
}
