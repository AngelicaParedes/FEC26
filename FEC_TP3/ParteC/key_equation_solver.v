// Section IV riBM key-equation solver from Sarwate and Shanbhag.
// It executes 2t=16 iterations without a field inversion. The i_valid edge
// loads S(z) and performs iteration r=0; the next 15 clocks perform r=1..15.
// Coefficients are packed little-endian by degree: byte 0 is coefficient 0.
module key_equation_solver (
    input  wire         i_clk,
    input  wire         i_rst,
    input  wire         i_valid,
    input  wire [127:0] i_syn,
    output reg          o_valid,
    output reg  [71:0]  o_lambda,
    output reg  [63:0]  o_omega
);
    localparam integer T = 8;
    localparam integer NSYM = 2*T;

    localparam [1:0] IDLE = 2'd0;
    localparam [1:0] RUN  = 2'd1;

    reg [1:0] state;
    reg [4:0] iteration;
    reg signed [5:0] kappa_reg;
    reg [7:0] gamma_reg;

    reg [7:0] lambda_reg [0:T];
    reg [7:0] b_reg      [0:T];
    reg [7:0] delta_hat_reg  [0:NSYM-1];
    reg [7:0] theta_hat_reg  [0:NSYM-1];

    reg [7:0] lambda_next [0:T];
    reg [7:0] b_next      [0:T];
    reg [7:0] delta_hat_next  [0:NSYM-1];
    reg [7:0] theta_hat_next  [0:NSYM-1];

    integer comb_i;
    integer seq_i;

    // GF(256), primitive polynomial x^8+x^4+x^3+x^2+1 (0x11D).
    // This multiplier is combinational and contains no field inversion.
    function [7:0] gf256_product;
        input [7:0] a;
        input [7:0] b;
        reg [7:0] x;
        reg [7:0] y;
        reg [7:0] p;
        integer bit_index;
        begin
            x = a;
            y = b;
            p = 8'h00;
            for (bit_index = 0; bit_index < 8; bit_index = bit_index + 1) begin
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

    // riBM recurrence. In GF(2^8), subtraction is XOR.
    always @* begin
        for (comb_i = 0; comb_i <= T; comb_i = comb_i + 1) begin
            if (comb_i == 0)
                lambda_next[comb_i] = gf256_product(gamma_reg, lambda_reg[comb_i]);
            else
                lambda_next[comb_i] = gf256_product(gamma_reg, lambda_reg[comb_i]) ^
                                      gf256_product(delta_hat_reg[0], b_reg[comb_i-1]);

            if (comb_i == 0)
                b_next[comb_i] = 8'h00;
            else
                b_next[comb_i] = b_reg[comb_i-1];
        end

        for (comb_i = 0; comb_i < NSYM; comb_i = comb_i + 1) begin
            if (comb_i == NSYM-1)
                delta_hat_next[comb_i] = gf256_product(delta_hat_reg[0], theta_hat_reg[comb_i]);
            else
                delta_hat_next[comb_i] = gf256_product(gamma_reg, delta_hat_reg[comb_i+1]) ^
                                     gf256_product(delta_hat_reg[0], theta_hat_reg[comb_i]);
            theta_hat_next[comb_i] = theta_hat_reg[comb_i];
        end

        if (delta_hat_reg[0] != 8'h00 && kappa_reg >= 0) begin
            for (comb_i = 0; comb_i <= T; comb_i = comb_i + 1)
                b_next[comb_i] = lambda_reg[comb_i];
            for (comb_i = 0; comb_i < NSYM; comb_i = comb_i + 1) begin
                if (comb_i == NSYM-1)
                    theta_hat_next[comb_i] = 8'h00;
                else
                    theta_hat_next[comb_i] = delta_hat_reg[comb_i+1];
            end
        end
    end

    always @(posedge i_clk) begin
        if (i_rst) begin
            state      <= IDLE;
            iteration  <= 5'd0;
            kappa_reg      <= 6'sd0;
            gamma_reg  <= 8'h01;
            o_valid    <= 1'b0;
            o_lambda   <= 72'h0;
            o_omega    <= 64'h0;
            for (seq_i = 0; seq_i <= T; seq_i = seq_i + 1) begin
                lambda_reg[seq_i] <= 8'h00;
                b_reg[seq_i]      <= 8'h00;
            end
            for (seq_i = 0; seq_i < NSYM; seq_i = seq_i + 1) begin
                delta_hat_reg[seq_i] <= 8'h00;
                theta_hat_reg[seq_i] <= 8'h00;
            end
        end else begin
            o_valid <= 1'b0;
            case (state)
                IDLE: begin
                    if (i_valid) begin
                        // Perform riBM iteration r=0 while loading the syndrome.
                        // This keeps the solver throughput at one word per 16 cycles.
                        for (seq_i = 0; seq_i <= T; seq_i = seq_i + 1) begin
                            if (seq_i == 0)
                                lambda_reg[seq_i] <= 8'h01;
                            else if (seq_i == 1)
                                lambda_reg[seq_i] <= i_syn[7:0];
                            else
                                lambda_reg[seq_i] <= 8'h00;
                            if (i_syn[7:0] != 8'h00)
                                b_reg[seq_i] <= (seq_i == 0) ? 8'h01 : 8'h00;
                            else
                                b_reg[seq_i] <= (seq_i == 1) ? 8'h01 : 8'h00;
                        end
                        for (seq_i = 0; seq_i < NSYM; seq_i = seq_i + 1) begin
                            if (seq_i == NSYM-1) begin
                                delta_hat_reg[seq_i] <= gf256_product(i_syn[7:0], i_syn[127:120]);
                                if (i_syn[7:0] != 8'h00)
                                    theta_hat_reg[seq_i] <= 8'h00;
                                else
                                    theta_hat_reg[seq_i] <= i_syn[127:120];
                            end else begin
                                delta_hat_reg[seq_i] <= i_syn[(seq_i+1)*8 +: 8] ^
                                                    gf256_product(i_syn[7:0], i_syn[seq_i*8 +: 8]);
                                if (i_syn[7:0] != 8'h00)
                                    theta_hat_reg[seq_i] <= i_syn[(seq_i+1)*8 +: 8];
                                else
                                    theta_hat_reg[seq_i] <= i_syn[seq_i*8 +: 8];
                            end
                        end
                        if (i_syn[7:0] != 8'h00) begin
                            gamma_reg <= i_syn[7:0];
                            kappa_reg     <= -6'sd1;
                        end else begin
                            gamma_reg <= 8'h01;
                            kappa_reg     <= 6'sd1;
                        end
                        iteration <= 5'd1;
                        state     <= RUN;
                    end
                end

                RUN: begin
                    for (seq_i = 0; seq_i <= T; seq_i = seq_i + 1) begin
                        lambda_reg[seq_i] <= lambda_next[seq_i];
                        b_reg[seq_i]      <= b_next[seq_i];
                    end
                    for (seq_i = 0; seq_i < NSYM; seq_i = seq_i + 1) begin
                        delta_hat_reg[seq_i] <= delta_hat_next[seq_i];
                        theta_hat_reg[seq_i] <= theta_hat_next[seq_i];
                    end

                    if (delta_hat_reg[0] != 8'h00 && kappa_reg >= 0) begin
                        gamma_reg <= delta_hat_reg[0];
                        kappa_reg     <= -kappa_reg - 6'sd1;
                    end else begin
                        kappa_reg <= kappa_reg + 1'b1;
                    end

                    if (iteration == 5'd15) begin
                        // riBM emits the scale-equivalent locator and the high-part
                        // evaluator omega^(h), required by the Forney form in Ej. 13.
                        for (seq_i = 0; seq_i <= T; seq_i = seq_i + 1)
                            o_lambda[seq_i*8 +: 8] <= lambda_next[seq_i];
                        for (seq_i = 0; seq_i < T; seq_i = seq_i + 1)
                            o_omega[seq_i*8 +: 8] <= delta_hat_next[seq_i];
                        o_valid <= 1'b1;
                        state   <= IDLE;
                    end else begin
                        iteration <= iteration + 1'b1;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule
