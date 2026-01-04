import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  test('Test Song Radio Capability', () async {
    print("--- TESTING SONG RADIO MODE ---");

    // "Lahore" Song ID
    const songId = "L_eY69Bv";
    const songName = "Lahore";

    const String baseUrl = "https://www.jiosaavn.com/api.php";

    // Try mode=song
    final String handshakeUrl =
        "$baseUrl?__call=webradio.createFeaturedStation&name=$songName&query=$songId&mode=song&language=hindi,punjabi&_format=json&api_version=4&ctx=web6dot0";

    print("Handshake URL: $handshakeUrl");

    final response = await http.get(Uri.parse(handshakeUrl));
    print("Response Code: ${response.statusCode}");
    print("Response Body: ${response.body}");

    if (response.body.contains("stationid")) {
      final data = json.decode(response.body);
      final stationId = data['stationid'];
      print("SUCCESS: Station created ID: $stationId");

      // Fetch songs
      final songUrl =
          "$baseUrl?__call=webradio.getSong&stationid=$stationId&k=20&_format=json&api_version=4&ctx=web6dot0";
      final songRes = await http.get(Uri.parse(songUrl));
      print("Songs Response: ${songRes.body}");
      if (songRes.body.contains("id")) {
        print("SUCCESS: Songs found in Song Radio!");
      } else {
        print("FAILURE: Station created but NO songs.");
      }
    } else {
      print("FAILURE: mode=song did not return a station ID.");
    }
  });
}
