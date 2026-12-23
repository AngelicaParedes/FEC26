`timescale 1ns/1ps
module syndrome_calc_tb;
    localparam integer VECTOR_COUNT = 30;
    reg  [351:0] rx;
    wire [127:0] sind;
    reg  [479:0] vectors [0:VECTOR_COUNT-1];
    integer vector_index;

    syndrome_calc syndrome_inst (
        .i_rx(rx),
        .o_syn(sind)
    );

    initial begin
        $readmemh("vectores_prueba_syndrome.mem", vectors);
        for (vector_index = 0; vector_index < VECTOR_COUNT; vector_index = vector_index + 1) begin
            rx = vectors[vector_index][351:0];
            #1;
            $display("");
            $display("Vector %0d/%0d", vector_index + 1, VECTOR_COUNT);
            $display("  Sindrome esperado = %032h", vectors[vector_index][479:352]);
            $display("  Sindrome obtenido = %032h", sind);
            if (sind !== vectors[vector_index][479:352])
                $fatal(1, "ERROR en vector %0d", vector_index + 1);
            $display("  PASS");
        end
        $display("syndrome_calc: %0d vectores pasaron", VECTOR_COUNT);
        $finish;
    end
endmodule
