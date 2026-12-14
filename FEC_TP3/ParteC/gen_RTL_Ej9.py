import os, sys
parte_b = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "ParteB"))
if not os.path.isdir(parte_b):
    parte_b = r"C:\Users\angie\GitHub\FEC26\FEC_TP3\ParteB"
sys.path.insert(0, parte_b)
from GF import GF
from ReedSolomon import *

carpeta= os.path.dirname(os.path.abspath(__file__))

def guardar_archivo(nombre_archivo, lineas):

    ruta_archivo = os.path.join(carpeta, nombre_archivo)

    with open(ruta_archivo, "w", encoding="utf-8") as f:
        f.write("\n".join(lineas) + "\n")

    print("Listo: se generó el archivo", nombre_archivo)



def generar_mul_const(gf):
    lineas = [
        "module gf256_mul_const #(",
        "   parameter [7:0] C = 8'h02",
        ") (",
        "   input  wire [7:0] i_a,",
        "   output wire [7:0] o_p",
        ");",
    ]
    lineas += [
        "   generate",
        "       case (C)",
    ]
    for c in range(gf.order):
        matriz = gf.matriz_mul_cte(c)
        bits = []
        for i in range(gf.m - 1, -1, -1):                      # bit 7 primero
            terminos = [f"i_a[{j}]" for j in range(gf.m) if matriz[i][j] == 1]
            bits.append(" ^ ".join(terminos) if terminos else "1'b0")
        lineas.extend([
            f"           8'h{c:02X}: begin : g_c_{c:02X}",
            "               assign o_p = {" + ", ".join(bits) + "};",
            "           end",
        ])
    lineas += [
        "           default: begin : g_c_default",
        "               assign o_p = 8'h00;",
        "           end",
        "       endcase",
        "   endgenerate",
        "endmodule",
    ]
    guardar_archivo("gf256_mul_const.v", lineas)


def generar_mul(gf):

    lineas=[
        "module gf256_mul(",
        "   input wire[7:0] i_a,i_b,"
        "   output wire [7:0] o_p",
        ");",
        "   always @(*) begin",
        "       case({i_a,i_b})"
    ]

    for x in range(256):
        for y in range(256):
            p=gf.mul(x,y)
            lineas.append(f"           16'h{x:02X}{y:02X}: o_p = 8'h{p:02X};")

    lineas.extend([
        "           default: o_p = 8'h00;",
        "       endcase",
        "   end",
        "endmodule"
    ])

    guardar_archivo("gf256_mul.v", lineas)


def generar_inv(gf):
    lineas=[
        "module gf256_inv(",
        "   input wire [7:0] i_a,"
        "   output wire [7:0] o_inv",
        ");",
        "   always @(*) begin",
        "       case(i_a)"
    ]

    for x in range(256):
        if x==0:
            inv_x=0              #El inverso de 0 se le asigna 0.
        else:
            inv_x=gf.inv(x)

        lineas.append(f"           8'h{x:02X}: o_inv = 8'h{inv_x:02X};")

    lineas.extend([
        "           default: o_inv = 8'h00;",
        "       endcase",
        "   end",
        "endmodule"
    ])

    guardar_archivo("gf256_inv.v", lineas)


# ========== Ejercicio 10 ==============
def generar_rs_encoder(rs):

    M=rs.matriz_paridad()       #Matriz: 224 filas x 128 columnas. 

    lineas=[
        "module rs_encoder (",
        "   input wire         i_clk, i_rst,",
        "   input wire [223:0] i_msg,",
        "   output reg [351:0] o_cw         // Código de palabra de salida (mensaje + paridad)",
        ");",
        "   reg [223:0] msg_d;      // Registro interno para almacenar el mensaje de entrada",
        "   wire [127:0] parity;",
    ]
    
    for j in range(128):
        mascara=0
        for b in range (224):
            if M[b][j]==1:
                mascara |= (1<<b)
        lineas.append(f"           assign parity[{j}] = ^(msg_d & 224'h{mascara:056X});")
       
    lineas.extend([
        "   always @(posedge i_clk) begin",
        "       if (i_rst) begin",
        "           msg_d <= 224'h0;",
        "           o_cw  <= 352'h0;",
        "       end else begin",
        "           msg_d <= i_msg;",
        "           o_cw  <= {msg_d, parity};",
        "       end",
        "   end",
        "endmodule"
    ])

    guardar_archivo("rs_encoder.v", lineas)


def main():
    pol_pri_gf8_bin="00011101"
    primitivo_gf8=int(pol_pri_gf8_bin,2)
    
    gf8=GF(m=8,p_x=primitivo_gf8)

    rs=ReedSolomon(gf8,44,28,0,2)
    
    #generar_inv(gf8)
    #generar_mul(gf8)
    generar_mul_const(gf8)

    #generar_rs_encoder(rs)
    # syndrome_calc.v usa gf256_mul_const y se mantiene como RTL independiente.




  


if __name__ == "__main__":
    main()
