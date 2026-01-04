import 'dart:convert';
import 'package:http/http.dart' as http;

Future<void> main() async {
  const String baseUrl =
      'https://cyvzvaayrnoxatnjmkvv.supabase.co/functions/v1/clever-handler';
  const String authToken =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImN5dnp2YWF5cm5veGF0bmpta3Z2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjYwMzY1MjcsImV4cCI6MjA4MTYxMjUyN30.BVUK3X0gsEWriIMHXGfCtF_H-nyFlS_a7arajRQ_I4E';

  // ID for "Kesariya" (popular song, likely to have synced lyrics if any)
  const String songId = '8MT-Lgl4';

  try {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $authToken',
      },
      body: jsonEncode({'type': 'lyrics', 'query': songId}),
    );

    if (response.statusCode == 200) {
      print('Response Body:');
      print(response.body);
    } else {
      print('Error: ${response.statusCode} ${response.reasonPhrase}');
    }
  } catch (e) {
    print('Exception: $e');
  }
}
