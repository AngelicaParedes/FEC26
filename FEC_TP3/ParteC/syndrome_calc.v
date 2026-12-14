module syndrome_calc (
    input  wire [351:0] i_rx,     // ri en i_rx[8i+7 : 8i]
    output wire [127:0] o_syn     // Sj en o_syn[8j+7 : 8j]
);
    
    // alfa^e como byte; se evalúa al compilar
    function [7:0] alfa_pot;
        input integer e;
        integer k;
        reg [7:0] v;
        begin
            v = 8'h01;
            for (k = 0; k < e; k = k + 1)
                v = {v[6:0], 1'b0} ^ (v[7] ? 8'h1D : 8'h00);
            alfa_pot = v;
        end
    endfunction

    // Arma los 16 códigos de síndrome Sj = r(alfa^j) evaluando el polinomio r(x) en alfa^j usando el método de Horner
    genvar j, i;
    generate

        for (j = 0; j < 16; j = j + 1) begin : g_sindrome
            wire [44*8-1:0] acum;   // acumulado de Horner
            wire [43*8-1:0] prod;   // ac * alfa^j

            assign acum[7:0] = i_rx[351:344];          
           
            for (i = 1; i < 44; i = i + 1) begin : g_paso
                gf256_mul_const #(.C(alfa_pot(j))) mult (
                    .i_a(acum[8*(i-1)+7 -:8]), 
                    .o_p(prod[8*(i-1)+7 -:8])
                );
                assign acum[8*i+7 -: 8] = prod[8*(i-1)+7 -: 8] ^ i_rx[8*(43-i)+7 -: 8];
            end
            assign o_syn[8*j+7 -: 8] = acum[8*43+7 -:8];     // Sj
        end
    endgenerate
endmodule