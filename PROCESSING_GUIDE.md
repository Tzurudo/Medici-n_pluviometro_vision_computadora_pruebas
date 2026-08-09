# Guía de Procesamiento de Imágenes - Pluviómetro

## Descripción General

Este documento describe la arquitectura de procesamiento de imágenes implementada para detectar:
1. **Marcadores ArUco** - para calibración y referencia
2. **Tapas del pluviómetro** - para medir la distancia
3. **Nivel de agua** - calculado a partir de la distancia entre tapas

## Estructura de Servicios

### `image_processor.dart`
Servicio principal que orquesta el procesamiento completo de la imagen.

**Clases principales:**
- `ImageProcessor`: Orquestador principal
- `ArucoMarker`: Representación del marcador ArUco detectado
- `BottleCap`: Representación de las tapas detectadas
- `WaterLevelResult`: Resultado final con mediciones y confianza

**Métodos clave:**
```dart
// Detectar marcador ArUco
Future<ArucoMarker?> detectAruco(Uint8List imageData)

// Detectar tapas por color
Future<List<BottleCap>> detectCaps(Uint8List imageData)

// Procesar imagen completa
Future<WaterLevelResult> processImage(Uint8List imageData)

// Validar alineación de tapas (90 grados)
bool validateCapAlignment(BottleCap topCap, BottleCap bottomCap)
```

### `calibration_config.dart`
Configuración centralizada de parámetros de calibración.

**Parámetros configurables:**
- `arucoSizeMm`: Tamaño del marcador ArUco en mm (default: 50.0)
- `pluviometerHeightMm`: Altura total del pluviómetro (default: 300.0)
- `capDistanceMm`: Distancia entre tapas (default: 250.0)
- `colorTolerance`: Tolerancia para detección de color (0-255)
- `minCapRadius` / `maxCapRadius`: Rango de radio de tapas en píxeles
- `angleToleranceDegrees`: Tolerancia para validación vertical

### `aruco_processor.dart`
Utilidades para procesamiento con OpenCV (placeholders para integración real).

**Procesamiento disponible:**
- Detección de ArUco markers
- Operaciones morfológicas (erode, dilate)
- Detección de círculos (Hough Circle)
- Detección de contornos
- Detección de bordes (Canny)
- Conversión de espacios de color (RGB→HSV)
- Mascaras de color binarias
- Corrección de perspectiva

## Flujo de Procesamiento

```
Captura de Imagen
       ↓
┌─────────────────────┐
│ Detección de ArUco  │ → ArucoMarker (calibración)
└─────────────────────┘
       ↓
┌─────────────────────┐
│ Detección de Tapas  │ → [BottleCap superior, inferior]
│ (por color rojo)    │
└─────────────────────┘
       ↓
┌──────────────────────────────────┐
│ Cálculo de Distancia             │
│ topCap.center - bottomCap.center  │
└──────────────────────────────────┘
       ↓
┌──────────────────────────────────┐
│ Calibración con ArUco            │
│ pixelsPerMm = aruco.size / 50mm  │
└──────────────────────────────────┘
       ↓
┌──────────────────────────────────┐
│ Cálculo de Nivel de Agua         │
│ waterLevel = distance / pixelsPerMm
└──────────────────────────────────┘
       ↓
WaterLevelResult (con confianza)
```

## Integración con OpenCV

### Requerimientos
Para producción, necesitas integrar `opencv_dart`:

```bash
flutter pub add opencv_dart
```

### Instalación por Plataforma

#### Android
Agrega a `android/build.gradle`:
```gradle
dependencies {
    implementation 'org.opencv:opencv-android:4.5.0'
}
```

#### iOS
Agrega a `ios/Podfile`:
```ruby
pod 'OpenCV', '4.5.0'
```

#### Web
No se soporta directamente. Usar WebAssembly:
```bash
flutter pub add flutter_opencv_wasm
```

### Implementación de Métodos OpenCV

Reemplaza los placeholders en `aruco_processor.dart`:

```dart
// Ejemplo: Detección de ArUco
import 'package:opencv_dart/opencv_dart.dart' as cv;

Future<List<ArucoDetection>> detectArucoMarkers(Uint8List imageData) async {
  final mat = cv.imdecode(imageData, cv.IMREAD_COLOR);
  
  final arucoDict = cv.aruco.getPredefinedDictionary(
    cv.aruco.DictMarkerType.DICT_6X6_250,
  );
  
  final markers = cv.aruco.detectMarkers(
    mat,
    arucoDict,
    detectorParams: cv.aruco.getDetectorParameters(),
  );
  
  // Procesar resultados...
  return detections;
}
```

## Detección de Tapas (Color)

### Estrategia Actual
La detección de tapas usa características simples:
1. **Filtrado por color**: Busca píxeles rojos (R > 100, G < 100, B < 100)
2. **Clustering**: Agrupa píxeles cercanos (distancia < 20px)
3. **Validación**: Filtra clusters por radio mínimo/máximo

### Mejoras Futuras
Para mayor robustez, implementa:

```dart
// 1. Conversión a HSV (mejor que RGB para colores)
Mat hsv = cv.cvtColor(mat, cv.COLOR_BGR2HSV);

// 2. Rango de color en HSV
Mat mask = cv.inRange(
  hsv,
  cv.Scalar(0, 100, 100),    // Rojo mínimo
  cv.Scalar(10, 255, 255),   // Rojo máximo
);

// 3. Operaciones morfológicas
Mat kernel = cv.getStructuringElement(cv.MORPH_ELLIPSE, cv.Size(5, 5));
Mat cleaned = cv.morphologyEx(mask, cv.MORPH_CLOSE, kernel);

// 4. Detección de contornos
List<VecPoint> contours = cv.findContours(cleaned, cv.RETR_TREE, cv.CHAIN_APPROX_SIMPLE);

// 5. Fitear círculos a contornos
for (var contour in contours) {
  final circle = cv.minEnclosingCircle(contour);
  // Usar circle.center y circle.radius
}
```

## Cálculos de Distancia y Calibración

### Sin ArUco (Fallback)
```
waterLevelMm = distancePixels × 0.5  // Factor empírico
```

### Con ArUco (Recomendado)
```
1. Obtener tamaño del ArUco en píxeles
2. pixelsPerMm = arucoPixels / 50mm  (50mm es tamaño estándar)
3. waterLevelMm = distancePixels / pixelsPerMm
```

### Validación de Ángulo
Se valida que las tapas estén aproximadamente verticales (90°):
```
ángulo = atan2(bottomY - topY, bottomX - topX)
desviación = |ángulo - 90°|
válido = desviación < tolerancia (default: 30°)
```

## Métricas de Confianza

La confianza se calcula como:
- **Con ArUco**: 0.9 (calibración precisa)
- **Sin ArUco**: 0.5 (estimación)
- **Error de detección**: 0.0

## Testing y Validación

### Casos de Prueba
1. Imagen con ambas tapas visibles y ArUco
2. Imagen con ambas tapas pero sin ArUco
3. Imagen con solo una tapa
4. Imagen con tapas ladeadas > 30°
5. Imagen con iluminación deficiente

### Métricas a Medir
- Precisión de detección (% de casos correctos)
- Error en medición de distancia (en píxeles)
- Tiempo de procesamiento por imagen
- Confianza reportada vs error real

## Performance

### Optimizaciones Recomendadas
1. **Redimensionar imagen** antes de procesamiento (max 720p)
2. **Usar grayscale** para operaciones que no requieran color
3. **Procesamiento en Isolate** para no bloquear UI
4. **Caché de configuración** de calibración

### Tiempos Esperados
- Detección de ArUco: 100-200ms
- Detección de tapas: 50-100ms
- Cálculos: < 10ms
- **Total**: ~200-300ms por imagen

## Referencias

- [OpenCV ArUco](https://docs.opencv.org/master/d5/dae/tutorial_aruco_detection.html)
- [OpenCV Hough Circle](https://docs.opencv.org/master/dd/d1a/group__imgproc__feature.html#gadf1dda7eed82352491e97ee5ff250c07)
- [opencv_dart GitHub](https://github.com/rainyl/opencv_dart)
- [ArUco Markers](https://www.uco.es/vision3d/index.php/en/51-research/109-aruco-markers-library)
