import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class PlaceSuggestion {
  final String placeId;
  final String text;
  const PlaceSuggestion(this.placeId, this.text);
}

class PlaceDetails {
  final double latitude;
  final double longitude;
  final String address;
  const PlaceDetails(this.latitude, this.longitude, this.address);
}

/// Google Places API (New) over REST. Reuses the platform Maps key (android/secrets.properties, ios/Flutter/Secrets.xcconfig),
/// read through a native channel together with the package/bundle headers its app restriction needs.
/// That key must have "Places API (New)" allowed in its API restrictions. Without a key [available] is false
/// and callers just skip suggestions.
class PlacesService {
  static const _base = 'https://places.googleapis.com/v1';
  static final _rng = Random.secure();

  static const _channel = MethodChannel('pl.sportmatch/keys');
  String _key = '';
  Map<String, String> _extra = const {};
  bool _loaded = false;

  bool get available => !_loaded || _key.isNotEmpty;

  Future<void> _ensureKey() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final r = await _channel.invokeMapMethod<String, dynamic>('get');
      _key = (r?['key'] as String?) ?? '';
      _extra = Map<String, String>.from(r?['headers'] as Map? ?? const {});
    } catch (e) {
      debugPrint('Places: key channel failed: $e');
      _key = '';
    }
  }

  Map<String, String> get _headers => {'X-Goog-Api-Key': _key, ..._extra};

  /// One token per typing session (autocomplete calls + the final details call) so billing is per session.
  static String newSession() => List.generate(32, (_) => _rng.nextInt(16).toRadixString(16)).join();

  Future<List<PlaceSuggestion>> autocomplete(String input, String session) async {
    await _ensureKey();
    if (_key.isEmpty) {
      debugPrint('Places: no key from native side');
      return const [];
    }
    try {
      final res = await http
          .post(
            Uri.parse('$_base/places:autocomplete'),
            headers: {'Content-Type': 'application/json', ..._headers},
            body: jsonEncode({
              'input': input,
              'sessionToken': session,
              'includedRegionCodes': ['pl'],
              'languageCode': 'pl',
              'locationRestriction': {
                'rectangle': {
                  'low': {'latitude': 49.95, 'longitude': 19.78},
                  'high': {'latitude': 50.15, 'longitude': 20.15},
                },
              },
            }),
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) {
        debugPrint('Places autocomplete ${res.statusCode}: ${res.body}');
        return const [];
      }
      final suggestions = (jsonDecode(res.body)['suggestions'] as List?) ?? const [];
      return [
        for (final s in suggestions.take(5))
          if (s['placePrediction'] != null)
            PlaceSuggestion(s['placePrediction']['placeId'] as String, s['placePrediction']['text']['text'] as String),
      ];
    } catch (e) {
      debugPrint('Places autocomplete error: $e');
      return const []; // suggestions are a convenience; never break the form
    }
  }

  Future<PlaceDetails?> details(String placeId, String session) async {
    await _ensureKey();
    if (_key.isEmpty) return null;
    try {
      final res = await http.get(
        Uri.parse('$_base/places/$placeId?languageCode=pl&sessionToken=$session'),
        headers: {..._headers, 'X-Goog-FieldMask': 'location,formattedAddress'},
      ).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) {
        debugPrint('Places details ${res.statusCode}: ${res.body}');
        return null;
      }
      final j = jsonDecode(res.body);
      return PlaceDetails(
        (j['location']['latitude'] as num).toDouble(),
        (j['location']['longitude'] as num).toDouble(),
        j['formattedAddress'] as String? ?? '',
      );
    } catch (_) {
      return null;
    }
  }
}
