import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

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

  /// Selecciona una imagen JPEG desde galería/archivos
  Future<XFile?> seleccionarImagenJpeg() async {
    return _picker.pickImage(
      source: ImageSource.gallery,
      // En algunas plataformas el filtro de tipo ayuda a priorizar JPEG
      requestFullMetadata: true,
    );
  }

  /// Decodifica bytes y devuelve sus dimensiones originales
  img.Image? decodificarImagen(Uint8List bytes) {
    return img.decodeImage(bytes);
  }

  /// Redimensiona (si ancho > 800 px, sin ampliar si es <= 800 px) y convierte a PNG
  ResultadoImagenProcesada procesarYConvertirAPng(
    Uint8List bytesOriginales, {
    required bool aplicarLimite800,
  }) {
    final img.Image? original = img.decodeImage(bytesOriginales);
    if (original == null) {
      throw Exception('No se pudo decodificar la imagen seleccionada.');
    }

    final int anchoOrig = original.width;
    final int altoOrig = original.height;

    img.Image imagenTrabajo = original;
    bool redimensionada = false;

    // Evita ampliaciones innecesarias: solo reduce si anchoOrig > 800
    if (aplicarLimite800 && anchoOrig > maxAnchoPermitido) {
      final int nuevoAlto = ((altoOrig * maxAnchoPermitido) / anchoOrig).round();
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

  /// Descarga bytes PNG con el nombre indicado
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

  /// Descarga una imagen desde URL y la convierte a PNG
  Future<Uint8List> descargarYConvertirUrlAPng(String url) async {
    final respuesta = await http.get(Uri.parse(url));
    if (respuesta.statusCode != 200) {
      throw Exception('Error al descargar imagen de red (${respuesta.statusCode})');
    }
    final decodificada = img.decodeImage(respuesta.bodyBytes);
    if (decodificada == null) {
      throw Exception('No se pudo leer la imagen descargada.');
    }
    return Uint8List.fromList(img.encodePng(decodificada));
  }
}