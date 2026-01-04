import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youmusics/models/media_items.dart';
import 'package:http/http.dart' as http;
import 'package:youmusics/services/persistence_service.dart';

/// Recursively searches for the first non-empty list of Maps.
List<dynamic>? _recursiveFindList(dynamic data) {
  // If the data is a list, check if it's a non-empty list of maps.
  if (data is List) {
    if (data.isNotEmpty && data.every((item) => item is Map)) {
      // Optional: Check if the first item has a key like 'id' or 'title'
      final first = data.first;
      if (first.containsKey('id') || first.containsKey('title')) {
        return data;
      }
    }
  }

  // If the data is a map, iterate through its values and search recursively.
  if (data is Map) {
    // 1. Check priority keys first to speed up the search.
    for (final key in [
      'list',
      'songs',
      'data',
      'items',
      'payload',
      'top_songs',
      'results',
      'episodes', // Added for Podcasts/Shows
    ]) {
      if (data.containsKey(key)) {
        final result = _recursiveFindList(data[key]);
        if (result != null) {
          return result;
        }
      }
    }

    // 2. If not found in priority keys, search all other keys.
    for (final value in data.values) {
      final result = _recursiveFindList(value);
      if (result != null) {
        return result;
      }
    }
  }

  // If the data is a list (that didn't meet the criteria), iterate and search.
  if (data is List) {
    for (final item in data) {
      final result = _recursiveFindList(item);
      if (result != null) {
        return result;
      }
    }
  }

  // Return null if no valid list is found.
  return null;
}

/// A more robust parser that intelligently finds a list of items from a complex, nested API response.
List<JioSaavnItem> _smartParseList(dynamic response, {String sourceName = ''}) {
  if (response == null) {
    return [];
  }

  List<dynamic>? rawList;

  if (kDebugMode) {
    print('[$sourceName] Parsing response...');
  }

  // Start the recursive search for a valid list.
  rawList = _recursiveFindList(response);

  if (rawList == null) {
    if (kDebugMode) {
      print('[$sourceName] Found 0 items during recursive hunt.');
    }
    return [];
  }

  if (kDebugMode) {
    print('[$sourceName] Found ${rawList.length} items during recursive hunt.');
  }

  // Process the found list.
  return rawList
      .map((item) {
        try {
          // Ensure the item is a map before trying to parse it.
          if (item is Map<String, dynamic>) {
            return JioSaavnItem.fromJson(item);
          }
        } catch (e) {
          if (kDebugMode) {
            print('[$sourceName] Failed to parse item: $e. Item: $item');
          }
        }
        return null;
      })
      .whereType<JioSaavnItem>()
      .toList();
}

// This class now acts as the single source of truth for fetching and parsing data.
class MusicRepository {
  final Ref? _ref; // Make ref optional as it's not always needed.

  MusicRepository([this._ref]);

  static const String _baseUrl =
      'https://cyvzvaayrnoxatnjmkvv.supabase.co/functions/v1/clever-handler';
  static const String _authToken =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImN5dnp2YWF5cm5veGF0bmpta3Z2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjYwMzY1MjcsImV4cCI6MjA4MTYxMjUyN30.BVUK3X0gsEWriIMHXGfCtF_H-nyFlS_a7arajRQ_I4E';

  /// Generic helper to call the Supabase endpoint.
  Future<dynamic> _callApi(
    String type, {
    String? query,
    Map<String, dynamic>? extraParams,
  }) async {
    try {
      final Map<String, dynamic> body = {'type': type};
      if (query != null) {
        body['query'] = query;
      }
      if (extraParams != null) {
        body.addAll(extraParams);
      }

      if (kDebugMode) {
        print('[ApiService - _callApi] Calling $type with body: $body');
      }

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_authToken',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          'API Error for type "$type": ${response.statusCode} ${response.reasonPhrase}',
        );
      }
    } catch (e) {
      debugPrint('Exception in _callApi for type "$type": $e');
      return null; // Return null to indicate an error.
    }
  }

  // --- UNIFIED FETCH METHODS ---

  Future<List<JioSaavnItem>> fetchPodcasts() async {
    final data = await _callApi('podcasts');
    return _smartParseList(data, sourceName: 'fetchPodcasts');
  }

  Future<List<JioSaavnItem>> fetchRadioStations() async {
    final data = await _callApi('radio');
    return _smartParseList(data, sourceName: 'fetchRadioStations');
  }

  Future<List<JioSaavnItem>> fetchArtists() async {
    final data = await _callApi('artists');
    return _smartParseList(data, sourceName: 'fetchArtists');
  }

  Future<List<JioSaavnItem>> fetchTeluguPop() async {
    final data = await _callApi('new_releases_telugu');
    return _smartParseList(data, sourceName: 'fetchTeluguPop');
  }

  /// INTERNAL HELPHER: Extracts Daily Mixes from a raw home response if they exist.
  List<JioSaavnItem> _extractDailyMixesFromResponse(
    Map<String, dynamic> response,
  ) {
    try {
      if (kDebugMode) {
        print(
          '[MusicRepository] Top-level keys in Home response for Daily Mix extraction: ${response.keys.toList()}',
        );
      }

      // 1. Find the Dynamic Key for "Made For You"
      String? dynamicKey;
      if (response['modules'] != null && response['modules'] is Map) {
        Map modules = response['modules'];
        for (var key in modules.keys) {
          var module = modules[key];
          String title = (module['title'] ?? '').toString().toLowerCase();

          if (kDebugMode && title.isNotEmpty) {
            print('[MusicRepository] Scanning module "$key": title="$title"');
          }

          if (title.contains('made for you') ||
              title.contains('daily mix') ||
              title.contains('mixes') ||
              title.contains('personal') ||
              title.contains('for you') ||
              title.contains('discover') ||
              title.contains('editorial')) {
            dynamicKey = module['source']; // Found it!

            // Fallback: if source is null, maybe the key itself is the source?
            if (dynamicKey == null || dynamicKey.isEmpty) {
              dynamicKey = key;
            }

            if (kDebugMode) {
              print(
                '[MusicRepository] SUCCESS! Found potential Daily Mix match at "$key". Source=$dynamicKey title="$title"',
              );
            }
            break;
          }
        }
      }

      // 2. Resolve items
      if (dynamicKey != null && response.containsKey(dynamicKey)) {
        final sectionData = response[dynamicKey];
        return _smartParseList(
          sectionData,
          sourceName: 'Daily Mixes (In-Payload)',
        );
      }
    } catch (e) {
      debugPrint('Error extracting Daily Mixes from payload: $e');
    }
    return [];
  }

  /// Fetches the Home Data and structures it into sections.
  /// Fixed: Fetches 'home' once and extracts sections from the payload to avoid 400 errors.
  /// Fetches the Home Data and structures it into sections.
  /// Fixed: Fetches 'home' once and extracts sections dynamically from the 'modules' map.
  Future<List<HomeSection>> fetchHomeData() async {
    try {
      if (kDebugMode) {
        print('[MusicRepository] Fetching Home Data...');
      }

      // 1. Fetch the FULL Home Payload once
      final response = await _callApi('home');
      if (response is! Map<String, dynamic>) {
        return [];
      }

      final List<HomeSection> sections = [];

      // 2. Dynamic Section Extraction via "modules" map used by JioSaavn
      if (response.containsKey('modules') && response['modules'] is Map) {
        final Map modules = response['modules'];

        modules.forEach((key, value) {
          if (value is Map) {
            final String title = value['title']?.toString() ?? '';
            final String sourceKey = value['source']?.toString() ?? key;

            if (sourceKey.isNotEmpty) {
              // Skip 'Made For You' / 'Daily Mix' if you want to use the specialized extractor primarily.
              // However, the dynamic loop might be "safer" to catch everything.
              // Let's DEDUPLICATE: If we already have a section with this title?
              // actually, let's use the special extractor for "Made For You" FIRST,
              // and then skip those titles here.

              if (title.toLowerCase().contains('made for you') ||
                  title.toLowerCase().contains('daily mix')) {
                return;
              }

              if (response.containsKey(sourceKey)) {
                final items = _smartParseList(
                  response[sourceKey],
                  sourceName: 'Home Section: $title',
                );

                if (items.isNotEmpty) {
                  final cleanTitle = title.isEmpty ? "More Music" : title;
                  sections.add(HomeSection(title: cleanTitle, items: items));
                }
              }
            }
          }
        });
      }

      // 3. Specifically Inject "Made For You" using the robust helper (if not already found)
      // We do this separately because it has complex logic to find the source key sometimes.
      final dailyMixes = _extractDailyMixesFromResponse(response);
      if (dailyMixes.isNotEmpty) {
        // Insert at the top? or Bottom? Usually Top.
        sections.insert(
          0,
          HomeSection(title: 'Made For You', items: dailyMixes),
        );
      }

      // Fallback: If dynamic loop yielded nothing (e.g. no modules map), try hardcoded.
      if (sections.isEmpty || sections.length < 3) {
        // Helper to extract a section by key
        void extractSection(String key, String title) {
          // Avoid duplicates
          if (!sections.any((s) => s.title == title) &&
              response.containsKey(key)) {
            final items = _smartParseList(
              response[key],
              sourceName: 'Home Section: $title',
            );
            if (items.isNotEmpty) {
              sections.add(HomeSection(title: title, items: items));
            }
          }
        }

        extractSection('new_albums', 'New Releases');
        extractSection('charts', 'Top Charts');
        extractSection('radio', 'Radio Stations');
        extractSection('new_trending', 'Trending Now');
        extractSection('artist_recos', 'Recommended Artist Stations');
        extractSection('city_mod', 'What\'s Hot');
      }

      return sections;
    } catch (e) {
      debugPrint('Error fetchHomeData: $e');
      return [];
    }
  }

  /// Fetches the "Made For You" / "Daily Mix" mixes.
  /// This is used for standalone fetching or as a fallback.
  Future<List<JioSaavnItem>> fetchDailyMixes() async {
    try {
      if (kDebugMode) {
        print('[MusicRepository] Fetching Daily Mixes...');
      }

      final response = await _callApi('home');
      if (response is! Map<String, dynamic>) {
        if (kDebugMode) {
          print(
            '[MusicRepository] Home API response was not a Map. Returning empty.',
          );
        }
        return [];
      }

      final items = _extractDailyMixesFromResponse(response);
      if (items.isNotEmpty) {
        if (kDebugMode) {
          print(
            '[MusicRepository] Found ${items.length} Daily Mixes from Home payload.',
          );
        }
        return items;
      }

      // --- FALLBACK: Try fetching "mixes" or "tag_mixes" directly ---
      if (kDebugMode) {
        print(
          '[MusicRepository] Home scan failed. Attempting direct "tag_mixes" API call...',
        );
      }
      final fallbackData = await _callApi('tag_mixes');
      final fallbackResults = _smartParseList(
        fallbackData,
        sourceName: 'Fallback Mixes',
      );

      if (fallbackResults.isNotEmpty) {
        if (kDebugMode) {
          print(
            '[MusicRepository] Found ${fallbackResults.length} mixes via direct API fallback.',
          );
        }
        return fallbackResults;
      }
    } catch (e) {
      debugPrint('Error fetching Daily Mixes: $e');
    }
    return [];
  }

  Future<List<JioSaavnItem>> search(String query) async {
    List<JioSaavnItem> finalResults = [];

    try {
      if (kDebugMode) {
        print('[ApiService] 🔍 Searching for: "$query"');
      }

      // 1. USE POST to match Supabase's req.json()
      var response = await http.post(
        Uri.parse(_baseUrl), // Your Supabase URL
        headers: {
          "Content-Type": "application/json",
          'Authorization': 'Bearer $_authToken',
        },
        body: jsonEncode({
          "type": "search", // This triggers 'case search' in your Supabase code
          "query": query,
          "bitrate": "320", // Default to high quality for metadata/links
        }),
      );

      if (response.statusCode == 200) {
        var data = json.decode(response.body);

        if (kDebugMode) {
          if (data is Map && data.containsKey('error')) {
            print('[ApiService] ❌ API returned Error: ${data['error']}');
          }
        }

        if (data is Map) {
          // 1. Parse Top Query (Best Match)
          if (data.containsKey('topquery')) {
            final topItems = _smartParseList(
              data['topquery'],
              sourceName: 'search-topquery',
            );
            finalResults.addAll(topItems);
          }

          // 2. Parse SONGS
          if (data.containsKey('songs')) {
            final songs = _smartParseList(
              data['songs'],
              sourceName: 'search-songs',
            );
            finalResults.addAll(songs.map((e) => e.copyWith(type: 'song')));
          }

          // 3. Parse ALBUMS
          if (data.containsKey('albums')) {
            final albums = _smartParseList(
              data['albums'],
              sourceName: 'search-albums',
            );
            finalResults.addAll(albums.map((e) => e.copyWith(type: 'album')));
          }

          // 4. Parse ARTISTS
          if (data.containsKey('artists')) {
            final artists = _smartParseList(
              data['artists'],
              sourceName: 'search-artists',
            );
            finalResults.addAll(artists.map((e) => e.copyWith(type: 'artist')));
          }

          // 5. Parse PLAYLISTS
          if (data.containsKey('playlists')) {
            final playlists = _smartParseList(
              data['playlists'],
              sourceName: 'search-playlists',
            );
            finalResults.addAll(
              playlists.map((e) => e.copyWith(type: 'playlist')),
            );
          }

          // 6. Generic Fallback (e.g. if 'results' key exists)
          if (finalResults.isEmpty &&
              (data.containsKey('results') || data.containsKey('data'))) {
            final genericItems = _smartParseList(
              data,
              sourceName: 'search-fallback',
            );
            finalResults.addAll(genericItems);
          }
        }

        if (kDebugMode) {
          print('[ApiService] ✅ Found ${finalResults.length} items.');
        }
      } else {
        if (kDebugMode) {
          print('[ApiService] ❌ Server Error: ${response.statusCode}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print("[ApiService] ❌ Exception: $e");
      }
    }
    return finalResults;
  }

  // --- SONG DETAIL & URL FETCHING ---

  Future<JioSaavnItem?> fetchSongDetails(String id) async {
    final settings = await PersistenceService().getSettings();
    // Default to '320' to ensure high quality if not set
    final bitrate = settings['audioQuality']?.replaceAll('kbps', '') ?? '320';

    final response = await _callApi(
      'song_details',
      query: id,
      extraParams: {'bitrate': bitrate},
    );

    if (kDebugMode) {
      print('[MusicRepository] fetchSongDetails RAW: $response');
    }

    final items = _smartParseList(response, sourceName: 'SongDetails');
    return items.isNotEmpty ? items.first : null;
  }

  Future<String?> getAudioUrl(
    String songId, {
    String? title,
    String? subtitle,
  }) async {
    // STRICT REQUIREMENT: User wants ONLY 320kbps.
    // We ignore the user preference setting and fallback logic.
    final uniqueQualities = <String>['320kbps'];

    for (var currentQuality in uniqueQualities) {
      try {
        // Strip 'kbps' for the API if needed, or pass as is.
        // The legacy code passed 'quality' directly but the new fetchSongDetails takes 'bitrate'.
        // We will manually call the API here to match legacy behavior strictly OR adapt fetchSongDetails.
        // Let's adapt to use the existing _callApi which is robust.

        final bitrate = currentQuality.replaceAll('kbps', '');

        final response = await _callApi(
          'song_details',
          query: songId,
          extraParams: {'bitrate': bitrate},
        );

        if (response != null) {
          final items = _smartParseList(
            response,
            sourceName: 'getAudioUrl($bitrate)',
          );
          if (items.isNotEmpty) {
            final url = items.first.mediaUrl;
            if (url != null && url.isNotEmpty) {
              if (kDebugMode) {
                print(
                  '[MusicRepository] Found URL at $currentQuality for $songId',
                );
              }
              return url;
            }
          }
        }
      } catch (e) {
        debugPrint(
          "Couldn't fetch quality '$currentQuality' for song $songId. Error: $e",
        );
      }
    }
    // If all fail
    return null;
  }

  /// The unified method to fetch details for any item type.
  Future<Map<String, dynamic>> getDetails(String id, String type) async {
    try {
      if (kDebugMode) {
        print('[MusicRepository] getDetails: ID=$id, Type=$type');
      }

      // 1. INTERCEPT CHANNELS & RADIOS
      if (type.toLowerCase() == 'channel' ||
          type.toLowerCase() == 'radio_station') {
        List<JioSaavnItem> songs = await fetchRadioSongs(id);

        if (songs.isEmpty) {
          songs = await search(id);
        }

        return {'id': id, 'type': type, 'list': songs};
      }

      String apiType = 'album_details'; // Default
      switch (type.toLowerCase()) {
        case 'artist':
          apiType = 'artist_details';
          break;
        case 'show':
        case 'podcast':
          apiType = 'show_details';
          break;
        case 'playlist':
        case 'radio':
        case 'mix':
          apiType = 'playlist_details';
          break;
        case 'album':
        default:
          apiType = 'album_details';
          break;
      }

      Map<String, dynamic>? extraParams;
      if (apiType == 'show_details') {
        extraParams = {
          'season_number': '1',
          'sort_order': 'desc',
          'n': '50',
          'p': '1',
        };
      }

      final settings = await PersistenceService().getSettings();
      final bitrate = settings['audioQuality']?.replaceAll('kbps', '') ?? '320';

      final Map<String, dynamic> params = extraParams ?? {};
      params['bitrate'] = bitrate;

      var response = await _callApi(apiType, query: id, extraParams: params);

      if ((apiType == 'show_details') &&
          (response == null ||
              (response is Map && response['status'] == 'failure'))) {
        response = await _callApi('playlist_details', query: id);
      }

      if (response != null && response is Map<String, dynamic>) {
        final items = _smartParseList(
          response,
          sourceName: 'getDetails ($type)',
        );
        return {...response, 'list': items};
      }
      return {};
    } catch (e) {
      debugPrint("Error in getDetails for $id ($type): $e");
      return {};
    }
  }

  /// Fetch lyrics for a song
  Future<String?> getLyrics(String songId) async {
    try {
      final response = await _callApi('lyrics', query: songId);
      if (response != null) {
        if (response is String) return response;
        if (response is Map && response['lyrics'] != null) {
          return response['lyrics'].toString();
        }
      }
      return null;
    } catch (e) {
      debugPrint("Error getting lyrics: $e");
      return null;
    }
  }

  // Keep internal helpers but redirect to getDetails or use simplified logic
  Future<List<JioSaavnItem>> fetchPlaylistSongs(String listId) async {
    final details = await getDetails(listId, 'playlist');
    return details['list'] as List<JioSaavnItem>? ?? [];
  }

  Future<List<JioSaavnItem>> fetchArtistSongs(String artistId) async {
    final details = await getDetails(artistId, 'artist');
    return details['list'] as List<JioSaavnItem>? ?? [];
  }

  // ✅ NEW: Fetch Related Songs (e.g. Song Radio, Artist Radio, or Album) for Queue Population
  Future<List<JioSaavnItem>> fetchRelatedSongs(JioSaavnItem item) async {
    try {
      if (kDebugMode) {
        print('[MusicRepository] Fetching related songs for: ${item.title}');
      }

      if (item.type == 'song') {
        final radioSongs = await fetchRadioSongs(item.id, mode: 'song');
        if (radioSongs.isNotEmpty) {
          return radioSongs;
        }
      }

      if (item.artistId != null && item.artistId!.isNotEmpty) {
        final radioSongs = await fetchRadioSongs(
          item.artistId!,
          mode: 'artist',
        );
        if (radioSongs.isNotEmpty) {
          return radioSongs;
        }
      }

      if (item.albumId != null && item.albumId!.isNotEmpty) {
        final details = await getDetails(item.albumId!, 'album');
        final List<JioSaavnItem> songs =
            (details['list'] as List?)?.cast<JioSaavnItem>() ?? [];
        if (songs.isNotEmpty) {
          return songs;
        }
      }

      if (item.subtitle.isNotEmpty && item.subtitle != 'Unknown') {
        final firstArtist = item.subtitle.split(',')[0].trim();
        final radioSongs = await fetchRadioSongs(firstArtist, mode: 'radio');
        if (radioSongs.isNotEmpty) return radioSongs;
      }

      return [];
    } catch (e) {
      debugPrint('[MusicRepository] Error fetching related songs: $e');
      return [];
    }
  }

  // ✅ FIXED: Radio Fetch (Dynamic Name Resolution, Song Mode & Cookie Persistence)
  Future<List<JioSaavnItem>> fetchRadioSongs(
    String rawId, {
    String? mode, // 'song', 'artist', or 'radio' (default)
  }) async {
    List<JioSaavnItem> songs = [];
    String? stationId;
    String? sessionCookie;

    String selectedMode = mode ?? "radio";
    String queryName = rawId;
    String apiCall = "webradio.createFeaturedStation";

    try {
      const String baseUrl = "https://www.jiosaavn.com/api.php";

      if (selectedMode == 'song') {
        apiCall = "webradio.createFeaturedStation";
      } else if (selectedMode == 'artist') {
        apiCall = "webradio.createArtistStation";
      }

      bool isNumeric = RegExp(r'^[0-9]+$').hasMatch(rawId);
      if (isNumeric && selectedMode == 'artist') {
        final detailsUrl =
            "$baseUrl?__call=webapi.get&token=$rawId&type=artist&p=1&n_song=1&n_album=1&includeMetaTags=0&ctx=web6dot0&api_version=4&_format=json";

        try {
          var detailsRes = await http.get(Uri.parse(detailsUrl));
          var detailsData = json.decode(detailsRes.body);

          if (detailsData is Map && detailsData.containsKey('name')) {
            queryName = detailsData['name'];
          } else {
            return [];
          }
        } catch (e) {
          return [];
        }
      }

      final String handshakeUrl =
          "$baseUrl?__call=$apiCall&name=$queryName&query=$queryName&mode=$selectedMode&language=hindi,english,punjabi,tamil,telugu,marathi,gujarati,bengali,kannada,malayalam&_format=json&api_version=4&ctx=web6dot0";

      var handshakeResponse = await http.get(Uri.parse(handshakeUrl));
      sessionCookie = handshakeResponse.headers['set-cookie'];

      try {
        var handshakeData = json.decode(handshakeResponse.body);
        if (handshakeData is Map && handshakeData.containsKey('stationid')) {
          stationId = handshakeData['stationid'];
        } else {
          return [];
        }
      } catch (e) {
        return [];
      }

      if (stationId != null) {
        final encodedStationId = Uri.encodeComponent(stationId);
        final String fetchUrl =
            "$baseUrl?__call=webradio.getSong&stationid=$encodedStationId&k=20&p=1&_format=json&api_version=4";

        var response = await http.get(
          Uri.parse(fetchUrl),
          headers: sessionCookie != null ? {'Cookie': sessionCookie} : null,
        );

        var data = json.decode(response.body);

        List rawList = [];

        if (data is Map && data.containsKey('song')) {
          if (data['song'] is List) {
            rawList = data['song'];
          }
        } else if (data is List) {
          rawList = data;
        } else if (data is Map) {
          data.forEach((k, v) {
            if (v is Map && v.containsKey('id')) rawList.add(v);
          });
        }

        songs = rawList
            .map((item) {
              if (item is Map<String, dynamic>) {
                try {
                  return JioSaavnItem.fromJson(item);
                } catch (e) {
                  return null;
                }
              }
              return null;
            })
            .whereType<JioSaavnItem>()
            .toList();
      }
    } catch (e) {
      debugPrint('[MusicRepository] ❌ Radio Error: $e');
    }

    return songs;
  }
}
