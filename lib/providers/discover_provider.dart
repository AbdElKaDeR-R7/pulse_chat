import 'package:flutter/foundation.dart';
import '../models/dictionary_entry_model.dart';
import '../models/quote_model.dart';
import '../services/external_api_service.dart';

enum LoadState { idle, loading, loaded, empty, error }

class DiscoverProvider extends ChangeNotifier {
  final ExternalApiService _apiService;

  DiscoverProvider({ExternalApiService? apiService})
      : _apiService = apiService ?? ExternalApiService();

  LoadState _quotesState = LoadState.idle;
  List<QuoteItem> _quotes = [];
  String? _quotesError;

  LoadState _dictState = LoadState.idle;
  DictionaryEntry? _dictEntry;
  String? _dictError;
  String _lastQuery = '';

  LoadState get quotesState => _quotesState;
  List<QuoteItem> get quotes => _quotes;
  String? get quotesError => _quotesError;

  LoadState get dictState => _dictState;
  DictionaryEntry? get dictEntry => _dictEntry;
  String? get dictError => _dictError;
  String get lastQuery => _lastQuery;

  Future<void> loadQuotes({bool force = false}) async {
    if (!force && _quotesState == LoadState.loaded) return;
    _quotesState = LoadState.loading;
    _quotesError = null;
    notifyListeners();

    try {
      final result = await _apiService.fetchQuotes(limit: 18);
      if (result.isEmpty) {
        _quotes = [];
        _quotesState = LoadState.empty;
      } else {
        _quotes = result;
        _quotesState = LoadState.loaded;
      }
    } on ApiException catch (e) {
      _quotesError = e.message;
      _quotesState = LoadState.error;
    } catch (_) {
      _quotesError = 'Failed to fetch live quotes. Please retry.';
      _quotesState = LoadState.error;
    }
    notifyListeners();
  }

  Future<void> searchWord(String query) async {
    final clean = query.trim();
    _lastQuery = clean;
    if (clean.isEmpty) {
      _dictEntry = null;
      _dictError = null;
      _dictState = LoadState.idle;
      notifyListeners();
      return;
    }

    _dictState = LoadState.loading;
    _dictError = null;
    notifyListeners();

    try {
      final entry = await _apiService.lookupWord(clean);
      if (entry == null) {
        _dictEntry = null;
        _dictState = LoadState.empty;
      } else {
        _dictEntry = entry;
        _dictState = LoadState.loaded;
      }
    } on ApiException catch (e) {
      _dictError = e.message;
      _dictState = LoadState.error;
    } catch (_) {
      _dictError = 'Unable to look up "$clean". Please retry.';
      _dictState = LoadState.error;
    }
    notifyListeners();
  }
}
