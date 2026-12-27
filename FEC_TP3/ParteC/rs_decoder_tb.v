`timescale 1ns/1ps

module rs_decoder_tb;
    localparam integer VECTOR_COUNT = 30;

    reg         i_clk;
    reg         i_rst;
    reg         i_valid;
    reg [351:0] i_rx;
    wire        o_valid;
    wire [223:0] o_msg;
    wire [351:0] o_err;
    wire        o_corrected;
    wire        o_uncorrectable;

    reg [939:0] vectors [0:VECTOR_COUNT-1];
    reg [351:0] rx_value;
    reg [223:0] expected_msg;
    reg [351:0] expected_err;
    reg expected_corrected;
    reg expected_uncorrectable;
    reg [7:0] case_id;

    integer vector_index;
    integer error_index;
    integer cycles;

    rs_decoder deco_inst (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_valid(i_valid),
        .i_rx(i_rx),
        .o_valid(o_valid),
        .o_msg(o_msg),
        .o_err(o_err),
        .o_corrected(o_corrected),
        .o_uncorrectable(o_uncorrectable)
    );

    initial i_clk = 1'b0;
    always #5 i_clk = ~i_clk;

    initial begin
        $readmemh("vectores_prueba_decoder.mem", vectors);
        i_rst = 1'b1;
        i_valid = 1'b0;
        i_rx = 352'h0;
        repeat (2) @(negedge i_clk);
        i_rst = 1'b0;

        for (vector_index = 0; vector_index < VECTOR_COUNT; vector_index = vector_index + 1) begin
            rx_value = vectors[vector_index][351:0];
            expected_msg = vectors[vector_index][575:352];
            expected_err = vectors[vector_index][927:576];
            expected_corrected = vectors[vector_index][928];
            expected_uncorrectable = vectors[vector_index][929];
            case_id = vectors[vector_index][937:930];

            @(negedge i_clk);
            i_rx = rx_value;
            i_valid = 1'b1;
            @(negedge i_clk);
            i_valid = 1'b0;

            cycles = 0;
            while ((o_valid !== 1'b1) && (cycles < 20)) begin
                @(negedge i_clk);
                cycles = cycles + 1;
            end
            if (o_valid !== 1'b1)
                $fatal(1, "Vector %0d (caso %0d): timeout", vector_index, case_id);
            if (o_corrected !== expected_corrected)
                $fatal(1, "Vector %0d (caso %0d): corrected esperado %b, recibido %b",
                       vector_index, case_id, expected_corrected, o_corrected);
            if (o_uncorrectable !== expected_uncorrectable)
                $fatal(1, "Vector %0d (caso %0d): uncorrectable esperado %b, recibido %b",
                       vector_index, case_id, expected_uncorrectable, o_uncorrectable);
            if (!expected_uncorrectable) begin
                if (o_msg !== expected_msg)
                    $fatal(1, "Vector %0d (caso %0d): msg esperado %h, recibido %h",
                           vector_index, case_id, expected_msg, o_msg);
                if (o_err !== expected_err)
                    $fatal(1, "Vector %0d (caso %0d): err esperado %h, recibido %h",
                           vector_index, case_id, expected_err, o_err);
            end
            $display("");
            $display("  o_valid=%b corregido=%b no_corregible=%b", o_valid, o_corrected, o_uncorrectable);
            if (!o_uncorrectable) begin
                $display("  mensaje=%056h", o_msg);
                for (error_index = 0; error_index < 44; error_index = error_index + 1)
                    if (o_err[8*error_index +: 8] != 0)
                        $display("  posicion=%0d magnitud=0x%02h", error_index, o_err[8*error_index +: 8]);
            end
            $display("Vector %0d/30 (caso %0d) OK", vector_index + 1, case_id);
        end

        $display("rs_decoder: los 30 vectores de Parte B pasaron");
        $finish;
    end
endmodule
