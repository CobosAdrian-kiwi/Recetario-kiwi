import 'dart:typed_data';
import 'dart:ui';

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

  Future<XFile?> seleccionarImagenJpeg() async {
    return _picker.pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: true,
    );
  }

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

  Future<Uint8List> descargarBytesDesdeUrl(String url) async {
    final respuesta = await http.get(Uri.parse(url));
    if (respuesta.statusCode != 200) {
      throw Exception('Error de red (${respuesta.statusCode})');
    }
    return respuesta.bodyBytes;
  }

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