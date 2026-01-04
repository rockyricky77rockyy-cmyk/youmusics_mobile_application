import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youmusics/providers/providers.dart';
import 'package:youmusics/widgets/glass_background.dart';
import 'package:youmusics/widgets/fluid_headphone_loader.dart';

class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queueAsync = ref.watch(queueProvider);
    final currentMediaItem = ref.watch(mediaItemProvider).value;

    // Use current song art for background
    final bgImage = currentMediaItem?.artUri?.toString();

    return Scaffold(
      extendBodyBehindAppBar: true, // Allow glass effect behind app bar
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFFEBB328)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Playing Queue',
          style: TextStyle(
            color: Color(0xFFEBB328),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: GlassBackground(
        imageUrl: bgImage,
        child: queueAsync.when(
          data: (queue) {
            if (queue.isEmpty) {
              return const Center(
                child: Text(
                  'Queue is empty',
                  style: TextStyle(color: Colors.white54),
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.only(
                top: kToolbarHeight + 16,
                bottom: 24,
              ),
              itemCount: queue.length,
              itemBuilder: (context, index) {
                final item = queue[index];
                final isPlaying = item.id == currentMediaItem?.id;

                return Container(
                  color: isPlaying
                      ? const Color(0xFFEBB328).withOpacity(0.15)
                      : Colors.transparent,
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: item.artUri != null
                          ? Image.network(
                              item.artUri.toString(),
                              width: 50,
                              height: 50,
                              fit: BoxFit.cover,
                              errorBuilder: (c, o, s) => Container(
                                width: 50,
                                height: 50,
                                color: Colors.black26,
                                child: const Icon(
                                  Icons.music_note,
                                  color: Colors.white54,
                                ),
                              ),
                            )
                          : Container(
                              width: 50,
                              height: 50,
                              color: Colors.black26,
                              child: const Icon(
                                Icons.music_note,
                                color: Colors.white54,
                              ),
                            ),
                    ),
                    title: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isPlaying
                            ? const Color(0xFFEBB328)
                            : Colors.white,
                        fontWeight: isPlaying
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: Text(
                      item.artist ?? 'Unknown Artist',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isPlaying
                            ? const Color(0xFFEBB328).withOpacity(0.8)
                            : Colors.white60,
                        fontSize: 13,
                      ),
                    ),
                    trailing: isPlaying
                        ? const Icon(
                            Icons.equalizer_rounded,
                            color: Color(0xFFEBB328),
                          )
                        : null,
                    onTap: () {
                      // Tap to play specific song from queue
                      final audioHandler = ref.read(audioHandlerProvider);
                      audioHandler.skipToQueueItem(index);
                    },
                  ),
                );
              },
            );
          },
          loading: () => const Center(child: FluidHeadphoneLoader()),
          error: (err, stack) => Center(
            child: Text(
              'Error loading queue',
              style: const TextStyle(color: Colors.white70),
            ),
          ),
        ),
      ),
    );
  }
}
