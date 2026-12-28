import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora_player/models/equalizer_models.dart';
import 'package:sonora_player/models/track.dart';
import 'package:sonora_player/services/lyrics_service.dart';
import 'package:sonora_player/services/sonora_audio_handler.dart';
import 'package:sonora_player/theme/app_theme.dart';

Track _track(int id) => Track(
      id: id,
      title: 'Track $id',
      artist: 'Artist $id',
      album: 'Album',
      albumId: 1,
      uri: 'content://media/external/audio/media/$id',
      filePath: '/storage/emulated/0/Music/track_$id.mp3',
      fileName: 'track_$id.mp3',
      folderPath: '/storage/emulated/0/Music',
      extension: 'mp3',
      durationMs: 180000,
      sizeBytes: 3 * 1024 * 1024,
    );

void main() {
  group('Dynamic shuffle queue', () {
    test('Mantiene pista actual en índice 0 y conserva todos los elementos', () {
      final original = List.generate(10, (i) => _track(i + 1));
      final current = original[4]; // Track 5

      final shuffled1 = SonoraAudioHandler.buildShuffledQueue(
        original,
        current,
        Random(42),
      );
      final shuffled2 = SonoraAudioHandler.buildShuffledQueue(
        original,
        current,
        Random(99),
      );

      expect(shuffled1.length, original.length);
      expect(shuffled1.first.id, current.id);
      expect(shuffled2.first.id, current.id);
      expect(shuffled1.map((t) => t.id).toSet(), original.map((t) => t.id).toSet());
      expect(
        shuffled1.map((t) => t.id).toList(),
        isNot(equals(shuffled2.map((t) => t.id).toList())),
      );
    });
  });

  group('Offline lyrics parser', () {
    test('Parsea .lrc sincronizado con múltiples marcas, ordena y resuelve línea activa', () {
      const sampleLrc = '''
[ti:Demo Song]
[ar:Sonora]
[00:10.50][00:30.00]Coro repetido
[00:02.00]Primera línea
[00:15.25]Segunda línea
''';
      final data = LyricsService.parseLyricsText(
        sampleLrc,
        sourceLabel: 'Archivo .lrc',
      );

      expect(data, isNotNull);
      expect(data!.isSynced, isTrue);
      expect(data.lines.length, 4);
      expect(data.lines[0].text, 'Primera línea');
      expect(data.lines[1].text, 'Coro repetido');
      expect(data.lines[2].text, 'Segunda línea');
      expect(data.lines[3].text, 'Coro repetido');

      expect(data.activeLineIndex(const Duration(seconds: 1)), -1);
      expect(data.activeLineIndex(const Duration(seconds: 5)), 0);
      expect(data.activeLineIndex(const Duration(seconds: 12)), 1);
      expect(data.activeLineIndex(const Duration(seconds: 20)), 2);
      expect(data.activeLineIndex(const Duration(seconds: 35)), 3);
    });

    test('Decodifica frame binario ID3v2.3 USLT en UTF-8', () {
      // Payload USLT: encoding=3 (UTF-8), lang="spa", descriptor="" + 0x00, texto
      final textBytes = utf8.encode('Hola mundo desde ID3');
      final payload = <int>[3, 0x73, 0x70, 0x61, 0x00, ...textBytes];
      final frameSize = payload.length;

      final frame = <int>[
        0x55, 0x53, 0x4C, 0x54, // "USLT"
        (frameSize >> 24) & 0xFF,
        (frameSize >> 16) & 0xFF,
        (frameSize >> 8) & 0xFF,
        frameSize & 0xFF,
        0, 0, // flags
        ...payload,
      ];

      final tagSize = frame.length;
      final id3 = Uint8List.fromList([
        0x49, 0x44, 0x33, // "ID3"
        3, 0, // v2.3
        0, // flags
        (tagSize >> 21) & 0x7F,
        (tagSize >> 14) & 0x7F,
        (tagSize >> 7) & 0x7F,
        tagSize & 0x7F,
        ...frame,
      ]);

      final extracted = LyricsService.parseId3v2Uslt(id3);
      expect(extracted, 'Hola mundo desde ID3');
    });
  });

  group('Equalizer presets & centralized theme', () {
    test('Escala presets de 5 bandas dentro de los límites del dispositivo', () {
      final bass = EqualizerPreset.bassBoost.gainsInDecibels(
        bandCount: 5,
        minDb: -15,
        maxDb: 15,
      );
      expect(bass.length, 5);
      expect(bass.first, greaterThan(0));
      for (final g in bass) {
        expect(g, inInclusiveRange(-15.0, 15.0));
      }
    });

    test('Tema centralizado aplica paleta base y fallback limpio de Material You', () {
      final lightTheme = SonoraTheme.build(
        brightness: Brightness.light,
        palette: SonoraPalette.sonoraBase,
        useDynamicSystemColor: true,
        systemAccentColor: null, // Fallback cuando el dispositivo no soporta Material You
      );
      expect(lightTheme.colorScheme.primary, SonoraBaseTokens.cobre);
      expect(lightTheme.scaffoldBackgroundColor, SonoraBaseTokens.marfil);
      expect(lightTheme.extension<SonoraThemeExtension>(), isNotNull);

      final darkTheme = SonoraTheme.build(
        brightness: Brightness.dark,
        palette: SonoraPalette.sonoraBase,
      );
      expect(darkTheme.scaffoldBackgroundColor, SonoraBaseTokens.carbon);
    });
  });
}
