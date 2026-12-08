module mul_const_tb;
    reg  [7:0] i_a;     // Entrada de 8 bits
    wire [7:0] o_p;      // Salida de 8 bits
    

    gf256_mul_const mult_const_inst (
        .i_a(i_a), 
        .o_p(o_p)
    );

    initial begin
        // Prueba con diferentes valores de entrada
        $display("\nProbando: un byte por la constante C=0x02\n");
        i_a = 8'h00; 
        #1;
        $display("Caso 1: i_a = %H, o_p = %H", i_a, o_p);

        i_a = 8'h01; 
        #1;
        $display("Caso 2: i_a = %H, o_p = %H", i_a, o_p);

        i_a = 8'h09; 
        #1;
        $display("Caso 3: i_a = %H, o_p = %H", i_a, o_p);

        i_a = 8'h85; 
        #1;
        $display("Caso 4: i_a = %H, o_p = %H\n", i_a, o_p);

        $finish; 
    end
endmodule