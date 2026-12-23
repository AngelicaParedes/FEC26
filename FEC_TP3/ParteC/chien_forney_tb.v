`timescale 1ns/1ps

module chien_forney_tb;
    localparam integer VECTOR_COUNT = 30;

    reg  [71:0]  i_lambda;
    reg  [63:0]  i_omega;
    wire [351:0] o_err;
    wire         o_fail;

    reg [499:0] vectors [0:VECTOR_COUNT-1];
    reg [351:0] expected_err;
    reg [7:0] case_id;
    reg expected_fail;
    integer vector_index;
    integer error_index;

    chien_forney dut (
        .i_lambda(i_lambda),
        .i_omega(i_omega),
        .o_err(o_err),
        .o_fail(o_fail)
    );

    initial begin
        $readmemh("vectores_prueba_chien.mem", vectors);
        for (vector_index = 0; vector_index < VECTOR_COUNT; vector_index = vector_index + 1) begin
            expected_err = vectors[vector_index][351:0];
            i_omega = vectors[vector_index][415:352];
            i_lambda = vectors[vector_index][487:416];
            expected_fail = vectors[vector_index][488];
            case_id = vectors[vector_index][496:489];
            #1;

            if (o_fail !== expected_fail)
                $fatal(1, "Vector %0d/caso %0d: fail esperado %b, recibido %b",
                       vector_index, case_id, expected_fail, o_fail);
            if (!expected_fail && o_err !== expected_err)
                $fatal(1, "Vector %0d/caso %0d: err esperado %h, recibido %h",
                       vector_index, case_id, expected_err, o_err);
            $display("");
            $display("  Lambda=%018h Omega_h=%016h fail=%b", i_lambda, i_omega, o_fail);
            if (!o_fail) begin
                for (error_index = 0; error_index < 44; error_index = error_index + 1)
                    if (o_err[8*error_index +: 8] != 0)
                        $display("  posicion=%0d magnitud=0x%02h", error_index, o_err[8*error_index +: 8]);
            end
            $display("chien_forney vector %0d/30 (caso %0d) OK", vector_index + 1, case_id);
        end
        $display("chien_forney: 30 vectores de Parte B pasaron");
        $finish;
    end
endmodule
