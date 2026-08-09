# 📚 Ejemplos de Código - Servicios de Procesamiento de Imágenes

Este documento contiene ejemplos completos y funcionales de cómo usar los servicios:
- `ImageProcessor`
- `ArucoCVProcessor`
- `CalibrationConfig`

---

## ✅ EJEMPLO 1: Procesamiento Básico de Imagen

Procesa una imagen y obtiene el nivel de agua con configuración por defecto.

```dart
import 'dart:typed_data';
import 'services/image_processor.dart';

class BasicImageProcessingExample {
  Future<void> processImageBasic(Uint8List imageData) async {
    final processor = ImageProcessor();
    
    final result = await processor.processImage(imageData);
    
    print('Estado: ${result.message}');
    print('Confianza: ${(result.confidence! * 100).toStringAsFixed(1)}%');
    
    if (result.waterLevel != null) {
      print('Nivel de agua: ${result.waterLevel?.toStringAsFixed(2)} mm');
    }
  }
}
```

---

## ✅ EJEMPLO 2: Procesamiento con Configuración Personalizada

Procesa imagen con parámetros específicos de tu pluviómetro.

```dart
import 'services/calibration_config.dart';
import 'services/image_processor.dart';

class CustomConfigExample {
  Future<void> processWithCustomConfig(Uint8List imageData) async {
    // Crear configuración personalizada
    final customConfig = CalibrationConfig(
      arucoSizeMm: 45.0,        // Tu ArUco tiene 45mm
      pluviometerHeightMm: 250.0, // Tu pluvió tiene 250mm de altura
      capDistanceMm: 200.0,     // Las tapas están a 200mm
      colorTolerance: 50,       // Más tolerancia si iluminación es variable
      minCapRadius: 15.0,       // Radio mínimo de tapa detectada
      maxCapRadius: 120.0,      // Radio máximo
      angleToleranceDegrees: 45.0, // Más tolerancia si captura es inclinada
    );
    
    print('Configuración personalizada:');
    print(customConfig);
    
    // Usar con el procesador
    final processor = ImageProcessor();
    final result = await processor.processImage(imageData);
    
    print('Resultado: ${result.message}');
  }
}
```

---

## ✅ EJEMPLO 3: Detección Paso a Paso

Procesa imagen paso a paso para ver cada detección individual.

```dart
import 'services/image_processor.dart';
import 'dart:typed_data';

class StepByStepDetectionExample {
  Future<void> detectStep(Uint8List imageData) async {
    final processor = ImageProcessor();
    
    print('=== PASO 1: Detectar ArUco ===');
    final aruco = await processor.detectAruco(imageData);
    
    if (aruco != null) {
      print('✓ ArUco encontrado: ID=${aruco.id}');
      print('  Centro: ${aruco.center}');
      print('  Tamaño en píxeles: ${aruco.markerSize}');
    } else {
      print('✗ No se detectó ArUco');
    }
    
    print('\\n=== PASO 2: Detectar Tapas ===');
    final caps = await processor.detectCaps(imageData);
    print('Tapas encontradas: ${caps.length}');
    
    for (int i = 0; i < caps.length; i++) {
      final cap = caps[i];
      print('  Tapa $i: Centro=${cap.center}, Radio=${cap.radius.toStringAsFixed(2)}');
    }
    
    print('\\n=== PASO 3: Calcular Distancia ===');
    if (caps.length >= 2) {
      final topCap = caps[0];
      final bottomCap = caps[1];
      
      final dx = topCap.center.$1 - bottomCap.center.$1;
      final dy = topCap.center.$2 - bottomCap.center.$2;
      final distance = (dx * dx + dy * dy).toDouble().sqrt();
      
      print('Distancia entre tapas: ${distance.toStringAsFixed(2)} píxeles');
      
      // Validar alineación
      final isAligned = processor.validateCapAlignment(topCap, bottomCap);
      print('Alineación vertical válida: $isAligned');
    }
    
    print('\\n=== PASO 4: Resultado Final ===');
    final result = await processor.processImage(imageData);
    print(resultToString(result));
  }
  
  String resultToString(WaterLevelResult result) {
    final buffer = StringBuffer()
      ..writeln('Mensaje: ${result.message}')
      ..writeln('Confianza: ${(result.confidence! * 100).toStringAsFixed(1)}%');
    
    if (result.waterLevel != null) {
      buffer.writeln('Nivel de agua: ${result.waterLevel?.toStringAsFixed(2)} mm');
    }
    
    return buffer.toString();
  }
}
```

---

## ✅ EJEMPLO 4: Validación de Resultado

Valida si el resultado es confiable antes de usar la medición.

```dart
import 'services/image_processor.dart';
import 'dart:math';

class ResultValidationExample {
  bool isResultValid(WaterLevelResult result) {
    // Verificar que se detectaron ambas tapas
    if (result.topCap == null || result.bottomCap == null) {
      print('✗ Error: No se detectaron ambas tapas');
      return false;
    }
    
    // Verificar que hay una medición
    if (result.waterLevel == null) {
      print('✗ Error: No hay medición de nivel');
      return false;
    }
    
    // Verificar confianza mínima
    if (result.confidence! < 0.5) {
      print('✗ Advertencia: Confianza muy baja (${(result.confidence! * 100).toStringAsFixed(1)}%)');
    }
    
    // Verificar que el nivel es razonable
    if (result.waterLevel! < 0 || result.waterLevel! > 300) {
      print('✗ Error: Medición fuera de rango (${result.waterLevel} mm)');
      return false;
    }
    
    // Verificar alineación de tapas
    final isAligned = _validateAlignment(result);
    if (!isAligned) {
      print('⚠️ Advertencia: Tapas pueden estar ladeadas');
    }
    
    print('✓ Resultado válido');
    return true;
  }
  
  bool _validateAlignment(WaterLevelResult result) {
    if (result.topCap == null || result.bottomCap == null) return false;
    
    final dx = result.topCap!.center.$1 - result.bottomCap!.center.$1;
    final dy = result.topCap!.center.$2 - result.bottomCap!.center.$2;
    
    final angleRad = dy.atan2(dx);
    final angleDeg = angleRad * 180 / 3.14159265359;
    
    final angleFromVertical = (angleDeg.abs() - 90).abs();
    return angleFromVertical < 30;
  }
}
```

---

## ✅ EJEMPLO 5: Comparación de Múltiples Mediciones

Compara varias mediciones para obtener un promedio más confiable.

```dart
import 'services/image_processor.dart';

class MeasurementComparisonExample {
  WaterLevelResult compareMultipleMeasurements(
    List<WaterLevelResult> measurements,
  ) {
    print('=== Análisis de Múltiples Mediciones ===');
    print('Total de mediciones: ${measurements.length}');
    
    // Filtrar solo resultados válidos
    final validMeasurements = measurements
        .where((m) => m.waterLevel != null && m.confidence! > 0.5)
        .toList();
    
    print('Mediciones válidas: ${validMeasurements.length}');
    
    if (validMeasurements.isEmpty) {
      return WaterLevelResult(
        message: 'No hay mediciones válidas',
        confidence: 0.0,
      );
    }
    
    // Calcular promedio
    final levels = validMeasurements
        .map((m) => m.waterLevel!)
        .toList();
    final average = levels.reduce((a, b) => a + b) / levels.length;
    
    // Calcular desviación estándar
    final variance = levels.fold(0.0, (sum, level) {
      return sum + ((level - average) * (level - average));
    }) / levels.length;
    
    final stdDev = sqrt(variance);
    
    print('Promedio: ${average.toStringAsFixed(2)} mm');
    print('Desv. Estándar: ${stdDev.toStringAsFixed(2)} mm');
    
    // Calcular confianza según varianza
    double confidence = 0.9 - (stdDev / 100).clamp(0.0, 0.4);
    if (validMeasurements.every((m) => m.arucoMarker != null)) {
      confidence = 0.95;
    }
    
    return WaterLevelResult(
      waterLevel: average,
      confidence: confidence,
      message: 'Promedio de ${validMeasurements.length} mediciones',
    );
  }
}
```

---

## ✅ EJEMPLO 6: Exportar Resultados

Exporta resultados en diferentes formatos (JSON, CSV, Report).

```dart
import 'services/image_processor.dart';

class ExportResultsExample {
  String toJSON(WaterLevelResult result) {
    return '''{
  "timestamp": "${DateTime.now().toIso8601String()}",
  "waterLevel": ${result.waterLevel},
  "confidence": ${result.confidence},
  "message": "${result.message}",
  "hasAruco": ${result.arucoMarker != null},
  "topCapDetected": ${result.topCap != null},
  "bottomCapDetected": ${result.bottomCap != null},
  "distancePixels": ${result.distanceInPixels}
}''';
  }
  
  String toCSV(List<WaterLevelResult> results) {
    final buffer = StringBuffer()
      ..writeln('timestamp,waterLevel,confidence,hasAruco');
    
    for (final result in results) {
      final timestamp = DateTime.now().toIso8601String();
      final level = result.waterLevel ?? 'N/A';
      final confidence = result.confidence ?? 0;
      final hasAruco = result.arucoMarker != null ? 'true' : 'false';
      
      buffer.writeln('$timestamp,$level,$confidence,$hasAruco');
    }
    
    return buffer.toString();
  }
  
  String toReport(WaterLevelResult result) {
    final buffer = StringBuffer()
      ..writeln('=== REPORTE DE MEDICIÓN ===')
      ..writeln('Fecha: ${DateTime.now()}')
      ..writeln('Nivel de agua: ${result.waterLevel?.toStringAsFixed(2)} mm')
      ..writeln('Confianza: ${(result.confidence! * 100).toStringAsFixed(1)}%')
      ..writeln('Estado: ${result.message}')
      ..writeln('')
      ..writeln('Detalles:')
      ..writeln('  ArUco detectado: ${result.arucoMarker != null}')
      ..writeln('  Tapa superior: ${result.topCap != null}')
      ..writeln('  Tapa inferior: ${result.bottomCap != null}')
      ..writeln('  Distancia: ${result.distanceInPixels?.toStringAsFixed(2)} px');
    
    return buffer.toString();
  }
}
```

---

## 🎯 Cómo Usar en tu Aplicación

### En PreviewScreen o tu pantalla de procesamiento:

```dart
// Procesar imagen básica
final processor = ImageProcessor();
final result = await processor.processImage(imageBytes);

// Con configuración personalizada
final config = CalibrationConfig(arucoSizeMm: 45.0);
// (Nota: actualmente usa defaults, requiere pasar config a processImage)

// Validar resultado
final validator = ResultValidationExample();
if (validator.isResultValid(result)) {
  print('Medición confiable: ${result.waterLevel} mm');
}

// Exportar
final exporter = ExportResultsExample();
final jsonOutput = exporter.toJSON(result);
final reportOutput = exporter.toReport(result);
```

---

## 📝 Notas Importantes

- Todos los ejemplos usan `Uint8List` para datos de imagen
- Los tiempos de procesamiento típicos son 200-300ms por imagen
- La precisión mejora significativamente con detección de ArUco
- Se recomienda procesar en un Isolate para no bloquear UI

---

**Últimas actualizaciones**: 25 de febrero de 2026

// ============================================================================
// EJEMPLO 2: Procesamiento con Configuración Personalizada
// ============================================================================

class CustomConfigExample {
  /// Procesa imagen con parámetros específicos de tu pluviómetro
  Future<void> processWithCustomConfig(Uint8List imageData) async {
    // Crear configuración personalizada
    final customConfig = CalibrationConfig(
      arucoSizeMm: 45.0, // Tu ArUco tiene 45mm
      pluviometerHeightMm: 250.0, // Tu pluvió tiene 250mm de altura
      capDistanceMm: 200.0, // Las tapas están a 200mm
      colorTolerance: 50, // Más tolerancia si iluminación es variable
      minCapRadius: 15.0, // Radio mínimo de tapa detectada
      maxCapRadius: 120.0, // Radio máximo
      angleToleranceDegrees: 45.0, // Más tolerancia si captura es inclinada
    );

    print('Configuración personalizada:');
    print(customConfig);

    // Usar con el procesador
    final processor = ImageProcessor();
    final result = await processor.processImage(imageData);

    print('Resultado: ${result.message}');
  }
}

// ============================================================================
// EJEMPLO 3: Detección Por Separado (Pasos Individuales)
// ============================================================================

class StepByStepDetectionExample {
  /// Procesa imagen paso a paso para ver cada detección
  Future<void> detectStep(Uint8List imageData) async {
    final processor = ImageProcessor();

    print('=== PASO 1: Detectar ArUco ===');
    final aruco = await processor.detectAruco(imageData);

    if (aruco != null) {
      print('✓ ArUco encontrado: ID=${aruco.id}');
      print('  Centro: ${aruco.center}');
      print('  Tamaño en píxeles: ${aruco.markerSize}');
    } else {
      print('✗ No se detectó ArUco');
    }

    print('\n=== PASO 2: Detectar Tapas ===');
    final caps = await processor.detectCaps(imageData);
    print('Tapas encontradas: ${caps.length}');

    for (int i = 0; i < caps.length; i++) {
      final cap = caps[i];
      print(
        '  Tapa $i: Centro=${cap.center}, Radio=${cap.radius.toStringAsFixed(2)}',
      );
    }

    print('\n=== PASO 3: Calcular Distancia ===');
    if (caps.length >= 2) {
      final topCap = caps[0];
      final bottomCap = caps[1];

      final dx = topCap.center.$1 - bottomCap.center.$1;
      final dy = topCap.center.$2 - bottomCap.center.$2;
      final distance = (dx * dx + dy * dy).toDouble().sqrt();

      print('Distancia entre tapas: ${distance.toStringAsFixed(2)} píxeles');

      // Validar alineación
      final isAligned = processor.validateCapAlignment(topCap, bottomCap);
      print('Alineación vertical válida: $isAligned');
    }

    print('\n=== PASO 4: Resultado Final ===');
    final result = await processor.processImage(imageData);
    print(_resultToString(result));
  }

  String _resultToString(WaterLevelResult result) {
    final buffer = StringBuffer()
      ..writeln('Mensaje: ${result.message}')
      ..writeln('Confianza: ${(result.confidence! * 100).toStringAsFixed(1)}%');

    if (result.waterLevel != null) {
      buffer.writeln(
        'Nivel de agua: ${result.waterLevel?.toStringAsFixed(2)} mm',
      );
    }

    return buffer.toString();
  }
}

// ============================================================================
// EJEMPLO 4: Procesamiento con OpenCV Avanzado (After Integration)
// ============================================================================

class AdvancedOpenCVExample {
  /// Ejemplo de pipeline avanzado (requiere opencv_dart implementado)
  Future<void> advancedProcessing(Uint8List imageData) async {
    final config = CalibrationConfig();
    final cvProcessor = ArucoCVProcessor(config: config);

    print('=== Pipeline Avanzado de OpenCV ===\n');

    // Paso 1: Detección de ArUco
    print('1. Detectando marcadores ArUco...');
    final arucos = await cvProcessor.detectArucoMarkers(imageData);
    print('   Encontrados: ${arucos.length} marcadores');

    // Paso 2: Detección de círculos (para tapas)
    print('2. Detectando círculos (tapas)...');
    final circles = await cvProcessor.detectCircles(
      imageData,
      minRadius: 10,
      maxRadius: 150,
    );
    print('   Encontrados: ${circles.length} círculos');

    // Paso 3: Conversión a HSV para mejor detección de color
    print('3. Convirtiendo a espacio HSV...');
    final hsvImage = await cvProcessor.rgbToHsv(imageData);
    print('   Conversión completada');

    // Paso 4: Crear máscara de color rojo
    print('4. Creando máscara de color rojo...');
    final redMask = await cvProcessor.createColorMask(
      hsvImage,
      colorMin: 0,
      colorMax: 255,
    );
    print('   Máscara creada');

    // Paso 5: Operaciones morfológicas
    print('5. Aplicando operaciones morfológicas...');
    final cleaned = await cvProcessor.applyMorphologicalOperations(
      redMask,
      kernelSize: 5,
      iterations: 2,
    );
    print('   Limpieza completada');

    // Paso 6: Detección de contornos
    print('6. Detectando contornos...');
    final contours = await cvProcessor.detectContours(
      cleaned,
      areaThreshold: 50.0,
    );
    print('   Encontrados: ${contours.length} contornos');

    print('\n✓ Pipeline completado exitosamente');
  }
}

// ============================================================================
// EJEMPLO 5: Validación de Resultado
// ============================================================================

class ResultValidationExample {
  /// Valida si el resultado es confiable
  bool isResultValid(WaterLevelResult result) {
    // Verificar que se detectaron ambas tapas
    if (result.topCap == null || result.bottomCap == null) {
      print('✗ Error: No se detectaron ambas tapas');
      return false;
    }

    // Verificar que hay una medición
    if (result.waterLevel == null) {
      print('✗ Error: No hay medición de nivel');
      return false;
    }

    // Verificar confianza mínima
    if (result.confidence! < 0.5) {
      print(
        '✗ Advertencia: Confianza muy baja (${(result.confidence! * 100).toStringAsFixed(1)}%)',
      );
      // En este caso, podrías permitir o rechazar
    }

    // Verificar que el nivel es razonable (entre 0 y altura máxima)
    if (result.waterLevel! < 0 || result.waterLevel! > 300) {
      print('✗ Error: Medición fuera de rango (${result.waterLevel} mm)');
      return false;
    }

    // Verificar alineación de tapas
    final isAligned = _validateAlignment(result);
    if (!isAligned) {
      print('⚠️ Advertencia: Tapas pueden estar ladeadas');
    }

    print('✓ Resultado válido');
    return true;
  }

  bool _validateAlignment(WaterLevelResult result) {
    if (result.topCap == null || result.bottomCap == null) return false;

    // Calcular ángulo entre tapas
    final dx = result.topCap!.center.$1 - result.bottomCap!.center.$1;
    final dy = result.topCap!.center.$2 - result.bottomCap!.center.$2;

    final angleRad = dy.atan2(dx);
    final angleDeg = angleRad * 180 / 3.14159265359;

    // Debería estar aproximadamente vertical (90 grados)
    final angleFromVertical = (angleDeg.abs() - 90).abs();

    return angleFromVertical < 30; // Tolerancia de 30 grados
  }
}

// ============================================================================
// EJEMPLO 6: Comparación de Mediciones
// ============================================================================

class MeasurementComparisonExample {
  /// Compara múltiples mediciones para obtener promedio confiable
  WaterLevelResult compareMultipleMeasurements(
    List<WaterLevelResult> measurements,
  ) {
    print('=== Análisis de Múltiples Mediciones ===');
    print('Total de mediciones: ${measurements.length}');

    // Filtrar solo resultados válidos
    final validMeasurements = measurements
        .where((m) => m.waterLevel != null && m.confidence! > 0.5)
        .toList();

    print('Mediciones válidas: ${validMeasurements.length}');

    if (validMeasurements.isEmpty) {
      return WaterLevelResult(
        message: 'No hay mediciones válidas',
        confidence: 0.0,
      );
    }

    // Calcular promedio y desviación estándar
    final levels = validMeasurements.map((m) => m.waterLevel!).toList();
    final average = levels.reduce((a, b) => a + b) / levels.length;

    final variance =
        levels.fold(0.0, (sum, level) {
          return sum + ((level - average) * (level - average));
        }) /
        levels.length;

    final stdDev = variance.sqrt();

    print('Promedio: ${average.toStringAsFixed(2)} mm');
    print('Desv. Estándar: ${stdDev.toStringAsFixed(2)} mm');

    // Calcular confianza según varianza
    double confidence = 0.9 - (stdDev / 100).clamp(0.0, 0.4);
    if (validMeasurements.every((m) => m.arucoMarker != null)) {
      confidence = 0.95; // Máxima confianza si todos usan ArUco
    }

    return WaterLevelResult(
      waterLevel: average,
      confidence: confidence,
      message:
          'Promedio de $validMeasurements mediciones: ${average.toStringAsFixed(2)} mm',
    );
  }
}

// ============================================================================
// EJEMPLO 7: Exportar Resultados
// ============================================================================

class ExportResultsExample {
  /// Exporta resultados en diferentes formatos

  String toJSON(WaterLevelResult result) {
    return '''{
  "timestamp": "${DateTime.now().toIso8601String()}",
  "waterLevel": ${result.waterLevel},
  "confidence": ${result.confidence},
  "message": "${result.message}",
  "hasAruco": ${result.arucoMarker != null},
  "topCapDetected": ${result.topCap != null},
  "bottomCapDetected": ${result.bottomCap != null},
  "distancePixels": ${result.distanceInPixels}
}''';
  }

  String toCSV(List<WaterLevelResult> results) {
    final buffer = StringBuffer()
      ..writeln('timestamp,waterLevel,confidence,hasAruco');

    for (final result in results) {
      final timestamp = DateTime.now().toIso8601String();
      final level = result.waterLevel ?? 'N/A';
      final confidence = result.confidence ?? 0;
      final hasAruco = result.arucoMarker != null ? 'true' : 'false';

      buffer.writeln('$timestamp,$level,$confidence,$hasAruco');
    }

    return buffer.toString();
  }

  String toReport(WaterLevelResult result) {
    final buffer = StringBuffer()
      ..writeln('=== REPORTE DE MEDICIÓN ===')
      ..writeln('Fecha: ${DateTime.now()}')
      ..writeln('Nivel de agua: ${result.waterLevel?.toStringAsFixed(2)} mm')
      ..writeln('Confianza: ${(result.confidence! * 100).toStringAsFixed(1)}%')
      ..writeln('Estado: ${result.message}')
      ..writeln('')
      ..writeln('Detalles:')
      ..writeln('  ArUco detectado: ${result.arucoMarker != null}')
      ..writeln('  Tapa superior: ${result.topCap != null}')
      ..writeln('  Tapa inferior: ${result.bottomCap != null}')
      ..writeln(
        '  Distancia: ${result.distanceInPixels?.toStringAsFixed(2)} px',
      );

    return buffer.toString();
  }
}

// ============================================================================
// CÓMO USAR ESTOS EJEMPLOS EN TU CÓDIGO
// ============================================================================

/*

// En tu StatefulWidget (ej: PreviewScreen):

class ExampleUsage {
  Future<void> demoBasicUsage(Uint8List imageData) async {
    // Ejemplo 1: Procesamiento básico
    final example1 = BasicImageProcessingExample();
    await example1.processImageBasic(imageData);
    
    // Ejemplo 2: Configuración personalizada
    final example2 = CustomConfigExample();
    await example2.processWithCustomConfig(imageData);
    
    // Ejemplo 3: Paso a paso
    final example3 = StepByStepDetectionExample();
    await example3.detectStep(imageData);
    
    // Ejemplo 5: Validación
    final processor = ImageProcessor();
    final result = await processor.processImage(imageData);
    final example5 = ResultValidationExample();
    final isValid = example5.isResultValid(result);
    
    // Ejemplo 7: Exportar
    final example7 = ExportResultsExample();
    print(example7.toJSON(result));
    print(example7.toReport(result));
  }
}

*/
