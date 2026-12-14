module gf256_mul_const_tb;
    reg [7:0] a;
    wire [7:0] p0, p2, p3, p80, pff;

    gf256_mul_const #(.C(8'h00)) m0 (.i_a(a), .o_p(p0));    //x00
    gf256_mul_const #(.C(8'h02)) m2 (.i_a(a), .o_p(p2));    //x02
    gf256_mul_const #(.C(8'h03)) m3 (.i_a(a), .o_p(p3));    //x03
    gf256_mul_const #(.C(8'h80)) m80 (.i_a(a), .o_p(p80));  //x80
    gf256_mul_const #(.C(8'hFF)) mff (.i_a(a), .o_p(pff));  //xFF

    initial begin

        //Caso 1:
        a = 8'h85; #1;
        $display ("\nCASO 1: a= 8'h85\n");
        if (p0 === 8'h00) $display ("A) 85 * 00 = %h (esperado 00)",p0);
        else $display ("ERROR: No da el valor esperado");

        if (p2 === 8'h17) $display ("B) 85 * 02 = %h (esperado 17)",p2);
        else $display ("ERROR: No da el valor esperado");

        if (p3 === 8'h92) $display ("C) 85 * 03 = %h (esperado 92)",p3);
        else $display ("ERROR: No da el valor esperado");

        if (p80 === 8'hA9) $display ("D) 85 * 80 = %h (esperado A9)",p80);
        else $display ("ERROR: No da el valor esperado");
        
        if (pff === 8'h46) $display ("E) 85 * FF = %h (esperado 46)\n",pff);
        else $display ("ERROR: No da el valor esperado");


        //Caso 2:
        a = 8'h57; #1;
        $display ("CASO 2: a= 8'h57\n");
        if (p0 === 8'h00) $display ("A) 57 * 00 = %h (esperado 00)",p0);
        else $display ("ERROR: No da el valor esperado");

        if (p2 === 8'hAE) $display ("B) 57 * 02 = %h (esperado AE)",p2);
        else $display ("ERROR: No da el valor esperado");

        if (p3 === 8'hF9) $display ("C) 57 * 03 = %h (esperado F9)",p3);
        else $display ("ERROR: No da el valor esperado");

        if (p80 === 8'hC8) $display ("D) 57 * 80 = %h (esperado C8)",p80);
        else $display ("ERROR: No da el valor esperado");

        if (pff === 8'hBD) $display ("E) 57 * FF = %h (esperado BD)\n",pff);
        else $display ("ERROR: No da el valor esperado");

        $finish;
    end
endmodule
