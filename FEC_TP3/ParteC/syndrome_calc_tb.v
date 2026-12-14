module syndrome_calc_tb;
    reg [351:0] rx;
    wire [127:0] sind;

    integer j;

    localparam [351:0] cw_0= 352'h000102030405060708090A0B0C0D0E0F101112131415161718191A1BE89BBB6A6F003E3EC97BC71E8E756538; 
    localparam [351:0] cw_1= 352'h000102030405060708090A0B0C0D0E0F101112131415161718191B1BE89BBB6A6F053E3EC97BC71E8E756538; 

    syndrome_calc syndrome_inst (
        .i_rx(rx),
        .o_syn(sind)
    );

    initial begin 

        // Caso 1: CW sin errores
        rx= cw_0;
        #1;
        $display ("\nCW = %h", cw_0);
        if(sind===128'h0) begin 
            $display("\nOK: Sindromes en cero");
            $display("CW sin errores - Sindromes: o_syn= %h",sind);
        end
        else $display ("ERROR: sindromes esperados 0s\n");

        // Caso 2: hay dos simbolos alterados (posiciones 10 y 17).
        rx= cw_1;
        #1;
        $display ("\nCW = %h", cw_1);
        if(sind===128'h1DA5D30A3A821661A823C746F7102104) begin 
            $display("\nOK: Sindrome Esperado");
            $display("CW con errores - Sindromes: o_syn= %h\n",sind);
        end
        else $display ("ERROR: esperado 1DA5D30A3A821661A823C746F7102104\n");
        $finish;
    end
endmodule
