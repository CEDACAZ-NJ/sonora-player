import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../services/audio_controller.dart';
import '../services/library_service.dart';
import '../services/permission_service.dart';
import '../services/settings_service.dart';
import '../widgets/mini_player.dart';
import 'now_playing_screen.dart';
import 'settings_screen.dart';
import 'tabs/albums_tab.dart';
import 'tabs/folders_tab.dart';
import 'tabs/playlists_tab.dart';
import 'tabs/songs_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.permissionService,
    required this.settingsService,
    required this.libraryService,
    required this.audioController,
  });

  final PermissionService permissionService;
  final SettingsService settingsService;
  final LibraryService libraryService;
  final AudioController audioController;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  bool _checkingPermission = true;
  bool _hasPermission = false;
  bool _permanentlyDenied = false;
  bool _searchVisible = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 4, vsync: this);
    _bootstrapPermissions();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_hasPermission) {
      _recheckPermissionQuietly();
    }
  }

  Future<void> _recheckPermissionQuietly() async {
    final granted = await widget.permissionService.hasAudioPermission();
    if (!mounted) return;
    if (granted) {
      setState(() {
        _hasPermission = true;
        _permanentlyDenied = false;
        _checkingPermission = false;
      });
      await widget.libraryService.scanLibrary();
    }
  }

  Future<void> _bootstrapPermissions() async {
    final alreadyGranted = await widget.permissionService.hasAudioPermission();
    if (!mounted) return;
    if (alreadyGranted) {
      setState(() {
        _hasPermission = true;
        _checkingPermission = false;
      });
      await widget.libraryService.scanLibrary();
      return;
    }

    final result = await widget.permissionService.requestAudioPermission();
    if (!mounted) return;
    setState(() {
      _hasPermission = result == AudioPermissionResult.granted;
      _permanentlyDenied = result == AudioPermissionResult.permanentlyDenied;
      _checkingPermission = false;
    });
    if (_hasPermission) {
      await widget.libraryService.scanLibrary();
    }
  }

  Future<void> _requestPermissionAgain() async {
    if (_permanentlyDenied) {
      await widget.permissionService.openSettings();
      return;
    }
    final result = await widget.permissionService.requestAudioPermission();
    if (!mounted) return;
    setState(() {
      _hasPermission = result == AudioPermissionResult.granted;
      _permanentlyDenied = result == AudioPermissionResult.permanentlyDenied;
    });
    if (_hasPermission) {
      await widget.libraryService.scanLibrary();
    }
  }

  void _toggleSearch() {
    setState(() {
      _searchVisible = !_searchVisible;
      if (!_searchVisible) {
        _searchController.clear();
        _query = '';
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: _checkingPermission
            ? const Center(
                child: CircularProgressIndicator(color: SonoraColors.accent),
              )
            : !_hasPermission
                ? _buildPermissionView(theme)
                : Stack(
                    children: [
                      Column(
                        children: [
                          // Cabecera limpia
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 10, 12, 6),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: const BoxDecoration(
                                    color: SonoraColors.accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Text(
                                  'Sonora',
                                  style: theme.textTheme.headlineMedium,
                                ),
                                const Spacer(),
                                IconButton(
                                  onPressed: _toggleSearch,
                                  icon: Icon(
                                    _searchVisible
                                        ? Icons.close_rounded
                                        : Icons.search_rounded,
                                  ),
                                  tooltip: 'Buscar',
                                ),
                                IconButton(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => SettingsScreen(
                                          settingsService:
                                              widget.settingsService,
                                          libraryService: widget.libraryService,
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.tune_rounded),
                                  tooltip: 'Ajustes y escáner',
                                ),
                              ],
                            ),
                          ),

                          // Buscador rápido animado
                          AnimatedCrossFade(
                            duration: const Duration(milliseconds: 180),
                            crossFadeState: _searchVisible
                                ? CrossFadeState.showFirst
                                : CrossFadeState.showSecond,
                            firstChild: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 2, 16, 10),
                              child: TextField(
                                controller: _searchController,
                                autofocus: _searchVisible,
                                onChanged: (val) =>
                                    setState(() => _query = val.trim().toLowerCase()),
                                decoration: InputDecoration(
                                  hintText:
                                      'Buscar canción, artista, álbum o carpeta...',
                                  prefixIcon: const Icon(Icons.search_rounded),
                                  suffixIcon: _query.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear_rounded),
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() => _query = '');
                                          },
                                        )
                                      : null,
                                ),
                              ),
                            ),
                            secondChild: const SizedBox.shrink(),
                          ),

                          // Pestañas limpias tipo píldora
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                            child: Container(
                              height: 44,
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? SonoraColors.darkSurfaceVariant
                                    : SonoraColors.lightSurfaceVariant,
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: TabBar(
                                controller: _tabController,
                                dividerColor: Colors.transparent,
                                indicatorSize: TabBarIndicatorSize.tab,
                                indicator: BoxDecoration(
                                  color: isDark
                                      ? SonoraColors.darkCard
                                      : SonoraColors.lightCard,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                labelColor: SonoraColors.accent,
                                unselectedLabelColor:
                                    theme.colorScheme.onSurfaceVariant,
                                labelStyle: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                                unselectedLabelStyle: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                                tabs: const [
                                  Tab(text: 'Canciones'),
                                  Tab(text: 'Carpetas'),
                                  Tab(text: 'Álbumes'),
                                  Tab(text: 'Listas'),
                                ],
                              ),
                            ),
                          ),

                          // Contenido de las 4 pestañas
                          Expanded(
                            child: ListenableBuilder(
                              listenable: Listenable.merge([
                                widget.libraryService,
                                widget.audioController,
                                widget.settingsService,
                              ]),
                              builder: (context, _) {
                                if (widget.libraryService.isScanning &&
                                    !widget.libraryService.hasScannedOnce) {
                                  return const Center(
                                    child: CircularProgressIndicator(
                                      color: SonoraColors.accent,
                                    ),
                                  );
                                }

                                final filteredTracks = _query.isEmpty
                                    ? widget.libraryService.tracks
                                    : widget.libraryService.tracks
                                        .where((t) =>
                                            t.title
                                                .toLowerCase()
                                                .contains(_query) ||
                                            t.artist
                                                .toLowerCase()
                                                .contains(_query) ||
                                            t.album
                                                .toLowerCase()
                                                .contains(_query))
                                        .toList(growable: false);

                                final filteredFolders = _query.isEmpty
                                    ? widget.libraryService.folders
                                    : widget.libraryService.folders
                                        .where((f) =>
                                            f.name
                                                .toLowerCase()
                                                .contains(_query) ||
                                            f.displayPath
                                                .toLowerCase()
                                                .contains(_query))
                                        .toList(growable: false);

                                final filteredAlbums = _query.isEmpty
                                    ? widget.libraryService.albums
                                    : widget.libraryService.albums
                                        .where((a) =>
                                            a.name
                                                .toLowerCase()
                                                .contains(_query) ||
                                            a.artist
                                                .toLowerCase()
                                                .contains(_query))
                                        .toList(growable: false);

                                final filteredPlaylists = _query.isEmpty
                                    ? widget.settingsService.playlists
                                    : widget.settingsService.playlists
                                        .where((p) => p.name
                                            .toLowerCase()
                                            .contains(_query))
                                        .toList(growable: false);

                                return TabBarView(
                                  controller: _tabController,
                                  children: [
                                    SongsTab(
                                      tracks: filteredTracks,
                                      audioController: widget.audioController,
                                      settingsService: widget.settingsService,
                                      onRefresh:
                                          widget.libraryService.scanLibrary,
                                    ),
                                    FoldersTab(
                                      folders: filteredFolders,
                                      audioController: widget.audioController,
                                      settingsService: widget.settingsService,
                                    ),
                                    AlbumsTab(
                                      albums: filteredAlbums,
                                      audioController: widget.audioController,
                                      settingsService: widget.settingsService,
                                    ),
                                    PlaylistsTab(
                                      playlists: filteredPlaylists,
                                      libraryService: widget.libraryService,
                                      audioController: widget.audioController,
                                      settingsService: widget.settingsService,
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),

                      // Mini-reproductor flotante en la parte inferior
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: MiniPlayer(
                          audioController: widget.audioController,
                          settingsService: widget.settingsService,
                          onExpand: () => NowPlayingScreen.open(
                            context,
                            audioController: widget.audioController,
                            settingsService: widget.settingsService,
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildPermissionView(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                color: SonoraColors.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.library_music_rounded,
                color: SonoraColors.accent,
                size: 38,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Acceso a tu música',
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              _permanentlyDenied
                  ? 'El permiso de audio está bloqueado en los ajustes del sistema. Actívalo para que Sonora pueda leer tus canciones locales.'
                  : 'Sonora necesita permiso para leer los archivos de audio almacenados en tu dispositivo. Todo funciona sin conexión y sin anuncios.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _requestPermissionAgain,
              style: FilledButton.styleFrom(
                backgroundColor: SonoraColors.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: Icon(
                _permanentlyDenied
                    ? Icons.settings_rounded
                    : Icons.check_circle_outline_rounded,
              ),
              label: Text(
                _permanentlyDenied ? 'Abrir ajustes' : 'Conceder permiso',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
