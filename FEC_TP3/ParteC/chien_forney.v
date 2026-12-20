// Parallel Chien search and Forney error evaluation for the riBM outputs.
// i_omega carries Omega_h, the high part of lambda(z)S(z), as required by
// the riBM form of Forney's formula for a first root alpha^0.
module chien_forney (
    input  wire [71:0]  i_lambda,
    input  wire [63:0]  i_omega,
    output reg  [351:0] o_err,
    output reg          o_fail
);
    localparam integer T = 8;
    localparam integer N = 44;

    integer byte_index;
    integer coeff_index;
    integer lambda_degree;
    integer roots_found;

    reg [7:0] z;
    reg [7:0] lambda_value;
    reg [7:0] omega_h_value;
    reg [7:0] z_power;
    reg [7:0] z_to_2t;
    reg [7:0] denominator;
    reg [7:0] error_value;

    function [7:0] gf256_product;
        input [7:0] a;
        input [7:0] b;
        reg [7:0] x;
        reg [7:0] y;
        reg [7:0] p;
        integer n;
        begin
            x = a;
            y = b;
            p = 8'h00;
            for (n = 0; n < 8; n = n + 1) begin
                if (y[0])
                    p = p ^ x;
                if (x[7])
                    x = {x[6:0], 1'b0} ^ 8'h1D;
                else
                    x = {x[6:0], 1'b0};
                y = y >> 1;
            end
            gf256_product = p;
        end
    endfunction

    function [7:0] gf256_inverse;
        input [7:0] a;
        reg [7:0] base;
        reg [7:0] result;
        reg [7:0] exponent;
        integer n;
        begin
            if (a == 8'h00) begin
                gf256_inverse = 8'h00;
            end else begin
                base = a;
                result = 8'h01;
                exponent = 8'd254;
                for (n = 0; n < 8; n = n + 1) begin
                    if (exponent[0])
                        result = gf256_product(result, base);
                    base = gf256_product(base, base);
                    exponent = exponent >> 1;
                end
                gf256_inverse = result;
            end
        end
    endfunction

    function [7:0] gf256_alpha_power;
        input integer exponent;
        reg [7:0] value;
        integer e;
        integer n;
        begin
            e = exponent % 255;
            if (e < 0)
                e = e + 255;
            value = 8'h01;
            for (n = 0; n < e; n = n + 1) begin
                if (value[7])
                    value = {value[6:0], 1'b0} ^ 8'h1D;
                else
                    value = {value[6:0], 1'b0};
            end
            gf256_alpha_power = value;
        end
    endfunction

    always @* begin
        o_err = 352'h0;
        o_fail = 1'b0;
        roots_found = 0;
        lambda_degree = 0;

        if (i_lambda[7:0] == 8'h00)
            o_fail = 1'b1;
        for (coeff_index = 1; coeff_index <= T; coeff_index = coeff_index + 1)
            if (i_lambda[coeff_index*8 +: 8] != 8'h00)
                lambda_degree = coeff_index;

        // Byte chunk j contains r_j (the low chunk is r_0), matching i_rx.
        // The corresponding Chien point is z = alpha^(-j).
        for (byte_index = 0; byte_index < N; byte_index = byte_index + 1) begin
            z = gf256_alpha_power(255 - byte_index);

            lambda_value = 8'h00;
            for (coeff_index = T; coeff_index >= 0; coeff_index = coeff_index - 1)
                lambda_value = gf256_product(lambda_value, z) ^
                               i_lambda[coeff_index*8 +: 8];

            omega_h_value = 8'h00;
            for (coeff_index = T-1; coeff_index >= 0; coeff_index = coeff_index - 1)
                omega_h_value = gf256_product(omega_h_value, z) ^
                                i_omega[coeff_index*8 +: 8];

            // z*Lambda'(z) consists exactly of Lambda's odd-degree terms.
            denominator = 8'h00;
            z_power = z;
            for (coeff_index = 1; coeff_index <= T; coeff_index = coeff_index + 1) begin
                if ((coeff_index % 2) == 1)
                    denominator = denominator ^
                                  gf256_product(i_lambda[coeff_index*8 +: 8], z_power);
                z_power = gf256_product(z_power, z);
            end

            // For m0=0, equation (12) gives z^(2t)*Omega_h(z)/(z*Lambda'(z)).
            z_to_2t = 8'h01;
            for (coeff_index = 0; coeff_index < 2*T; coeff_index = coeff_index + 1)
                z_to_2t = gf256_product(z_to_2t, z);

            if (lambda_value == 8'h00) begin
                roots_found = roots_found + 1;
                if (denominator == 8'h00) begin
                    o_fail = 1'b1;
                end else begin
                    error_value = gf256_product(
                        gf256_product(z_to_2t, omega_h_value),
                        gf256_inverse(denominator)
                    );
                    o_err[byte_index*8 +: 8] = error_value;
                end
            end
        end

        if (roots_found != lambda_degree)
            o_fail = 1'b1;
    end
endmodule
