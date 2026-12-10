`timescale 1ns/1ps
module rs_encoder_tb;

    reg          clk;
    reg          rst;
    reg  [223:0] msg;
    wire [351:0] cw;

    // Palabra de codigo esperada para el mensaje de prueba 00 01 ... 1B (Ejercicio 6)
    localparam [351:0] cw_sp= 352'h000102030405060708090A0B0C0D0E0F101112131415161718191A1BE89BBB6A6F003E3EC97BC71E8E756538; 

    localparam [351:0] cw_nulo= 352'h0;         // Palabra de código nula - paridad nula

    rs_encoder encoder_inst (
        .i_clk(clk),
        .i_rst(rst),
        .i_msg(msg),
        .o_cw(cw)
    );

    always #5 clk = ~clk;

    initial begin

        $dumpfile("rs_encoder_tb.vcd");
        $dumpvars(0, rs_encoder_tb);

        // Valores iniciales
        clk=1'b0;
        rst=1'b1;
        msg=224'h0;

        // Dos flancos de reloj con rst=1
        @(posedge clk); 
        @(posedge clk);
        #1 rst=1'b0;

        //Ciclo 1:Entra el mensaje de prueba 00 01 ... 1B
        msg= 224'h000102030405060708090a0b0c0d0e0f101112131415161718191a1b;   // Mensaje de prueba del Ejercicio 6
        @(posedge clk); #1;

        //Ciclo 2: Entra el mensaje nulo
        msg= 224'h0;

        @(posedge clk); #1;

        if (cw === cw_sp) begin
            $display("OK: Palabra correcta generada.\n");
            $display("Mensaje: o_cw[351:128]= %h", cw[351:128]);
            $display("Paridad: o_cw[127:0]= %h\n", cw[127:0]);
        end else $display("ERROR: palabra esperada: %h\n", cw_sp);

        //Ciclo 3:
        @(posedge clk); #1;
        $display("Ciclo 3: o_cw= %h", cw);
        if (cw === cw_nulo) $display("OK: Palabra correcta generada.\n");
        else $display("ERROR: palabra esperada: %h\n", cw_sp);

        $finish;
    end
endmodule