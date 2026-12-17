import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../main.dart';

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