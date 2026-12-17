import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main.dart';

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