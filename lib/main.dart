import 'dart:convert';
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const MainApp(),
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          primary: Colors.green.shade700,
          secondary: Colors.green.shade500,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green.shade600,
            foregroundColor: Colors.white,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.green.shade800,
            side: BorderSide(color: Colors.green.shade600),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: Colors.green.shade800,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.green.shade700, width: 2),
          ),
          floatingLabelStyle: TextStyle(color: Colors.green.shade800),
          prefixIconColor: Colors.green.shade700,
        ),
      ),
    ),
  );
}

// =========================================================================
// SERVICIO DE IMAGEN (Bloque 1 y Bloque 2)
// =========================================================================
class ResultadoImagenProcesada {
  final Uint8List pngBytes;
  final int anchoOriginal;
  final int altoOriginal;
  final int anchoFinal;
  final int altoFinal;
  final bool fueRedimensionada;

  ResultadoImagenProcesada({
    required this.pngBytes,
    required this.anchoOriginal,
    required this.altoOriginal,
    required this.anchoFinal,
    required this.altoFinal,
    required this.fueRedimensionada,
  });
}

class ImagenService {
  static const int maxAnchoPermitido = 800;
  final ImagePicker _picker = ImagePicker();

  /// Selecciona una imagen JPEG desde galería/archivos (CE 3.b)
  Future<XFile?> seleccionarImagenJpeg() async {
    return _picker.pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: true,
    );
  }

  /// Obtiene ancho y alto originales de los bytes de una imagen
  Size obtenerDimensiones(Uint8List bytes) {
    final img.Image? decodificada = img.decodeImage(bytes);
    if (decodificada == null) {
      throw Exception('No se pudo leer la imagen.');
    }
    return Size(
      decodificada.width.toDouble(),
      decodificada.height.toDouble(),
    );
  }

  /// Redimensiona a máx. 800 px de ancho sin ampliar imágenes menores (CE 3.d)
  /// y convierte a PNG (CE 3.c)
  ResultadoImagenProcesada procesarYConvertirAPng(
    Uint8List bytesOriginales, {
    required bool aplicarLimite800,
  }) {
    final img.Image? original = img.decodeImage(bytesOriginales);
    if (original == null) {
      throw Exception('Formato de imagen no válido.');
    }

    final int anchoOrig = original.width;
    final int altoOrig = original.height;

    img.Image imagenTrabajo = original;
    bool redimensionada = false;

    // Solo reduce si el ancho supera 800 px; si es <= 800 px evita ampliaciones
    if (aplicarLimite800 && anchoOrig > maxAnchoPermitido) {
      final int nuevoAlto =
          ((altoOrig * maxAnchoPermitido) / anchoOrig).round();
      imagenTrabajo = img.copyResize(
        original,
        width: maxAnchoPermitido,
        height: nuevoAlto,
        interpolation: img.Interpolation.linear,
      );
      redimensionada = true;
    }

    final Uint8List pngBytes = Uint8List.fromList(img.encodePng(imagenTrabajo));

    return ResultadoImagenProcesada(
      pngBytes: pngBytes,
      anchoOriginal: anchoOrig,
      altoOriginal: altoOrig,
      anchoFinal: imagenTrabajo.width,
      altoFinal: imagenTrabajo.height,
      fueRedimensionada: redimensionada,
    );
  }

  /// Descarga bytes de red para poder procesarlos
  Future<Uint8List> descargarBytesDesdeUrl(String url) async {
    final respuesta = await http.get(Uri.parse(url));
    if (respuesta.statusCode != 200) {
      throw Exception('Error de red (${respuesta.statusCode})');
    }
    return respuesta.bodyBytes;
  }

  /// Descarga el archivo PNG resultante
  Future<void> descargarPng({
    required Uint8List pngBytes,
    required String nombreBase,
  }) async {
    final nombreLimpio = nombreBase
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_');

    await FileSaver.instance.saveFile(
      name: nombreLimpio.isEmpty ? 'receta_imagen' : nombreLimpio,
      bytes: pngBytes,
      ext: 'png',
      mimeType: MimeType.png,
    );
  }
}

// =========================================================================
// PANTALLA PRINCIPAL
// =========================================================================
class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<StatefulWidget> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  static const String _claveRecetas = 'recetas_kiwi_v1';

  List<Receta> recetas = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarRecetas();
  }

  Future<void> _cargarRecetas() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_claveRecetas);

    if (jsonString != null && jsonString.isNotEmpty) {
      final List<dynamic> listaDecodificada =
          jsonDecode(jsonString) as List<dynamic>;
      if (!mounted) return;
      setState(() {
        recetas = listaDecodificada
            .map((item) =>
                Receta.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
        _cargando = false;
      });
    } else {
      final iniciales = [
        Receta(
          titulo: 'Test',
          ingredientes: ['test 1', 'test 2'],
          procesos: ['paso 1', 'paso 2'],
          minutosPreparacion: 10,
          icono: Icons.restaurant,
          colorFondo: Colors.green.shade100,
        ),
      ];
      if (!mounted) return;
      setState(() {
        recetas = iniciales;
        _cargando = false;
      });
      await _guardarRecetas();
    }
  }

  Future<void> _guardarRecetas() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(recetas.map((r) => r.toJson()).toList());
    await prefs.setString(_claveRecetas, jsonString);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.green.shade300,
        title: const Text('Recetario kiwi'),
        actions: [
          IconButton(
            onPressed: _irADescubrir,
            icon: const Icon(Icons.search),
            tooltip: 'Descubrir Recetas',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _irAFormulario,
        tooltip: 'Añadir una nueva receta',
        backgroundColor: Colors.green.shade500,
        child: const Icon(Icons.add, color: Colors.black),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24.0),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              'Inserta tus recetas a continuación:',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8.0),
          Divider(
            color: Colors.green.shade500,
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 88.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: List.generate(
                        recetas.length,
                        (index) => TarjetaReceta(
                          receta: recetas[index],
                          onEditar: () => _editarReceta(index),
                          onEliminar: () => eliminarReceta(recetas[index]),
                          onVerDetalle: () => _irAVistaDetallada(index),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _irAFormulario() async {
    final nuevaReceta = await Navigator.push<Receta>(
      context,
      MaterialPageRoute(
        builder: (context) => const PantallaNuevaReceta(),
      ),
    );

    if (nuevaReceta != null) {
      setState(() {
        recetas.add(nuevaReceta);
      });
      await _guardarRecetas();
    }
  }

  Future<void> _irADescubrir() async {
    final recetaDescubierta = await Navigator.push<Receta>(
      context,
      MaterialPageRoute(
        builder: (context) => const PantallaDescubrirReceta(),
      ),
    );

    if (recetaDescubierta != null) {
      setState(() {
        recetas.add(recetaDescubierta);
      });
      await _guardarRecetas();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Receta añadida a tu recetario')),
        );
      }
    }
  }

  Future<void> _irAVistaDetallada(int index) async {
    final recetaActualizada = await Navigator.push<Receta>(
      context,
      MaterialPageRoute(
        builder: (context) => PantallaDetalleReceta(receta: recetas[index]),
      ),
    );

    if (recetaActualizada != null) {
      setState(() {
        recetas[index] = recetaActualizada;
      });
      await _guardarRecetas();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Imagen de la receta guardada')),
        );
      }
    }
  }

  Future<void> eliminarReceta(Receta receta) async {
    setState(() {
      recetas.remove(receta);
    });
    await _guardarRecetas();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Se ha eliminado correctamente la receta')),
    );
  }

  Future<void> _editarReceta(int index) async {
    final recetaActualizada = await Navigator.push<Receta>(
      context,
      MaterialPageRoute(
        builder: (context) => PantallaNuevaReceta(
          recetaInicial: recetas[index],
        ),
      ),
    );

    if (recetaActualizada != null) {
      setState(() {
        recetas[index] = recetaActualizada;
      });
      await _guardarRecetas();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Receta actualizada correctamente')),
        );
      }
    }
  }
}

// =========================================================================
// MODELO RECETA
// =========================================================================
class Receta {
  final String titulo;
  List<String> ingredientes;
  List<String> procesos;
  final IconData icono;
  final Color colorFondo;
  final int minutosPreparacion;
  final String? imagenUrl;
  final String? imagenBase64;

  Receta({
    required this.titulo,
    required this.ingredientes,
    required this.procesos,
    required this.icono,
    required this.colorFondo,
    required this.minutosPreparacion,
    this.imagenUrl,
    this.imagenBase64,
  });

  Receta copyWith({
    String? titulo,
    List<String>? ingredientes,
    List<String>? procesos,
    IconData? icono,
    Color? colorFondo,
    int? minutosPreparacion,
    String? imagenUrl,
    String? imagenBase64,
  }) {
    return Receta(
      titulo: titulo ?? this.titulo,
      ingredientes: ingredientes ?? this.ingredientes,
      procesos: procesos ?? this.procesos,
      icono: icono ?? this.icono,
      colorFondo: colorFondo ?? this.colorFondo,
      minutosPreparacion: minutosPreparacion ?? this.minutosPreparacion,
      imagenUrl: imagenUrl ?? this.imagenUrl,
      imagenBase64: imagenBase64 ?? this.imagenBase64,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'titulo': titulo,
      'ingredientes': ingredientes,
      'procesos': procesos,
      'iconoCodePoint': icono.codePoint,
      'iconoFontFamily': icono.fontFamily,
      'iconoFontPackage': icono.fontPackage,
      'colorFondo': colorFondo.toARGB32(),
      'minutosPreparacion': minutosPreparacion,
      'imagenUrl': imagenUrl,
      'imagenBase64': imagenBase64,
    };
  }

  factory Receta.fromJson(Map<String, dynamic> json) {
    return Receta(
      titulo: json['titulo'] as String? ?? '',
      ingredientes: List<String>.from(json['ingredientes'] as List? ?? const []),
      procesos: List<String>.from(json['procesos'] as List? ?? const []),
      icono: IconData(
        json['iconoCodePoint'] as int? ?? Icons.restaurant.codePoint,
        fontFamily: json['iconoFontFamily'] as String? ?? 'MaterialIcons',
        fontPackage: json['iconoFontPackage'] as String?,
      ),
      colorFondo: Color(
        json['colorFondo'] as int? ?? Colors.green.shade100.toARGB32(),
      ),
      minutosPreparacion: json['minutosPreparacion'] as int? ?? 10,
      imagenUrl: json['imagenUrl'] as String?,
      imagenBase64: json['imagenBase64'] as String?,
    );
  }

  void anadirIngrediente(String ingrediente) {
    ingredientes.add(ingrediente);
  }

  void eliminarIngrediente(String ingrediente) {
    ingredientes.remove(ingrediente);
  }
}

// =========================================================================
// TARJETA RECETA
// =========================================================================
class TarjetaReceta extends StatefulWidget {
  final Receta receta;
  final VoidCallback? onEditar;
  final VoidCallback? onEliminar;
  final VoidCallback? onVerDetalle;

  const TarjetaReceta({
    super.key,
    required this.receta,
    this.onEditar,
    this.onEliminar,
    this.onVerDetalle,
  });

  @override
  State<TarjetaReceta> createState() => _TarjetaRecetaState();
}

class _TarjetaRecetaState extends State<TarjetaReceta> {
  bool _mostrarIngredientes = false;
  bool _mostrarProcesos = false;

  @override
  Widget build(BuildContext context) {
    final receta = widget.receta;

    return Card(
      margin: const EdgeInsets.only(top: 14),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: receta.colorFondo,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(receta.icono, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    receta.titulo,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Desplegable de ingredientes
                  InkWell(
                    onTap: () {
                      setState(() {
                        _mostrarIngredientes = !_mostrarIngredientes;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Text(
                            'Ingredientes',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          Icon(
                            _mostrarIngredientes
                                ? Icons.expand_less
                                : Icons.expand_more,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_mostrarIngredientes)
                    ...receta.ingredientes.map(
                      (ingrediente) => Padding(
                        padding: const EdgeInsets.only(left: 8, top: 2),
                        child: Text('• $ingrediente'),
                      ),
                    ),

                  const SizedBox(height: 4),
                  const Divider(color: Color.fromARGB(255, 19, 43, 19)),

                  // Desplegable de pasos / procesos
                  InkWell(
                    onTap: () {
                      setState(() {
                        _mostrarProcesos = !_mostrarProcesos;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Text(
                            'Pasos',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          Icon(
                            _mostrarProcesos
                                ? Icons.expand_less
                                : Icons.expand_more,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_mostrarProcesos)
                    ...receta.procesos.map(
                      (paso) => Padding(
                        padding: const EdgeInsets.only(left: 8, top: 2),
                        child: Text('- $paso'),
                      ),
                    ),

                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Spacer(),
                      Text(
                        '${receta.minutosPreparacion} min',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                  if (widget.onEditar != null ||
                      widget.onEliminar != null ||
                      widget.onVerDetalle != null) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (widget.onEditar != null)
                          OutlinedButton.icon(
                            onPressed: widget.onEditar,
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Editar'),
                          ),
                        if (widget.onEliminar != null)
                          ElevatedButton.icon(
                            onPressed: widget.onEliminar,
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Eliminar receta'),
                          ),
                        if (widget.onVerDetalle != null)
                          IconButton(
                            onPressed: widget.onVerDetalle,
                            icon: const Icon(Icons.description_outlined),
                            tooltip: 'Ver detalle e imagen',
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================================
// PANTALLA DETALLE RECETA (SELECCIÓN JPEG, DIMENSIONES, 800PX Y PNG)
// =========================================================================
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

  /// Botón 1: Seleccionar imagen JPEG y mostrar dimensiones originales (CE 3.b)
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

  /// Botón 2: Redimensionar a máx. 800 px manteniendo proporción + convertir a PNG (CE 3.d y CE 3.c)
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

  /// Botón 3: Descargar en formato PNG
  Future<void> _descargarPng() async {
    if (_bytesActuales == null && _bytesOriginales == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay ninguna imagen para descargar')),
      );
      return;
    }

    setState(() => _procesando = true);

    try {
      // Garantiza que siempre se descargue en formato PNG válido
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
            // Barra inferior con los 3 botones solicitados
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

// =========================================================================
// PANTALLA FORMULARIO RECETA
// =========================================================================
class PantallaNuevaReceta extends StatefulWidget {
  final Receta? recetaInicial;

  const PantallaNuevaReceta({super.key, this.recetaInicial});

  @override
  State<PantallaNuevaReceta> createState() => _PantallaNuevaEstado();
}

class _PantallaNuevaEstado extends State<PantallaNuevaReceta> {
  final _formularioKey = GlobalKey<FormState>();

  late final TextEditingController _nombreController;
  late final TextEditingController _duracionController;
  late final List<TextEditingController> _ingredientesControllers;
  late final List<TextEditingController> _procesosControllers;

  @override
  void initState() {
    super.initState();
    final receta = widget.recetaInicial;

    _nombreController = TextEditingController(text: receta?.titulo ?? '');
    _duracionController = TextEditingController(
      text: receta != null ? receta.minutosPreparacion.toString() : '',
    );

    _ingredientesControllers = (receta != null && receta.ingredientes.isNotEmpty)
        ? receta.ingredientes
            .map((ing) => TextEditingController(text: ing))
            .toList()
        : [TextEditingController()];

    _procesosControllers = (receta != null && receta.procesos.isNotEmpty)
        ? receta.procesos
            .map((paso) => TextEditingController(text: paso))
            .toList()
        : [TextEditingController()];
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _duracionController.dispose();
    for (final c in _ingredientesControllers) {
      c.dispose();
    }
    for (final c in _procesosControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _validarYGuardar() {
    if (_formularioKey.currentState!.validate()) {
      final ingredientes = _ingredientesControllers
          .map((c) => c.text.trim())
          .where((texto) => texto.isNotEmpty)
          .toList();

      final procesos = _procesosControllers
          .map((c) => c.text.trim())
          .where((texto) => texto.isNotEmpty)
          .toList();

      final duracion = int.tryParse(_duracionController.text.trim()) ?? 10;

      final recetaResultado = Receta(
        titulo: _nombreController.text.trim(),
        minutosPreparacion: duracion,
        ingredientes: ingredientes,
        procesos: procesos,
        icono: widget.recetaInicial?.icono ?? Icons.restaurant,
        colorFondo: widget.recetaInicial?.colorFondo ?? Colors.green.shade100,
        imagenUrl: widget.recetaInicial?.imagenUrl,
        imagenBase64: widget.recetaInicial?.imagenBase64,
      );

      Navigator.pop(context, recetaResultado);
    }
  }

  Widget _construirSeccionDinamica({
    required String titulo,
    required String etiquetaCampo,
    required List<TextEditingController> controladores,
    required VoidCallback onAnadir,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          titulo,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        ...List.generate(controladores.length, (index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: controladores[index],
                    decoration: InputDecoration(
                      labelText: '$etiquetaCampo ${index + 1}',
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (index == 0 &&
                          (value == null || value.trim().isEmpty)) {
                        return 'Añade al menos un ${etiquetaCampo.toLowerCase()}';
                      }
                      return null;
                    },
                  ),
                ),
                if (controladores.length > 1) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        final eliminado = controladores.removeAt(index);
                        eliminado.dispose();
                      });
                    },
                    icon: const Icon(Icons.remove_circle_outline),
                    tooltip: 'Eliminar',
                  ),
                ],
              ],
            ),
          );
        }),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: onAnadir,
            icon: const Icon(Icons.add),
            label: Text('Añadir ${etiquetaCampo.toLowerCase()}'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.recetaInicial == null ? 'Insertar Receta' : 'Editar Receta',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        child: Form(
          key: _formularioKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Introduce a continuación los datos de la receta',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nombreController,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'El nombre es obligatorio';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              _construirSeccionDinamica(
                titulo: 'Ingredientes',
                etiquetaCampo: 'Ingrediente',
                controladores: _ingredientesControllers,
                onAnadir: () {
                  setState(() {
                    _ingredientesControllers.add(TextEditingController());
                  });
                },
              ),
              const SizedBox(height: 24),
              _construirSeccionDinamica(
                titulo: 'Procesos',
                etiquetaCampo: 'Paso',
                controladores: _procesosControllers,
                onAnadir: () {
                  setState(() {
                    _procesosControllers.add(TextEditingController());
                  });
                },
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _duracionController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Duración (minutos)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.timer),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Introduce la duración en minutos';
                  }
                  final minutos = int.tryParse(value.trim());
                  if (minutos == null) {
                    return 'No se permiten letras, solo números';
                  }
                  if (minutos <= 0) {
                    return 'La duración debe ser mayor a 0 minutos';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _validarYGuardar,
                icon: const Icon(Icons.save),
                label: Text(
                  widget.recetaInicial == null
                      ? 'Validar y guardar'
                      : 'Guardar cambios',
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar y volver'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================================
// PANTALLA DESCUBRIR RECETA
// =========================================================================
class PantallaDescubrirReceta extends StatefulWidget {
  const PantallaDescubrirReceta({super.key});

  @override
  State<PantallaDescubrirReceta> createState() =>
      _PantallaDescubrirRecetaState();
}

class _PantallaDescubrirRecetaState extends State<PantallaDescubrirReceta> {
  Receta? _recetaActual;
  String? _imagenUrl;
  String? _categoria;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _obtenerRecetaAleatoria();
  }

  Future<void> _obtenerRecetaAleatoria() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final url =
          Uri.parse('https://www.themealdb.com/api/json/v1/1/random.php');
      final respuesta = await http.get(url);

      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body) as Map<String, dynamic>;
        final listaMeals = datos['meals'] as List<dynamic>;
        final meal = listaMeals.first as Map<String, dynamic>;

        final List<String> ingredientes = [];
        for (int i = 1; i <= 20; i++) {
          final ing = (meal['strIngredient$i'] as String?)?.trim() ?? '';
          final medida = (meal['strMeasure$i'] as String?)?.trim() ?? '';
          if (ing.isNotEmpty) {
            ingredientes.add(medida.isNotEmpty ? '$ing ($medida)' : ing);
          }
        }

        final instruccionesRaw = meal['strInstructions'] as String? ?? '';
        final procesos = instruccionesRaw
            .split(RegExp(r'\r?\n'))
            .map((linea) => linea.trim())
            .where((linea) => linea.isNotEmpty)
            .toList();

        final urlFoto = meal['strMealThumb'] as String?;

        final recetaMapeada = Receta(
          titulo: meal['strMeal'] as String? ?? 'Receta sin nombre',
          ingredientes:
              ingredientes.isNotEmpty ? ingredientes : ['Sin ingredientes'],
          procesos: procesos.isNotEmpty ? procesos : ['Seguir preparación'],
          minutosPreparacion: 30,
          icono: Icons.public,
          colorFondo: Colors.green.shade200,
          imagenUrl: urlFoto,
        );

        if (!mounted) return;
        setState(() {
          _recetaActual = recetaMapeada;
          _imagenUrl = urlFoto;
          _categoria = meal['strCategory'] as String?;
          _cargando = false;
        });
      } else {
        throw Exception('Error del servidor: ${respuesta.statusCode}');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo cargar la receta. Revisa tu conexión.';
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.green.shade300,
        title: const Text('Descubrir Recetas'),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _obtenerRecetaAleatoria,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_imagenUrl != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  _imagenUrl!,
                                  height: 200,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            const SizedBox(height: 16),
                            Text(
                              _recetaActual!.titulo,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (_categoria != null) ...[
                              const SizedBox(height: 4),
                              Chip(
                                label: Text(_categoria!),
                                backgroundColor: Colors.green.shade100,
                              ),
                            ],
                            const SizedBox(height: 16),
                            const Text(
                              'Ingredientes:',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ..._recetaActual!.ingredientes.map(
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
                            ..._recetaActual!.procesos.map(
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
                      padding: const EdgeInsets.all(16),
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
                              onPressed: _obtenerRecetaAleatoria,
                              icon: const Icon(Icons.shuffle),
                              label: const Text('Otra receta'),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.pop(context, _recetaActual);
                              },
                              icon: const Icon(Icons.add),
                              label: const Text('Añadir'),
                              style: ElevatedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}