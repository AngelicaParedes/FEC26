`timescale 1ns/1ps

module key_equation_solver_tb;
    localparam integer VECTOR_COUNT = 30;

    reg         i_clk;
    reg         i_rst;
    reg         i_valid;
    reg [127:0] i_syn;
    wire        o_valid;
    wire [71:0] o_lambda;
    wire [63:0] o_omega;

    reg [275:0] vectors [0:VECTOR_COUNT-1];
    reg [127:0] syn_value;
    reg [71:0] reference_lambda;
    reg [63:0] reference_omega;
    reg        has_reference;
    reg [7:0]  case_id;
    reg [7:0]  product [0:23];
    reg [7:0]  beta;
    integer vector_index;
    integer i;
    integer j;
    integer cycles;

    key_equation_solver dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_valid(i_valid),
        .i_syn(i_syn),
        .o_valid(o_valid),
        .o_lambda(o_lambda),
        .o_omega(o_omega)
    );

    initial i_clk = 1'b0;
    always #5 i_clk = ~i_clk;

    function [7:0] gf256_product;
        input [7:0] a;
        input [7:0] b;
        reg [7:0] x;
        reg [7:0] y;
        reg [7:0] p;
        integer n;
        begin
            x = a; y = b; p = 8'h00;
            for (n = 0; n < 8; n = n + 1) begin
                if (y[0]) p = p ^ x;
                if (x[7]) x = {x[6:0], 1'b0} ^ 8'h1D;
                else      x = {x[6:0], 1'b0};
                y = y >> 1;
            end
            gf256_product = p;
        end
    endfunction

    initial begin
        $readmemh("vectores_prueba_kes.mem", vectors);
        i_rst = 1'b1;
        i_valid = 1'b0;
        i_syn = 128'h0;
        repeat (2) @(negedge i_clk);
        i_rst = 1'b0;

        for (vector_index = 0; vector_index < VECTOR_COUNT; vector_index = vector_index + 1) begin
            syn_value = vectors[vector_index][127:0];
            reference_lambda = vectors[vector_index][199:128];
            reference_omega = vectors[vector_index][263:200];
            has_reference = vectors[vector_index][264];
            case_id = vectors[vector_index][272:265];

            @(negedge i_clk);
            i_syn = syn_value;
            i_valid = 1'b1;
            @(negedge i_clk);
            i_valid = 1'b0;

            cycles = 0;
            while ((o_valid !== 1'b1) && (cycles < 18)) begin
                @(negedge i_clk);
                cycles = cycles + 1;
            end
            if (o_valid !== 1'b1)
                $fatal(1, "Vector %0d/caso %0d: timeout", vector_index, case_id);

            beta = o_lambda[7:0];
            if (beta == 8'h00)
                $fatal(1, "Vector %0d/caso %0d: factor de escala nulo", vector_index, case_id);

            // The Parte B locator is normalized with lambda_0=1. riBM may
            // return any common nonzero scale beta, so compare scale-equivalent
            // coefficients instead of inventing an exact riBM output vector.
            if (has_reference) begin
                for (i = 0; i <= 8; i = i + 1)
                    if (o_lambda[i*8 +: 8] !==
                        gf256_product(beta, reference_lambda[i*8 +: 8]))
                        $fatal(1, "Vector %0d/caso %0d: lambda[%0d] no coincide con Parte B salvo escala",
                               vector_index, case_id, i);
            end

            // Independently form Delta(z)=lambda(z)S(z). Its low terms must
            // equal the scaled Parte B Omega, and its high terms are riBM's
            // omega_h output used by exercise 13.
            for (i = 0; i < 24; i = i + 1)
                product[i] = 8'h00;
            for (i = 0; i <= 8; i = i + 1)
                for (j = 0; j < 16; j = j + 1)
                    product[i+j] = product[i+j] ^
                        gf256_product(o_lambda[i*8 +: 8], syn_value[j*8 +: 8]);

            for (i = 0; i < 8; i = i + 1) begin
                if (o_omega[i*8 +: 8] !== product[16+i])
                    $fatal(1, "Vector %0d/caso %0d: omega_h[%0d] no coincide con lambda*S",
                           vector_index, case_id, i);
                if (has_reference && product[i] !==
                    gf256_product(beta, reference_omega[i*8 +: 8]))
                    $fatal(1, "Vector %0d/caso %0d: Omega[%0d] no coincide con Parte B salvo escala",
                           vector_index, case_id, i);
            end
            $display("key_equation_solver vector %0d/30 (caso %0d) OK",
                     vector_index + 1, case_id);
        end

        $display("key_equation_solver: 30 vectores de Parte B pasaron");
        $finish;
    end
endmodule
