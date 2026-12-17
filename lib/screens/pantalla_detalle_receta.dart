import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../main.dart';
import '../services/imagen_service.dart';

class PantallaDetalleReceta extends StatefulWidget {
  final Receta receta;

  const PantallaDetalleReceta({super.key, required this.receta});

  @override
  State<PantallaDetalleReceta> createState() => _PantallaDetalleRecetaState();
}

class _PantallaDetalleRecetaState extends State<PantallaDetalleReceta> {
  final ImagenService _imagenService = ImagenService();

  late Receta _receta;
  Uint8List? _bytesOriginales;
  Uint8List? _bytesActuales;

  int? _anchoOriginal;
  int? _altoOriginal;
  int? _anchoActual;
  int? _altoActual;
  String _estadoImagen = 'Sin imagen cargada';
  bool _procesando = false;
  bool _huboCambios = false;

  @override
  void initState() {
    super.initState();
    _receta = widget.receta;
    _inicializarImagenExistente();
  }

  Future<void> _inicializarImagenExistente() async {
    if (_receta.imagenBase64 != null) {
      try {
        final bytes = base64Decode(_receta.imagenBase64!);
        final dims = _imagenService.obtenerDimensiones(bytes);
        setState(() {
          _bytesOriginales = bytes;
          _bytesActuales = bytes;
          _anchoOriginal = dims.width.toInt();
          _altoOriginal = dims.height.toInt();
          _anchoActual = dims.width.toInt();
          _altoActual = dims.height.toInt();
          _estadoImagen = 'Formato: PNG guardado';
        });
      } catch (_) {}
    } else if (_receta.imagenUrl != null && _receta.imagenUrl!.isNotEmpty) {
      setState(() => _procesando = true);
      try {
        final bytes =
            await _imagenService.descargarBytesDesdeUrl(_receta.imagenUrl!);
        final dims = _imagenService.obtenerDimensiones(bytes);
        if (!mounted) return;
        setState(() {
          _bytesOriginales = bytes;
          _bytesActuales = bytes;
          _anchoOriginal = dims.width.toInt();
          _altoOriginal = dims.height.toInt();
          _anchoActual = dims.width.toInt();
          _altoActual = dims.height.toInt();
          _estadoImagen = 'Imagen de red (original)';
        });
      } catch (_) {
        if (mounted) {
          setState(() => _estadoImagen = 'Imagen externa (URL)');
        }
      } finally {
        if (mounted) setState(() => _procesando = false);
      }
    }
  }

  Future<void> _seleccionarImagenJpeg() async {
    final XFile? archivo = await _imagenService.seleccionarImagenJpeg();
    if (archivo == null) return;

    setState(() => _procesando = true);

    try {
      final bytes = await archivo.readAsBytes();
      final dims = _imagenService.obtenerDimensiones(bytes);

      if (!mounted) return;
      setState(() {
        _bytesOriginales = bytes;
        _bytesActuales = bytes;
        _anchoOriginal = dims.width.toInt();
        _altoOriginal = dims.height.toInt();
        _anchoActual = dims.width.toInt();
        _altoActual = dims.height.toInt();
        _estadoImagen = 'Original seleccionada (${archivo.name})';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar JPEG: $e')),
      );
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Future<void> _redimensionarYConvertirAPng() async {
    if (_bytesOriginales == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona primero una imagen')),
      );
      return;
    }

    setState(() => _procesando = true);

    try {
      final resultado = _imagenService.procesarYConvertirAPng(
        _bytesOriginales!,
        aplicarLimite800: true,
      );

      final String base64Png = base64Encode(resultado.pngBytes);

      if (!mounted) return;
      setState(() {
        _bytesActuales = resultado.pngBytes;
        _anchoOriginal = resultado.anchoOriginal;
        _altoOriginal = resultado.altoOriginal;
        _anchoActual = resultado.anchoFinal;
        _altoActual = resultado.altoFinal;
        _receta = _receta.copyWith(imagenBase64: base64Png);
        _huboCambios = true;
        _estadoImagen = resultado.fueRedimensionada
            ? 'Redimensionada a 800 px de ancho y convertida a PNG'
            : 'Ancho <= 800 px (sin ampliar) y convertida a PNG';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_estadoImagen)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al procesar imagen: $e')),
      );
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Future<void> _descargarPng() async {
    if (_bytesActuales == null && _bytesOriginales == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay ninguna imagen para descargar')),
      );
      return;
    }

    setState(() => _procesando = true);

    try {
      final resultado = _imagenService.procesarYConvertirAPng(
        _bytesActuales ?? _bytesOriginales!,
        aplicarLimite800: false,
      );

      await _imagenService.descargarPng(
        pngBytes: resultado.pngBytes,
        nombreBase: _receta.titulo,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Imagen PNG descargada correctamente')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al descargar PNG: $e')),
      );
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Widget _construirVisorImagen() {
    if (_bytesActuales != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(
          _bytesActuales!,
          height: 220,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      );
    }

    if (_receta.imagenUrl != null && _receta.imagenUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          _receta.imagenUrl!,
          height: 220,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      );
    }

    return Container(
      height: 180,
      width: double.infinity,
      decoration: BoxDecoration(
        color: _receta.colorFondo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade400, width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(_receta.icono, size: 48, color: Colors.green.shade800),
          const SizedBox(height: 8),
          Text(
            'Sin imagen seleccionada',
            style: TextStyle(
              color: Colors.green.shade900,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirPanelDimensiones() {
    final String textoOriginal = (_anchoOriginal != null && _altoOriginal != null)
        ? '$_anchoOriginal × $_altoOriginal px'
        : '—';

    final String textoActual = (_anchoActual != null && _altoActual != null)
        ? '$_anchoActual × $_altoActual px'
        : '—';

    final String relacionAspecto =
        (_anchoActual != null && _altoActual != null && _altoActual! > 0)
            ? (_anchoActual! / _altoActual!).toStringAsFixed(2)
            : '—';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.green.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dimensiones originales: $textoOriginal',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'Dimensiones actuales: $textoActual  (Proporción: $relacionAspecto)',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            _estadoImagen,
            style: TextStyle(fontSize: 13, color: Colors.green.shade900),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool tieneImagen =
        _bytesActuales != null || _bytesOriginales != null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.pop(context, _huboCambios ? _receta : null);
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.green.shade300,
          title: const Text('Detalle de Receta'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () =>
                Navigator.pop(context, _huboCambios ? _receta : null),
          ),
        ),
        body: Column(
          children: [
            if (_procesando) const LinearProgressIndicator(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _construirVisorImagen(),
                    const SizedBox(height: 10),
                    _construirPanelDimensiones(),
                    const SizedBox(height: 16),
                    Text(
                      _receta.titulo,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Chip(
                      avatar: const Icon(Icons.timer, size: 18),
                      label: Text('${_receta.minutosPreparacion} min'),
                      backgroundColor: Colors.green.shade100,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Ingredientes:',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._receta.ingredientes.map(
                      (ing) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('• $ing'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Pasos:',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._receta.procesos.map(
                      (paso) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text('- $paso'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _procesando ? null : _seleccionarImagenJpeg,
                      icon: const Icon(Icons.upload_file, size: 18),
                      label: const Text(
                        'Subir JPEG',
                        textAlign: TextAlign.center,
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: (_procesando || !tieneImagen)
                          ? null
                          : _redimensionarYConvertirAPng,
                      icon: const Icon(Icons.photo_size_select_large, size: 18),
                      label: const Text(
                        '800px + PNG',
                        textAlign: TextAlign.center,
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed:
                          (_procesando || !tieneImagen) ? null : _descargarPng,
                      icon: const Icon(Icons.download, size: 18),
                      label: const Text(
                        'Descargar PNG',
                        textAlign: TextAlign.center,
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}