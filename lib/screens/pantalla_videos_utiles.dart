import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

// PANTALLA DE VÍDEOS ÚTILES

class PantallaVideosUtiles extends StatefulWidget {
  const PantallaVideosUtiles({super.key});

  @override
  State<PantallaVideosUtiles> createState() => _PantallaVideosUtilesState();
}

class _PantallaVideosUtilesState extends State<PantallaVideosUtiles> {
  // 1. ATRIBUTOS
  // Vídeo local, declarado como recurso en pubspec.yaml.
  final VideoPlayerController _controlador =
      VideoPlayerController.asset('assets/video/videoplayback.mp4');

  // Mensaje de error para el usuario.
  String _error = '';

  // 2. INICIALIZACIÓN DE LA PANTALLA
  @override
  void initState() {
    super.initState();
    _controlador.addListener(_actualizarPantalla);
    _inicializarVideo();
  }

  // 3. INICIALIZACIÓN DEL VÍDEO
  Future<void> _inicializarVideo() async {
    try {
      await _controlador.initialize();
      _actualizarPantalla();
    } catch (e) {
      _mostrarError(e);
    }
  }

  // 4. RECEPCIÓN DE NOTIFICACIONES
  void _actualizarPantalla() {
    if (!mounted) return;
    setState(() {});
  }

  // 5. REPRODUCIR O PAUSAR
  Future<void> _reproducirOPausar() async {
    try {
      if (_controlador.value.isPlaying) {
        await _controlador.pause();
      } else {
        await _controlador.play();
      }
    } catch (e) {
      _mostrarError(e);
    }
  }

  // 6. GESTIÓN DE ERRORES
  void _mostrarError(Object e) {
    debugPrint('Error de vídeo: $e');
    if (!mounted) return;
    setState(() {
      _error = 'No se ha podido realizar la operación de vídeo.';
    });
  }

  // 7. LIBERACIÓN DE RECURSOS
  @override
  void dispose() {
    _controlador.removeListener(_actualizarPantalla);
    _controlador.dispose();
    super.dispose();
  }

  // 8. CONSTRUCCIÓN DE LA INTERFAZ
  @override
  Widget build(BuildContext context) {
    final VideoPlayerValue informacion = _controlador.value;

    final bool preparado = informacion.isInitialized;
    final bool reproduciendo = informacion.isPlaying;
    final bool hayError = _error.isNotEmpty || informacion.hasError;

    // 9. TEXTOS Y CONTROLES
    final String textoEstado;

    if (informacion.isCompleted) {
      textoEstado = 'Estado: finalizado';
    } else if (reproduciendo) {
      textoEstado = 'Estado: reproduciendo';
    } else {
      textoEstado = 'Estado: en pausa / preparado';
    }

    // 10. INTERFAZ GRÁFICA
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.green.shade300,
        title: const Text('Vídeos útiles'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'video_ejemplo.mp4',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                // Error, indicador de carga o vídeo.
                if (hayError)
                  const Text(
                    'Error al reproducir el vídeo.',
                    style: TextStyle(color: Colors.red),
                  )
                else if (!preparado)
                  const CircularProgressIndicator()
                else ...[
                  AspectRatio(
                    aspectRatio: informacion.aspectRatio,
                    child: VideoPlayer(_controlador),
                  ),
                  const SizedBox(height: 16),
                  Text(textoEstado),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _reproducirOPausar,
                    icon: Icon(
                      reproduciendo ? Icons.pause : Icons.play_arrow,
                    ),
                    label: Text(reproduciendo ? 'Pausar' : 'Reproducir'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}