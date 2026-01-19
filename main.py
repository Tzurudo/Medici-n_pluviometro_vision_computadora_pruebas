import cv2
import numpy as np
from collections import deque
import time
import os

cap = cv2.VideoCapture(2)

# ===============================
# PARAMETROS
# ===============================
ANGLE_TOL = 0.5
LEVEL_STEP = 2          # pixeles por tecla
HISTORY = deque(maxlen=10)

SAVE_DIR = "capturas"
os.makedirs(SAVE_DIR, exist_ok=True)

manual_offset = 0
freeze = False
frame_count = 0

while True:
    ret, frame = cap.read()
    if not ret:
        break

    h, w, _ = frame.shape
    gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)

    # ===============================
    # MOLDE CENTRAL (TIPO APP BANCARIA)
    # ===============================
    roi_w = int(w * 0.25)
    roi_h = int(h * 0.7)
    roi_x = w//2 - roi_w//2
    roi_y = h//2 - roi_h//2

    cv2.rectangle(frame,
                  (roi_x, roi_y),
                  (roi_x + roi_w, roi_y + roi_h),
                  (180,180,180), 2)

    roi_gray = gray[roi_y:roi_y+roi_h, roi_x:roi_x+roi_w]

    scale_ok = False
    vertical_ok = False
    auto_level_y = None

    # ===============================
    # DETECCION DE ESCALA
    # ===============================
    th = cv2.adaptiveThreshold(
        roi_gray, 255,
        cv2.ADAPTIVE_THRESH_MEAN_C,
        cv2.THRESH_BINARY_INV,
        15, 5
    )

    kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (3, 25))
    morph = cv2.morphologyEx(th, cv2.MORPH_CLOSE, kernel)

    contours, _ = cv2.findContours(
        morph, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE
    )

    if contours:
        scale = max(contours, key=lambda c: cv2.boundingRect(c)[3])
        x, y, w_box, h_box = cv2.boundingRect(scale)

        if h_box > roi_h * 0.6:
            scale_ok = True
            gx = roi_x + x
            gy = roi_y + y

            cv2.rectangle(frame,
                          (gx, gy),
                          (gx + w_box, gy + h_box),
                          (0,255,255), 2)

            # ===============================
            # LINEA VERTICAL (AUTOMATICA)
            # ===============================
            center_x = gx + w_box // 2
            cv2.line(frame,
                     (center_x, roi_y),
                     (center_x, roi_y + roi_h),
                     (0,255,0), 2)

            # ===============================
            # VERIFICAR VERTICALIDAD
            # ===============================
            scale_roi = roi_gray[y:y+h_box, x:x+w_box]
            edges = cv2.Canny(scale_roi, 50, 150)
            lines = cv2.HoughLines(edges, 1, np.pi/180, 100)

            if lines is not None:
                angles = []
                for rho, theta in lines[:,0]:
                    deg = theta * 180 / np.pi
                    if 80 < deg < 100:
                        angles.append(deg)

                if angles and abs(np.mean(angles) - 90) < ANGLE_TOL:
                    vertical_ok = True

            # ===============================
            # DETECCION AUTOMATICA DEL NIVEL
            # ===============================
            if vertical_ok:
                blur = cv2.GaussianBlur(scale_roi, (5,5), 0)
                sobel = cv2.Sobel(blur, cv2.CV_64F, 0, 1, ksize=3)
                energy = np.sum(np.abs(sobel), axis=1)

                if energy.max() > 0.3 * np.mean(energy):
                    y_level = np.argmax(energy)
                    HISTORY.append(y_level)
                    auto_level_y = int(np.mean(HISTORY))

    # ===============================
    # LINEA HORIZONTAL (ASISTIDA)
    # ===============================
    if auto_level_y is not None:
        final_y = auto_level_y + manual_offset
        global_y = gy + final_y

        cv2.line(frame,
                 (gx, global_y),
                 (gx + w_box, global_y),
                 (0,0,255), 2)

    # ===============================
    # ESTADO DEL SISTEMA
    # ===============================
    if not scale_ok:
        status = "Coloque la escala dentro del marco"
        color = (0,0,255)
    elif not vertical_ok:
        status = "Ajuste vertical"
        color = (0,165,255)
    else:
        status = "Ajuste nivel y presione ENTER"
        color = (0,255,0)

    cv2.putText(frame,
                status,
                (20, 30),
                cv2.FONT_HERSHEY_SIMPLEX,
                0.8,
                color,
                2)

    cv2.imshow("Sistema de Medicion Asistida", frame)

    # ===============================
    # CONTROLES
    # ===============================
    key = cv2.waitKey(1) & 0xFF

    if key == 27:  # ESC
        break

    elif key == 81:  # ←
        manual_offset -= LEVEL_STEP

    elif key == 83:  # →
        manual_offset += LEVEL_STEP

    elif key == 13 and vertical_ok and auto_level_y is not None:
        ts = time.strftime("%Y%m%d_%H%M%S")
        filename = f"{SAVE_DIR}/medicion_{ts}.png"

        info = f"Offset_px: {manual_offset}"
        saved = frame.copy()
        cv2.putText(saved,
                    info,
                    (20, h-20),
                    cv2.FONT_HERSHEY_SIMPLEX,
                    0.7,
                    (255,255,255),
                    2)

        cv2.imwrite(filename, saved)
        print(f"[OK] Captura guardada: {filename}")

        manual_offset = 0
        HISTORY.clear()

cap.release()
cv2.destroyAllWindows()
