import 'dart:convert';
import 'dart:io';

import 'package:audiotags/audiotags.dart';
import 'package:crypto/crypto.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

import '/models/media_Item_builder.dart';
import '/ui/screens/Library/library_controller.dart';
import '/ui/screens/Settings/settings_screen_controller.dart';
import '../utils/helper.dart';

/// Songs imported from the phone have ids with this prefix. Their files belong
/// to the user, so the app must never delete them or ask YouTube about them.
const localIdPrefix = "local_";

bool isLocalSongId(String id) => id.startsWith(localIdPrefix);

const _audioExtensions = [".m4a", ".mp3", ".opus", ".ogg", ".flac"];

class ImportResult {
  int added = 0;
  int skipped = 0;
}

Future<ImportResult> importLocalFolder(String folderPath) async {
  final result = ImportResult();
  final box = Hive.box("SongDownloads");
  final knownPaths = box.values.map((e) => e['url']).toSet();
  final supportDir = Get.find<SettingsScreenController>().supportDirPath;
  await Directory("$supportDir/thumbnails").create(recursive: true);
  final addedSongs = <Map<String, dynamic>>[];

  // handleError: one unreadable sub folder must not stop the whole scan
  final entries = Directory(folderPath)
      .list(recursive: true, followLinks: false)
      .handleError((e) => printERROR("Import could not read: $e"));

  await for (final entry in entries) {
    final path = entry.path;
    if (entry is! File ||
        !_audioExtensions.any((ext) => path.toLowerCase().endsWith(ext))) {
      continue;
    }
    final id = "$localIdPrefix${sha1.convert(utf8.encode(path))}";
    if (knownPaths.contains(path) || box.containsKey(id)) {
      result.skipped++;
      continue;
    }
    try {
      final song = await _readSong(entry, id, "$supportDir/thumbnails/$id.png");
      await box.put(id, song);
      addedSongs.add(song);
      result.added++;
    } catch (e) {
      printERROR("Could not import $path: $e");
    }
  }

  final library = Get.find<LibrarySongsController>();
  if (library.isSongFetched.value) {
    library.librarySongsList.addAll(addedSongs.map(MediaItemBuilder.fromJson));
  }
  return result;
}

Future<Map<String, dynamic>> _readSong(
    File file, String id, String thumbnailPath) async {
  Tag? tag;
  try {
    tag = await AudioTags.read(file.path);
  } catch (e) {
    printERROR("No tags in ${file.path}: $e");
  }
  if (tag != null && tag.pictures.isNotEmpty) {
    await File(thumbnailPath).writeAsBytes(tag.pictures.first.bytes);
  }

  final fileName = file.path.split("/").last;
  final title = tag?.title?.trim() ?? "";
  final seconds = tag?.duration;

  return {
    'videoId': id,
    'title': title.isNotEmpty
        ? title
        : fileName.substring(0, fileName.lastIndexOf(".")),
    'artists': [
      {'name': tag?.trackArtist ?? "Unknown artist"}
    ],
    'album': tag?.album == null ? null : {'name': tag!.album},
    'duration': seconds,
    'length': seconds == null
        ? null
        : "${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}",
    'date': (await file.lastModified()).millisecondsSinceEpoch,
    'thumbnails': [
      {'url': Uri.file(thumbnailPath).toString()}
    ],
    'url': file.path,
  };
}
