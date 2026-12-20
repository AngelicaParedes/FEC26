"""Build RTL test vectors from Parte B's vectores_prueba_rtl.txt."""
from pathlib import Path
import sys


here = Path(__file__).resolve().parent
parte_b = here.parent / "ParteB"
if parte_b.is_dir():
    sys.path.insert(0, str(parte_b))
else:
    parte_b = Path(r"C:\Users\angie\GitHub\FEC26\FEC_TP3\ParteB")
    sys.path.insert(0, str(parte_b))

from GF import GF


source = Path(sys.argv[1]) if len(sys.argv) > 1 else parte_b / "vectores_prueba_rtl.txt"
gf = GF(8, 0x1D)


def ri_bm(syndrome):
    """Return the riBM scale-equivalent lambda and omega_h for one B vector."""
    lam = [1] + [0] * 8
    b = [1] + [0] * 8
    delta = syndrome[:]
    theta = syndrome[:]
    gamma = 1
    k = 0

    for _ in range(16):
        discrepancy = delta[0]
        next_lam = [
            gf.mul(gamma, lam[i]) ^ (gf.mul(discrepancy, b[i - 1]) if i else 0)
            for i in range(9)
        ]
        next_delta = [
            gf.mul(gamma, delta[i + 1] if i < 15 else 0)
            ^ gf.mul(discrepancy, theta[i])
            for i in range(16)
        ]

        if discrepancy and k >= 0:
            next_b = lam[:]
            next_theta = [delta[i + 1] if i < 15 else 0 for i in range(16)]
            next_gamma = discrepancy
            next_k = -k - 1
        else:
            next_b = [b[i - 1] if i else 0 for i in range(9)]
            next_theta = theta[:]
            next_gamma = gamma
            next_k = k + 1

        lam, b, delta, theta = next_lam, next_b, next_delta, next_theta
        gamma, k = next_gamma, next_k

    return lam, delta[:8]


def pack_little(coefficients):
    return sum(value << (8 * i) for i, value in enumerate(coefficients))


def polynomial_product(a, b, length):
    result = [0] * length
    for i, x in enumerate(a):
        for j, y in enumerate(b):
            if i + j < length:
                result[i + j] ^= gf.mul(x, y)
    return result


rows = []
for line in source.read_text(encoding="utf-8").splitlines():
    fields = line.split()
    if not fields or fields[0].startswith("#"):
        continue
    rows.append(fields)

decoder_vectors = []
syndrome_vectors = []
kes_vectors = []
chien_vectors = []

for fields in rows:
    rx_s, msg_s, err_s, syn_s, lambda_s, omega_s = fields[:6]
    corrected, uncorrectable, case_id = map(int, fields[6:9])

    rx = int(rx_s, 16)
    syn = int(syn_s, 16)
    syndrome = [(syn >> (8 * i)) & 0xFF for i in range(16)]
    lam, omega_h = ri_bm(syndrome)

    # Confirm the inversionless result against Parte B's normalized outputs.
    has_reference = lambda_s != "-" and omega_s != "-"
    ref_lambda = int(lambda_s, 16) if has_reference else 0
    ref_omega = int(omega_s, 16) if has_reference else 0
    if has_reference:
        beta = lam[0]
        ref_lam = [(ref_lambda >> (8 * i)) & 0xFF for i in range(9)]
        ref_om = [(ref_omega >> (8 * i)) & 0xFF for i in range(8)]
        assert beta != 0
        assert all(lam[i] == gf.mul(beta, ref_lam[i]) for i in range(9)), case_id

        product = polynomial_product(lam, syndrome, 24)
        assert all(product[i] == gf.mul(beta, ref_om[i]) for i in range(8)), case_id
        assert omega_h == product[16:24], case_id

    err = 0 if err_s == "-" else int(err_s, 16)
    msg = 0 if msg_s == "-" else int(msg_s, 16)
    lambda_value = pack_little(lam)
    omega_h_value = pack_little(omega_h)

    decoder_vectors.append(
        (case_id << 930)
        | (uncorrectable << 929)
        | (corrected << 928)
        | (err << 576)
        | (msg << 352)
        | rx
    )
    syndrome_vectors.append((syn << 352) | rx)
    kes_vectors.append(
        (case_id << 265)
        | (int(has_reference) << 264)
        | (ref_omega << 200)
        | (ref_lambda << 128)
        | syn
    )
    chien_vectors.append(
        (case_id << 489)
        | (uncorrectable << 488)
        | (lambda_value << 416)
        | (omega_h_value << 352)
        | err
    )


def write_mem(name, values, digits):
    (here / name).write_text(
        "\n".join(f"{value:0{digits}X}" for value in values) + "\n",
        encoding="ascii",
    )


write_mem("vectores_prueba_decoder.mem", decoder_vectors, 235)
write_mem("vectores_prueba_syndrome.mem", syndrome_vectors, 120)
write_mem("vectores_prueba_kes.mem", kes_vectors, 69)
write_mem("vectores_prueba_chien.mem", chien_vectors, 125)
print(f"Generados {len(rows)} vectores RTL a partir de {source}")
