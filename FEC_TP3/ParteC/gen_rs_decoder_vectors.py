"""Genera los archivos de prueba para los módulos RTL usando los vectores de la Parte B."""

from pathlib import Path
import sys


carpeta_script = Path(__file__).resolve().parent
carpeta_parte_b = carpeta_script.parent / "ParteB"

if carpeta_parte_b.is_dir():
    sys.path.insert(0, str(carpeta_parte_b))
else:
    carpeta_parte_b = Path(r"C:\Users\angie\GitHub\FEC26\FEC_TP3\ParteB")
    sys.path.insert(0, str(carpeta_parte_b))

from GF import GF


if len(sys.argv) > 1:
    archivo_origen = Path(sys.argv[1])
else:
    archivo_origen = carpeta_parte_b / "vectores_prueba_rtl.txt"

campo = GF(8, 0x1D)


def resolver_ri_bm(sindrome):
    """Calcula el localizador y omega_h con el algoritmo riBM."""
    localizador = [1] + [0] * 8
    auxiliar_b = [1] + [0] * 8
    delta = sindrome[:]
    theta = sindrome[:]
    gamma = 1
    k = 0

    for _ in range(16):
        discrepancia = delta[0]

        nuevo_localizador = [
            campo.mul(gamma, localizador[i])
            ^ (campo.mul(discrepancia, auxiliar_b[i - 1]) if i else 0)
            for i in range(9)
        ]

        nuevo_delta = [
            campo.mul(gamma, delta[i + 1] if i < 15 else 0)
            ^ campo.mul(discrepancia, theta[i])
            for i in range(16)
        ]

        if discrepancia and k >= 0:
            nuevo_auxiliar_b = localizador[:]
            nuevo_theta = [delta[i + 1] if i < 15 else 0 for i in range(16)]
            nueva_gamma = discrepancia
            nuevo_k = -k - 1
        else:
            nuevo_auxiliar_b = [auxiliar_b[i - 1] if i else 0 for i in range(9)]
            nuevo_theta = theta[:]
            nueva_gamma = gamma
            nuevo_k = k + 1

        localizador = nuevo_localizador
        auxiliar_b = nuevo_auxiliar_b
        delta = nuevo_delta
        theta = nuevo_theta
        gamma = nueva_gamma
        k = nuevo_k

    return localizador, delta[:8]


def empaquetar_coeficientes(coeficientes):
    """Guarda cada coeficiente en un byte, empezando por el de grado cero."""
    return sum(valor << (8 * i) for i, valor in enumerate(coeficientes))


def multiplicar_polinomios(polinomio_a, polinomio_b, largo):
    """Multiplica dos polinomios en GF(256) y devuelve los primeros términos."""
    resultado = [0] * largo

    for i, coef_a in enumerate(polinomio_a):
        for j, coef_b in enumerate(polinomio_b):
            if i + j < largo:
                resultado[i + j] ^= campo.mul(coef_a, coef_b)

    return resultado


filas = []
with archivo_origen.open(encoding="utf-8") as archivo:
    for linea in archivo:
        campos = linea.split()
        if campos and not campos[0].startswith("#"):
            filas.append(campos)

vectores_decoder = []
vectores_sindrome = []
vectores_kes = []
vectores_chien = []

for campos in filas:
    rx_texto, mensaje_texto, error_texto, sindrome_texto, lambda_texto, omega_texto = campos[:6]
    corregido, no_corregible, id_caso = map(int, campos[6:9])

    palabra_recibida = int(rx_texto, 16)
    sindrome_entero = int(sindrome_texto, 16)
    sindrome = [(sindrome_entero >> (8 * i)) & 0xFF for i in range(16)]
    localizador, omega_h = resolver_ri_bm(sindrome)

    # Compara los resultados riBM con los coeficientes de referencia de la Parte B.
    hay_referencia = lambda_texto != "-" and omega_texto != "-"
    lambda_referencia = int(lambda_texto, 16) if hay_referencia else 0
    omega_referencia = int(omega_texto, 16) if hay_referencia else 0

    if hay_referencia:
        escala = localizador[0]
        coeficientes_lambda_ref = [(lambda_referencia >> (8 * i)) & 0xFF for i in range(9)]
        coeficientes_omega_ref = [(omega_referencia >> (8 * i)) & 0xFF for i in range(8)]

        assert escala != 0
        assert all(
            localizador[i] == campo.mul(escala, coeficientes_lambda_ref[i])
            for i in range(9)
        ), id_caso

        producto = multiplicar_polinomios(localizador, sindrome, 24)
        assert all(
            producto[i] == campo.mul(escala, coeficientes_omega_ref[i])
            for i in range(8)
        ), id_caso
        assert omega_h == producto[16:24], id_caso

    patron_error = 0 if error_texto == "-" else int(error_texto, 16)
    mensaje = 0 if mensaje_texto == "-" else int(mensaje_texto, 16)
    valor_lambda = empaquetar_coeficientes(localizador)
    valor_omega_h = empaquetar_coeficientes(omega_h)

    vectores_decoder.append(
        (id_caso << 930)
        | (no_corregible << 929)
        | (corregido << 928)
        | (patron_error << 576)
        | (mensaje << 352)
        | palabra_recibida
    )
    vectores_sindrome.append((sindrome_entero << 352) | palabra_recibida)
    vectores_kes.append(
        (id_caso << 265)
        | (int(hay_referencia) << 264)
        | (omega_referencia << 200)
        | (lambda_referencia << 128)
        | sindrome_entero
    )
    vectores_chien.append(
        (id_caso << 489)
        | (no_corregible << 488)
        | (valor_lambda << 416)
        | (valor_omega_h << 352)
        | patron_error
    )


def guardar_mem(nombre_archivo, valores, cantidad_digitos):
    """Escribe los vectores en hexadecimal para que los lea el banco RTL."""
    ruta_archivo = carpeta_script / nombre_archivo
    contenido = "\n".join(f"{valor:0{cantidad_digitos}X}" for valor in valores)
    ruta_archivo.write_text(contenido + "\n", encoding="ascii")


guardar_mem("vectores_prueba_decoder.mem", vectores_decoder, 235)
guardar_mem("vectores_prueba_syndrome.mem", vectores_sindrome, 120)
guardar_mem("vectores_prueba_kes.mem", vectores_kes, 69)
guardar_mem("vectores_prueba_chien.mem", vectores_chien, 125)

print(f"Se generaron {len(filas)} vectores RTL desde {archivo_origen}")
