import 'package:flutter/foundation.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../models/music_album.dart';
import '../models/music_folder.dart';
import '../models/scan_settings.dart';
import '../models/track.dart';
import '../models/user_playlist.dart';
import 'settings_service.dart';

class LibraryService extends ChangeNotifier {
  LibraryService(this._settingsService) {
    _settingsService.addListener(_onSettingsChanged);
  }

  final SettingsService _settingsService;
  final OnAudioQuery _audioQuery = OnAudioQuery();

  List<Track> _rawTracks = const [];
  List<Track> _tracks = const [];
  List<MusicFolder> _folders = const [];
  List<MusicFolder> _discoveredFolders = const [];
  List<MusicAlbum> _albums = const [];
  Map<int, Track> _trackById = const {};

  bool _isScanning = false;
  bool _hasScannedOnce = false;
  String? _lastError;

  List<Track> get tracks => _tracks;
  List<MusicFolder> get folders => _folders;
  List<MusicFolder> get discoveredFolders => _discoveredFolders;
  List<MusicAlbum> get albums => _albums;
  bool get isScanning => _isScanning;
  bool get hasScannedOnce => _hasScannedOnce;
  String? get lastError => _lastError;
  int get totalRawCount => _rawTracks.length;

  /// Evalúa si una pista debe ser excluida por el filtro anti-WhatsApp.
  static bool isWhatsAppOrVoiceNote(Track track) {
    final ext = track.extension.toLowerCase();
    if (ext == 'opus' || ext == 'amr') return true;

    final upperName = track.fileName.toUpperCase();
    if (upperName.startsWith('PTT-')) return true;

    final lowerPath = track.filePath.toLowerCase();
    if (lowerPath.contains('whatsapp voice notes')) return true;

    return false;
  }

  /// Evalúa todos los filtros activos para una pista (usado también en pruebas).
  static bool matchesFilters(
    Track track,
    ScanSettings settings, {
    bool applyFolderFilter = true,
  }) {
    if (settings.antiWhatsAppEnabled && isWhatsAppOrVoiceNote(track)) {
      return false;
    }

    if (settings.hideShortAudios &&
        track.durationMs > 0 &&
        track.durationMs < settings.minDurationSeconds * 1000) {
      return false;
    }

    if (settings.allowedFormats.isNotEmpty) {
      final ext = track.extension.toLowerCase();
      if (ext.isEmpty || !settings.allowedFormats.contains(ext)) {
        return false;
      }
    }

    if (applyFolderFilter && settings.selectedFolders.isNotEmpty) {
      final inSelected = settings.selectedFolders.contains(track.folderPath);
      if (settings.folderFilterMode == FolderFilterMode.exclude && inSelected) {
        return false;
      }
      if (settings.folderFilterMode == FolderFilterMode.include && !inSelected) {
        return false;
      }
    }

    return true;
  }

  Future<void> scanLibrary() async {
    if (_isScanning) return;
    _isScanning = true;
    _lastError = null;
    notifyListeners();

    try {
      final songs = await _audioQuery.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );

      _rawTracks = songs
          .where((s) => s.data.isNotEmpty)
          .map(Track.fromSongModel)
          .toList(growable: false);

      _applyFilters();
      _hasScannedOnce = true;
    } catch (e) {
      _lastError = 'No se pudo leer la biblioteca de audio: $e';
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  void _onSettingsChanged() {
    if (!_hasScannedOnce) return;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    final settings = _settingsService.settings;

    // 1. Carpetas descubiertas (después de anti-WhatsApp, duración y formato,
    //    pero ANTES de excluir/incluir carpetas, para que el usuario siempre
    //    pueda marcar o desmarcar cualquier carpeta desde Ajustes).
    final discoveredMap = <String, List<Track>>{};
    final filtered = <Track>[];

    for (final track in _rawTracks) {
      if (!matchesFilters(track, settings, applyFolderFilter: false)) {
        continue;
      }
      discoveredMap.putIfAbsent(track.folderPath, () => <Track>[]).add(track);

      if (matchesFilters(track, settings, applyFolderFilter: true)) {
        filtered.add(track);
      }
    }

    _tracks = filtered;
    _trackById = {for (final t in filtered) t.id: t};

    _discoveredFolders = discoveredMap.entries
        .map((e) => MusicFolder.fromTracks(e.key, e.value))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    // 2. Carpetas visibles en la pestaña Carpetas
    final folderMap = <String, List<Track>>{};
    for (final track in filtered) {
      folderMap.putIfAbsent(track.folderPath, () => <Track>[]).add(track);
    }
    _folders = folderMap.entries
        .map((e) => MusicFolder.fromTracks(e.key, e.value))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    // 3. Álbumes
    final albumMap = <String, List<Track>>{};
    for (final track in filtered) {
      final key = track.albumId != null
          ? 'id_${track.albumId}'
          : 'name_${track.album.toLowerCase()}';
      albumMap.putIfAbsent(key, () => <Track>[]).add(track);
    }
    _albums = albumMap.entries.map((entry) {
      final first = entry.value.first;
      return MusicAlbum(
        key: entry.key,
        albumId: first.albumId,
        name: first.album,
        artist: first.artist,
        tracks: entry.value,
      );
    }).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  List<Track> get favoriteTracks {
    final favs = _settingsService.favoriteIds;
    return _tracks.where((t) => favs.contains(t.id)).toList(growable: false);
  }

  List<Track> resolvePlaylistTracks(UserPlaylist playlist) {
    final result = <Track>[];
    for (final id in playlist.trackIds) {
      final track = _trackById[id];
      if (track != null) result.add(track);
    }
    return result;
  }

  @override
  void dispose() {
    _settingsService.removeListener(_onSettingsChanged);
    super.dispose();
  }
}
