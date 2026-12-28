import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/scan_settings.dart';
import '../models/user_playlist.dart';

class SettingsService extends ChangeNotifier {
  static const _kAllowedFormats = 'allowed_formats';
  static const _kFolderFilterMode = 'folder_filter_mode';
  static const _kSelectedFolders = 'selected_folders';
  static const _kAntiWhatsApp = 'anti_whatsapp_enabled';
  static const _kHideShortAudios = 'hide_short_audios';
  static const _kMinDurationSeconds = 'min_duration_seconds';
  static const _kThemeMode = 'theme_mode';
  static const _kPlaylists = 'user_playlists';
  static const _kFavorites = 'favorite_track_ids';
  static const _kPlaybackSpeed = 'playback_speed';
  static const _kShuffleEnabled = 'shuffle_enabled';
  static const _kLoopModeIndex = 'loop_mode_index';

  SharedPreferences? _prefs;
  ScanSettings _settings = ScanSettings.defaults();
  List<UserPlaylist> _playlists = const [];
  Set<int> _favoriteIds = <int>{};
  double _playbackSpeed = 1.0;
  bool _shuffleEnabled = false;
  int _loopModeIndex = 0;

  ScanSettings get settings => _settings;
  List<UserPlaylist> get playlists => List.unmodifiable(_playlists);
  Set<int> get favoriteIds => Set.unmodifiable(_favoriteIds);
  double get playbackSpeed => _playbackSpeed;
  bool get shuffleEnabled => _shuffleEnabled;
  int get loopModeIndex => _loopModeIndex;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final prefs = _prefs!;

    final formatsList = prefs.getStringList(_kAllowedFormats);
    final allowedFormats = formatsList == null
        ? Set<String>.from(ScanSettings.supportedFormats)
        : formatsList.map((e) => e.toLowerCase()).toSet();

    final modeStr = prefs.getString(_kFolderFilterMode);
    final folderFilterMode = modeStr == 'include'
        ? FolderFilterMode.include
        : FolderFilterMode.exclude;

    final selectedFolders =
        (prefs.getStringList(_kSelectedFolders) ?? const <String>[]).toSet();

    final antiWhatsApp = prefs.getBool(_kAntiWhatsApp) ?? true;
    final hideShort = prefs.getBool(_kHideShortAudios) ?? true;
    final minDuration = prefs.getInt(_kMinDurationSeconds) ?? 30;

    final themeStr = prefs.getString(_kThemeMode);
    final themeMode = switch (themeStr) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    _settings = ScanSettings(
      allowedFormats: allowedFormats,
      folderFilterMode: folderFilterMode,
      selectedFolders: selectedFolders,
      antiWhatsAppEnabled: antiWhatsApp,
      hideShortAudios: hideShort,
      minDurationSeconds: minDuration,
      themeMode: themeMode,
    );

    final playlistsJson = prefs.getString(_kPlaylists);
    if (playlistsJson != null && playlistsJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(playlistsJson) as List<dynamic>;
        _playlists = decoded
            .whereType<Map<String, dynamic>>()
            .map(UserPlaylist.fromJson)
            .where((p) => p.id.isNotEmpty)
            .toList();
      } catch (_) {
        _playlists = const [];
      }
    }

    final favList = prefs.getStringList(_kFavorites) ?? const <String>[];
    _favoriteIds = favList.map(int.tryParse).whereType<int>().toSet();

    _playbackSpeed = (prefs.getDouble(_kPlaybackSpeed) ?? 1.0).clamp(0.5, 2.0);
    _shuffleEnabled = prefs.getBool(_kShuffleEnabled) ?? false;
    _loopModeIndex = (prefs.getInt(_kLoopModeIndex) ?? 0).clamp(0, 2);

    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _settings = _settings.copyWith(themeMode: mode);
    notifyListeners();
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _prefs?.setString(_kThemeMode, value);
  }

  Future<void> setAntiWhatsAppEnabled(bool enabled) async {
    _settings = _settings.copyWith(antiWhatsAppEnabled: enabled);
    notifyListeners();
    await _prefs?.setBool(_kAntiWhatsApp, enabled);
  }

  Future<void> setHideShortAudios(bool enabled) async {
    _settings = _settings.copyWith(hideShortAudios: enabled);
    notifyListeners();
    await _prefs?.setBool(_kHideShortAudios, enabled);
  }

  Future<void> toggleFormat(String format) async {
    final lower = format.toLowerCase();
    final next = Set<String>.from(_settings.allowedFormats);
    if (next.contains(lower)) {
      if (next.length == 1) return; // Mantener al menos un formato activo
      next.remove(lower);
    } else {
      next.add(lower);
    }
    _settings = _settings.copyWith(allowedFormats: next);
    notifyListeners();
    await _prefs?.setStringList(_kAllowedFormats, next.toList());
  }

  Future<void> setFolderFilterMode(FolderFilterMode mode) async {
    _settings = _settings.copyWith(
      folderFilterMode: mode,
      selectedFolders: const <String>{},
    );
    notifyListeners();
    await _prefs?.setString(
      _kFolderFilterMode,
      mode == FolderFilterMode.include ? 'include' : 'exclude',
    );
    await _prefs?.setStringList(_kSelectedFolders, const <String>[]);
  }

  Future<void> toggleFolderSelection(String folderPath) async {
    final next = Set<String>.from(_settings.selectedFolders);
    if (next.contains(folderPath)) {
      next.remove(folderPath);
    } else {
      next.add(folderPath);
    }
    _settings = _settings.copyWith(selectedFolders: next);
    notifyListeners();
    await _prefs?.setStringList(_kSelectedFolders, next.toList());
  }

  Future<void> clearFolderSelection() async {
    _settings = _settings.copyWith(selectedFolders: const <String>{});
    notifyListeners();
    await _prefs?.setStringList(_kSelectedFolders, const <String>[]);
  }

  // --- Favoritos ---
  bool isFavorite(int trackId) => _favoriteIds.contains(trackId);

  Future<void> toggleFavorite(int trackId) async {
    final next = Set<int>.from(_favoriteIds);
    if (next.contains(trackId)) {
      next.remove(trackId);
    } else {
      next.add(trackId);
    }
    _favoriteIds = next;
    notifyListeners();
    await _prefs?.setStringList(
      _kFavorites,
      next.map((e) => e.toString()).toList(),
    );
  }

  // --- Listas de reproducción ---
  Future<UserPlaylist> createPlaylist(String name, {int? initialTrackId}) async {
    final trimmed = name.trim();
    final playlist = UserPlaylist(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: trimmed.isEmpty ? 'Nueva lista' : trimmed,
      trackIds: initialTrackId != null ? [initialTrackId] : const [],
    );
    _playlists = [..._playlists, playlist];
    notifyListeners();
    await _savePlaylists();
    return playlist;
  }

  Future<void> renamePlaylist(String playlistId, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    _playlists = _playlists
        .map((p) => p.id == playlistId ? p.copyWith(name: trimmed) : p)
        .toList();
    notifyListeners();
    await _savePlaylists();
  }

  Future<void> deletePlaylist(String playlistId) async {
    _playlists = _playlists.where((p) => p.id != playlistId).toList();
    notifyListeners();
    await _savePlaylists();
  }

  Future<void> addTrackToPlaylist(String playlistId, int trackId) async {
    _playlists = _playlists.map((p) {
      if (p.id != playlistId) return p;
      if (p.trackIds.contains(trackId)) return p;
      return p.copyWith(trackIds: [...p.trackIds, trackId]);
    }).toList();
    notifyListeners();
    await _savePlaylists();
  }

  Future<void> removeTrackFromPlaylist(String playlistId, int trackId) async {
    _playlists = _playlists.map((p) {
      if (p.id != playlistId) return p;
      return p.copyWith(
        trackIds: p.trackIds.where((id) => id != trackId).toList(),
      );
    }).toList();
    notifyListeners();
    await _savePlaylists();
  }

  Future<void> _savePlaylists() async {
    final encoded = jsonEncode(_playlists.map((p) => p.toJson()).toList());
    await _prefs?.setString(_kPlaylists, encoded);
  }

  // --- Preferencias de reproducción ---
  Future<void> savePlaybackSpeed(double speed) async {
    _playbackSpeed = speed;
    await _prefs?.setDouble(_kPlaybackSpeed, speed);
  }

  Future<void> saveShuffleEnabled(bool enabled) async {
    _shuffleEnabled = enabled;
    await _prefs?.setBool(_kShuffleEnabled, enabled);
  }

  Future<void> saveLoopModeIndex(int index) async {
    _loopModeIndex = index;
    await _prefs?.setInt(_kLoopModeIndex, index);
  }
}
