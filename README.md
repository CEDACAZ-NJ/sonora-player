# Sonora — Reproductor de Música Minimalista (Flutter / Android)

Reproductor de música local minimalista y ligero para Android, inspirado en la estética limpia y fluida de Pixel Play y Lark Player, optimizado para dispositivos de gama baja y media (sin anuncios ni procesos pesados).

## Características principales

- **Reproducción real en segundo plano**: Construido con `just_audio` y `just_audio_background` (`AudioServiceActivity`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK` y `WAKE_LOCK`) con controles en notificación y pantalla de bloqueo.
- **Permisos adaptativos**: Gestiona automáticamente `READ_MEDIA_AUDIO` y `POST_NOTIFICATIONS` en Android 13+ y `READ_EXTERNAL_STORAGE` en Android 12 e inferiores.
- **Escáner inteligente y filtro anti-WhatsApp**:
  - Excluye por defecto `.opus`, `.amr`, archivos `PTT-` y la carpeta `WhatsApp Voice Notes`.
  - Interruptor para ocultar audios menores a 30 segundos.
  - Selector de formatos permitidos (`MP3`, `M4A`, `WAV`, `FLAC`, `OGG`, `AAC`).
  - Selector de carpetas en modo **Excluir marcadas** o **Solo incluir marcadas**.
- **Biblioteca organizada**: Pestañas de **Canciones**, **Carpetas**, **Álbumes** y **Listas** (con Favoritas y listas personalizadas guardadas en `shared_preferences`), más buscador rápido.
- **Reproductor completo para una sola mano**: Play/Pause, Siguiente, Anterior, Aleatorio, Repetir (desactivado/todos/uno), barra de progreso interactiva, velocidad (`0.5x` a `2.0x`), temporizador de apagado y cola de reproducción.
- **Estética minimalista**: Modo claro blanco roto (`#F8F7F4`) y modo oscuro negro mate (`#121212`) con acentos naranja (`#E87A3E`) y mini-reproductor flotante con transición fluida.

## Compilación automática en la nube (GitHub Actions)

No necesitas compilar en tu PC:

1. Sube este proyecto a un repositorio en GitHub en la rama `main`.
2. GitHub Actions ejecutará automáticamente `.github/workflows/build-apk.yml`.
3. Al finalizar, entra a la pestaña **Actions** de tu repositorio, abre la ejecución más reciente y descarga el artifact **`sonora-release-apk`** (`app-release.apk`).
4. Instala el APK directamente en tu teléfono Android.
