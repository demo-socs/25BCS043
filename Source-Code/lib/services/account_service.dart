import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Account {
  const Account({
    required this.email,
    required this.displayName,
    required this.passwordHash,
    required this.salt,
    required this.iterations,
  });

  final String email;
  final String displayName;
  final String passwordHash;
  final String salt;
  final int iterations;

  factory Account.fromJson(Map<String, dynamic> json) {
    return Account(
      email: json['email'] as String,
      displayName: json['displayName'] as String,
      passwordHash: json['passwordHash'] as String,
      salt: json['salt'] as String,
      iterations: json['iterations'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
        'email': email,
        'displayName': displayName,
        'passwordHash': passwordHash,
        'salt': salt,
        'iterations': iterations,
      };
}

class AccountException implements Exception {
  const AccountException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AccountService {
  AccountService._();

  static final AccountService instance = AccountService._();

  static const _accountsKey = 'calendarcraft_accounts_v1';
  static const _currentAccountKey = 'calendarcraft_current_account_v1';
  static const _iterations = 100000;

  Future<Account?> currentAccount() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_currentAccountKey);
    if (email == null) return null;
    final accounts = await _accounts(prefs);
    for (final account in accounts) {
      if (account.email == email) return account;
    }
    return null;
  }

  Future<Account> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedName = displayName.trim();
    _validateEmail(normalizedEmail);
    _validatePassword(password);
    if (normalizedName.isEmpty) {
      throw const AccountException('Enter your name.');
    }

    final prefs = await SharedPreferences.getInstance();
    final accounts = await _accounts(prefs);
    if (accounts.any((account) => account.email == normalizedEmail)) {
      throw const AccountException('An account with this email already exists.');
    }

    final salt = _randomSalt();
    final account = Account(
      email: normalizedEmail,
      displayName: normalizedName,
      passwordHash: _hashPassword(password, salt, _iterations),
      salt: salt,
      iterations: _iterations,
    );
    accounts.add(account);
    await _saveAccounts(prefs, accounts);
    await prefs.setString(_currentAccountKey, normalizedEmail);
    return account;
  }

  Future<Account> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    _validateEmail(normalizedEmail);
    final prefs = await SharedPreferences.getInstance();
    final accounts = await _accounts(prefs);
    Account? account;
    for (final item in accounts) {
      if (item.email == normalizedEmail) {
        account = item;
        break;
      }
    }
    if (account == null ||
        account.passwordHash !=
            _hashPassword(password, account.salt, account.iterations)) {
      throw const AccountException('Email or password is incorrect.');
    }
    await prefs.setString(_currentAccountKey, normalizedEmail);
    return account;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentAccountKey);
  }

  Future<Account> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _validatePassword(newPassword);
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_currentAccountKey);
    if (email == null) {
      throw const AccountException('Sign in before changing your password.');
    }
    final accounts = await _accounts(prefs);
    final index = accounts.indexWhere((account) => account.email == email);
    if (index < 0) {
      throw const AccountException('The signed-in account could not be found.');
    }
    final account = accounts[index];
    if (account.passwordHash !=
        _hashPassword(currentPassword, account.salt, account.iterations)) {
      throw const AccountException('Current password is incorrect.');
    }

    final salt = _randomSalt();
    final updated = Account(
      email: account.email,
      displayName: account.displayName,
      passwordHash: _hashPassword(newPassword, salt, _iterations),
      salt: salt,
      iterations: _iterations,
    );
    accounts[index] = updated;
    await _saveAccounts(prefs, accounts);
    return updated;
  }

  Future<void> deleteCurrentAccount() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_currentAccountKey);
    if (email == null) {
      throw const AccountException('Sign in before deleting your account.');
    }
    final accounts = await _accounts(prefs);
    accounts.removeWhere((account) => account.email == email);
    await _saveAccounts(prefs, accounts);
    await prefs.remove(_currentAccountKey);
  }

  Future<List<Account>> _accounts(SharedPreferences prefs) async {
    final encoded = prefs.getString(_accountsKey);
    if (encoded == null) return [];
    final decoded = jsonDecode(encoded) as List<dynamic>;
    return decoded
        .map((item) => Account.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> _saveAccounts(
    SharedPreferences prefs,
    List<Account> accounts,
  ) async {
    final encoded = jsonEncode(accounts.map((account) => account.toJson()).toList());
    await prefs.setString(_accountsKey, encoded);
  }

  void _validateEmail(String email) {
    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailPattern.hasMatch(email)) {
      throw const AccountException('Enter a valid email address.');
    }
  }

  void _validatePassword(String password) {
    if (password.length < 8 ||
        !password.contains(RegExp(r'[A-Z]')) ||
        !password.contains(RegExp(r'[a-z]')) ||
        !password.contains(RegExp(r'[0-9]'))) {
      throw const AccountException(
        'Use 8+ characters with uppercase, lowercase, and a number.',
      );
    }
  }

  String _randomSalt() {
    final random = Random.secure();
    return base64Url.encode(
      List<int>.generate(16, (_) => random.nextInt(256)),
    );
  }

  String _hashPassword(String password, String salt, int iterations) {
    final passwordBytes = utf8.encode(password);
    final saltBytes = base64Url.decode(salt);
    final block = <int>[...saltBytes, 0, 0, 0, 1];
    var result = _hmac(passwordBytes, block);
    var accumulator = List<int>.from(result);

    for (var index = 1; index < iterations; index++) {
      result = _hmac(passwordBytes, result);
      for (var byte = 0; byte < accumulator.length; byte++) {
        accumulator[byte] ^= result[byte];
      }
    }
    return base64Url.encode(accumulator);
  }

  List<int> _hmac(List<int> key, List<int> data) {
    return Hmac(sha256, key).convert(data).bytes;
  }
}
