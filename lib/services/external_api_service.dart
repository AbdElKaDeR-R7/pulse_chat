import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/dictionary_entry_model.dart';
import '../models/quote_model.dart';

class ApiException implements Exception {
  final String message;
  final bool isTimeout;

  const ApiException(this.message, {this.isTimeout = false});

  @override
  String toString() => message;
}

class ExternalApiService {
  static const Duration _timeout = Duration(seconds: 10);
  final http.Client _client;

  ExternalApiService({http.Client? client}) : _client = client ?? http.Client();

  /// Fetches live quotes/icebreakers from DummyJSON (CORS-enabled, no API key).
  Future<List<QuoteItem>> fetchQuotes({int limit = 20}) async {
    final uri = Uri.parse('https://dummyjson.com/quotes?limit=$limit');
    try {
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rawList = decoded['quotes'];
        if (rawList is! List) return const [];
        return rawList
            .whereType<Map<String, dynamic>>()
            .map(QuoteItem.fromJson)
            .toList();
      }
      throw ApiException(
        'Server returned status ${response.statusCode}. Please try again.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Request timed out. Check your internet connection and retry.',
        isTimeout: true,
      );
    } on http.ClientException {
      throw const ApiException(
        'Network error — you appear to be offline or the host is unreachable.',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Could not load quotes: $e');
    }
  }

  /// Looks up a word using the Free Dictionary API (CORS-enabled, no API key).
  Future<DictionaryEntry?> lookupWord(String rawWord) async {
    final word = rawWord.trim().toLowerCase();
    if (word.isEmpty) return null;

    final uri = Uri.parse(
      'https://api.dictionaryapi.dev/api/v2/entries/en/${Uri.encodeComponent(word)}',
    );
    try {
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List && decoded.isNotEmpty) {
          return DictionaryEntry.fromJson(
            decoded.first as Map<String, dynamic>,
          );
        }
        return null;
      }
      if (response.statusCode == 404) {
        return null; // Empty state: no entry found for this word
      }
      throw ApiException(
        'Dictionary API returned status ${response.statusCode}.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Dictionary lookup timed out. Please retry.',
        isTimeout: true,
      );
    } on http.ClientException {
      throw const ApiException(
        'Network error — unable to reach the Dictionary API.',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Unexpected error while searching "$word".');
    }
  }
}
