import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/pantalla_descubrir_receta.dart';
import 'screens/pantalla_detalle_receta.dart';
import 'screens/pantalla_nueva_receta.dart';
import 'screens/pantalla_videos_utiles.dart';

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
          IconButton(
            onPressed: _irAVideos,
            icon: const Icon(Icons.video_collection),
            tooltip: 'Vídeos Útiles',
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

  Future<void> _irAVideos() async {
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => const PantallaVideosUtiles(),
    ),
  );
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