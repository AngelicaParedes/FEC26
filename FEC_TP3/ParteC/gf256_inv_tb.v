module gf256_inv_tb;
    reg  [7:0] i_a;
    wire [7:0] o_inv, prod;

    integer x, errores;

    gf256_inv inv_inst (
        .i_a(i_a),
        .o_inv(o_inv)
    );

    gf256_mul mul_inst (
        .i_a(i_a),
        .i_b(o_inv),
        .o_p(prod)
    );

    initial begin
        errores = 0;

        for (x = 1; x < 256; x = x + 1) begin
            i_a = x[7:0]; 
            #1;

            if (prod !== 8'h01) begin
                $display("\nERROR: x=%h, inv=%h, prod=%h (esperado 01)", x[7:0], o_inv, prod);
                errores = errores + 1;
            end
        end

        i_a=8'h00; 
        #1;

        if (o_inv !== 8'h00) begin
            errores = errores + 1;
            $display("\nERROR: inv(00) = %h (esperado 00)", o_inv);
        end

        // Casos puntuales para verificar en consola
        i_a = 8'h0A;
        #1;
        $display("\nCaso 1: Valor: 8'h%h, inverso = 8'h%h , producto= 8'h%h  (esperado 8'h01)", i_a, o_inv, prod);

        i_a = 8'hFF;
        #1;
        $display("\nCaso 2: Valor: 8'h%h, inverso = 8'h%h , producto= 8'h%h  (esperado 8'h01)", i_a, o_inv, prod);

        i_a= 8'h1B;
        #1;
        $display("\nCaso 3: Valor: 8'h%h, inverso = 8'h%h , producto= 8'h%h  (esperado 8'h01)\n", i_a, o_inv, prod);


        if (errores == 0)
            $display("\nOK: gf256_inv paso los 256 casos.\n");
        else
            $display("\nFALLO: hubo %0d errores en gf256_inv.\n", errores);

        $finish;
    end
endmodule