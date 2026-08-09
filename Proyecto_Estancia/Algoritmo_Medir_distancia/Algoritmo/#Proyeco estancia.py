#Proyeco estancia. Mejoramiento de pluviometros 
'''
Integrantes
Josue Ramires Benitez
Fernando Daniel Kotex
Antonio de Jesus Perez Vidal
'''

from ultralytics import YOLO  
import cv2 
import numpy as np

#Ruta del modelo previemnet entrenado
ruta_modelo = r"D:\Mecatronica_A\Estancia\Algoritmo_Medir_distancia\Pluviometro_DTR.v3i.yolov8\runs\segment\train6\weights\best.pt"
ruta_imagen = r"D:\Mecatronica_A\Estancia\Algoritmo_Medir_distancia\Pluviometro_DTR.v3i.yolov8\IMG_Aruco_Prueba.png"  # <-- Cambia esto por tu imagen

#Propiedades del aruco para su funcionamiento
model = YOLO(ruta_modelo)
diccionario = cv2.aruco.getPredefinedDictionary(cv2.aruco.DICT_4X4_100)
parametros = cv2.aruco.DetectorParameters()
detectar_aruco = cv2.aruco.ArucoDetector(diccionario, parametros)

#Imagen cargada
frame = cv2.imread(ruta_imagen)

#Detección del aruco
esquinas, marcador, _ = detectar_aruco.detectMarkers(frame)
proporcion_cm = None

if marcador is not None and len(esquinas) > 0:
    cv2.aruco.drawDetectedMarkers(frame, esquinas, marcador)
    esquinas_aruco = esquinas[0][0]
    lado_pixeles = np.linalg.norm(esquinas_aruco[0] - esquinas_aruco[1])
    proporcion_cm = lado_pixeles / 7.5  #Tamaño real del aruco
    print(f"Escala calculada: {proporcion_cm:.2f} px/cm")

#Yolo
resultados = model(frame, imgsz=640, conf=0.50)
puntos_y = []

for resultado in resultados:
    boxes = resultado.boxes
    for box in boxes:
        #Se calcula el centro del objeto 
        x1, y1, x2, y2 = box.xyxy[0].cpu().numpy()
        cx = int((x1 + x2) / 2)
        cy = int((y1 + y2) / 2)
        puntos_y.append(cy)
        cv2.circle(frame, (cx, cy), 5, (0, 255, 0), -1)

#Se mide la distancia entre el punto superior e inferior
if len(puntos_y) >= 2 and proporcion_cm:
    puntos_y.sort()
    y_superior = puntos_y[0]
    y_inferior = puntos_y[-1]

    distancia_px = abs(y_inferior - y_superior)
    distancia_cm = distancia_px / proporcion_cm

    #Se dibuja el resultado
    cv2.line(frame, (frame.shape[1]//2, y_superior), (frame.shape[1]//2, y_inferior), (255, 0, 255), 3)
    cv2.putText(frame, f"Distancia: {distancia_cm:.2f} cm", (frame.shape[1]//2 + 10, (y_superior + y_inferior) // 2), 
                cv2.FONT_HERSHEY_SIMPLEX, 0.8, (255, 0, 255), 2)

#Mostrar resultado
cv2.imshow("Medicion en Imagen", frame)
cv2.waitKey(0) 
cv2.destroyAllWindows()