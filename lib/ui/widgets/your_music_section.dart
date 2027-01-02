import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '/models/media_Item_builder.dart';
import '/models/playling_from.dart';
import '/ui/player/player_controller.dart';
import 'image_widget.dart';

/// Top of the home page: the current song and the newest own songs.
/// Works without internet.
class YourMusicSection extends StatelessWidget {
  const YourMusicSection({super.key});

  static const _shown = 5;

  @override
  Widget build(BuildContext context) {
    final player = Get.find<PlayerController>();
    final heading = Theme.of(context).textTheme.titleLarge;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(() {
          final song = player.currentSong.value;
          if (song == null) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Continue listening", style: heading),
              _tile(context, song, player.playerPanelController.open),
              const SizedBox(height: 15),
            ],
          );
        }),
        ValueListenableBuilder(
          valueListenable: Hive.box("SongDownloads").listenable(),
          builder: (context, box, _) {
            if (box.isEmpty) return const SizedBox.shrink();
            final newest = box.values.toList()
              ..sort((a, b) => (b['date'] ?? 0).compareTo(a['date'] ?? 0));
            final songs =
                newest.map<MediaItem>(MediaItemBuilder.fromJson).toList();
            final from = PlaylingFrom(type: PlaylingFromType.SELECTION);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text("Your songs", style: heading)),
                    TextButton.icon(
                      onPressed: () => player.playPlayListSong(
                          List<MediaItem>.of(songs)..shuffle(), 0,
                          playfrom: from),
                      icon: const Icon(Icons.shuffle),
                      label: const Text("Shuffle all"),
                    ),
                    const SizedBox(width: 10),
                  ],
                ),
                for (var i = 0; i < songs.length && i < _shown; i++)
                  _tile(
                      context,
                      songs[i],
                      () => player.playPlayListSong(
                          List<MediaItem>.of(songs), i,
                          playfrom: from)),
                const SizedBox(height: 15),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _tile(BuildContext context, MediaItem song, VoidCallback onTap) {
    return ListTile(
      contentPadding: const EdgeInsets.only(right: 20),
      leading: ImageWidget(size: 50, song: song),
      title: Text(song.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(song.artist ?? "",
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall),
      onTap: onTap,
    );
  }
}
