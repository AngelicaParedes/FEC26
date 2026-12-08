module gf256_mul_tb;
    reg  [7:0] i_a, i_b;        // Entradas de 8 bits
    wire [7:0] o_p;             // Salida de 8 bits

    integer a, b,errores;

    gf256_mul mul_inst (
        .i_a(i_a),
        .i_b(i_b),
        .o_p(o_p)
    );

    initial begin
        errores = 0;
        i_a = 8'h00;
        i_b = 8'h00;
        #5;

        //Casos puntuales para verificar en consola
        $display("\nCasos Puntuales de prueba:");
        i_a= 8'h02;
        i_b= 8'h04;
        #5;
        $display("Caso 1: 8'h%h * 8'h%h = 8'h%h (esperado 8'h08)",i_a, i_b, o_p);
        if (o_p !== 8'h08) errores = errores + 1;

        i_a = 8'h05; 
        i_b = 8'h05; 
        #5;
        $display("Caso 2: 8'h%h * 8'h%h = 8'h%h (esperado 8'h11)", i_a, i_b, o_p);
        if (o_p !== 8'h11) errores = errores + 1;

        i_a = 8'h85; 
        i_b = 8'h02; 
        #5;
        $display("Caso 3: 8'h%h * 8'h%h = 8'h%h (esperado 8'h17)\n", i_a, i_b, o_p);
        if (o_p !== 8'h17) errores = errores + 1;


        // Casos con 0 y con 1 para todo i_a
        for (a = 0; a < 256; a = a + 1) begin
            i_a = a[7:0];

            i_b = 8'h00;
            #5;
            if (o_p === 8'hxx || o_p !== 8'h00) begin
                $display("\nERROR: 8'h%h * 8'h00 = 8'h%h (esperado 8'h00)\n", i_a, o_p);
                errores = errores + 1;
            end

            i_b = 8'h01;
            #5;
            if (o_p === 8'hxx || o_p !== i_a) begin
                $display("\nERROR: 8'h%h * 8'h01 = 8'h%h (esperado 8'h%h)\n", i_a, o_p, i_a);
                errores = errores + 1;
            end
        end

        // Barrido de pares (a, b) para revisar que o_p no quede indefinido
        for (a = 0; a < 256; a = a + 16) begin
            for (b = 0; b < 256; b = b + 16) begin
                i_a = a[7:0];
                i_b = b[7:0];
                #5;

                if (o_p === 8'hxx) begin
                    $display("\nERROR: 8'h%h * 8'h%h -> o_p quedo indefinido\n", i_a, i_b);
                    errores = errores + 1;
                end
            end
        end

        if (errores == 0)
            $display("OK: gf256_mul paso las pruebas.\n");
        else
            $display("FALLO: hubo %0d errores en gf256_mul.\n", errores);

        $finish;
    end
endmodule