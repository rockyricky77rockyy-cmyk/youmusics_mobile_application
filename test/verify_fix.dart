import 'package:flutter_test/flutter_test.dart';
import 'package:youmusics/repositories/music_repository.dart';

void main() {
  test('Verify Lahore Auto-Queue Fix', () async {
    print("--- VERIFYING FIX ---");
    final repo = MusicRepository();

    // 1. Search for Lahore
    print("Searching...");
    final results = await repo.search("Lahore");
    final song = results.firstWhere((i) => i.type == 'song');
    print("Selected: ${song.title} (ID: ${song.id})");

    // 2. Fetch Related Songs (Should use Song Radio now)
    print("Fetching related songs...");
    final related = await repo.fetchRelatedSongs(song);

    print("Related Songs Found: ${related.length}");

    if (related.isNotEmpty) {
      print("SUCCESS: Queue populated via Song Radio!");
      print("First related song: ${related.first.title}");
    } else {
      fail("FAILURE: Queue is still empty.");
    }
  });
}
