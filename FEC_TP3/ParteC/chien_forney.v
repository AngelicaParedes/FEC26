// Busqueda de Chien y calculo de Forney para las salidas riBM.
module chien_forney (
    input  wire [71:0]  i_lambda,
    input  wire [63:0]  i_omega,
    output reg  [351:0] o_err,
    output reg          o_fail
);
    localparam integer T = 8;
    localparam integer N = 44;

    // Se usa al elaborar el circuito para obtener constantes alpha^e.
    function [7:0] gf256_alfa_pot;
        input integer exponente;
        integer e, n;
        reg [7:0] valor;
        begin
            e = exponente % 255;
            if (e < 0) e = e + 255;
            valor = 8'h01;      // empieza en alfa^0=1
            for (n = 0; n < e; n = n + 1)
                valor = valor[7] ? ({valor[6:0], 1'b0} ^ 8'h1D)
                                 : {valor[6:0], 1'b0};
            gf256_alfa_pot = valor;
        end
    endfunction

    wire [7:0] lambda_eval [0:N-1];
    wire [7:0] denominador [0:N-1];
    wire [7:0] numerador [0:N-1];
    wire [5:0] rango [0:N];
    wire raiz [0:N-1];
    wire [7:0] magnitud_carril [0:T-1];

    assign rango[0] = 6'd0;

    genvar posicion, etapa, impar;
    
    generate
        for (posicion = 0; posicion < N; posicion = posicion + 1) begin : g_posicion
            localparam [7:0] Z = gf256_alfa_pot(-posicion);
            localparam [7:0] Z2 = gf256_alfa_pot(-2*posicion);
            localparam [7:0] Z16 = gf256_alfa_pot(-2*T*posicion);

            wire [7:0] cadena_lambda [0:T];
            wire [7:0] cadena_omega [0:T-1];
            wire [7:0] cadena_impar [0:T/2-1];
            wire [7:0] producto_lambda [0:T-1];
            wire [7:0] producto_omega [0:T-2];
            wire [7:0] producto_impar [0:T/2-2];

            // Horner para Lambda(z).
            assign cadena_lambda[0] = i_lambda[8*T +: 8];

            for (etapa = 0; etapa < T; etapa = etapa + 1) begin : g_lambda
                gf256_mul_const #(.C(Z)) mult (
                    .i_a(cadena_lambda[etapa]), .o_p(producto_lambda[etapa])
                );
                assign cadena_lambda[etapa+1] = producto_lambda[etapa]
                    ^ i_lambda[8*(T-1-etapa) +: 8];
            end

            assign lambda_eval[posicion] = cadena_lambda[T];

            // Horner para Omega_h(z).
            assign cadena_omega[0] = i_omega[8*(T-1) +: 8];

            for (etapa = 0; etapa < T-1; etapa = etapa + 1) begin : g_omega
                gf256_mul_const #(.C(Z)) mult (
                    .i_a(cadena_omega[etapa]), .o_p(producto_omega[etapa])
                );
                assign cadena_omega[etapa+1] = producto_omega[etapa]
                    ^ i_omega[8*(T-2-etapa) +: 8];
            end

            // z*Lambda'(z) = z*(lambda_1 + lambda_3*z^2 + ...).
            assign cadena_impar[0] = i_lambda[8*(T-1) +: 8];

            for (impar = 0; impar < T/2-1; impar = impar + 1) begin : g_impar
                gf256_mul_const #(.C(Z2)) mult (
                    .i_a(cadena_impar[impar]), .o_p(producto_impar[impar])
                );
                assign cadena_impar[impar+1] = producto_impar[impar]
                    ^ i_lambda[8*(T-3-2*impar) +: 8];
            end
            gf256_mul_const #(.C(Z)) mult_derivada (
                .i_a(cadena_impar[T/2-1]), .o_p(denominador[posicion])
            );

            // Ecuacion (12), primera raiz alpha^0.
            gf256_mul_const #(.C(Z16)) mult_numerador (
                .i_a(cadena_omega[T-1]), .o_p(numerador[posicion])
            );

            assign raiz[posicion] = (lambda_eval[posicion] == 0);
            assign rango[posicion+1] = rango[posicion] + raiz[posicion];
        end

        // Cada raiz ocupa un carril. Hay hasta T errores corregibles.
        for (genvar carril = 0; carril < T; carril = carril + 1) begin : g_carril

            wire [7:0] seleccion_num [0:N];
            wire [7:0] seleccion_den [0:N];
            wire [7:0] inverso_denominador;

            assign seleccion_num[0] = 8'h00;
            assign seleccion_den[0] = 8'h00;

            for (genvar j = 0; j < N; j = j + 1) begin : g_seleccion
                wire elegir = raiz[j] && (rango[j] == carril);
                assign seleccion_num[j+1] = elegir ? numerador[j] : seleccion_num[j];
                assign seleccion_den[j+1] = elegir ? denominador[j] : seleccion_den[j];
            end
            gf256_inv inversor (
                .i_a(seleccion_den[N]), .o_inv(inverso_denominador)
            );
            gf256_mul mult_forney (
                .i_a(seleccion_num[N]), .i_b(inverso_denominador),
                .o_p(magnitud_carril[carril])
            );
        end
    endgenerate

    integer indice_simbolo, indice_coeficiente;
    integer grado_lambda, raices_encontradas;
    always @* begin
        o_err = 352'h0;
        o_fail = 1'b0;
        grado_lambda = 0;
        raices_encontradas = 0;

        if (i_lambda[7:0] == 8'h00) o_fail = 1'b1;

        for (indice_coeficiente = 1; indice_coeficiente <= T; indice_coeficiente = indice_coeficiente + 1)
            if (i_lambda[8*indice_coeficiente +: 8] != 0)
                grado_lambda = indice_coeficiente;

        for (indice_simbolo = 0; indice_simbolo < N; indice_simbolo = indice_simbolo + 1) begin
           
            if (lambda_eval[indice_simbolo] == 0) begin
                raices_encontradas = raices_encontradas + 1;
                if (denominador[indice_simbolo] == 0)
                    o_fail = 1'b1;
                else if (rango[indice_simbolo] < T)
                    o_err[8*indice_simbolo +: 8] = magnitud_carril[rango[indice_simbolo]];
                else
                    o_fail = 1'b1;
            end
        end

        if (raices_encontradas != grado_lambda) o_fail = 1'b1;
    end
endmodule
