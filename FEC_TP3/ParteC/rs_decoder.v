module rs_decoder (
    input  wire         i_clk,
    input  wire         i_rst,
    input  wire         i_valid,
    input  wire [351:0] i_rx,
    output reg          o_valid,
    output reg  [223:0] o_msg,
    output reg  [351:0] o_err,
    output reg          o_corrected,
    output reg          o_uncorrectable
);
    wire [127:0] syndrome;
    wire         kes_valid;
    wire [71:0]  lambda;
    wire [63:0]  omega_h;
    wire [351:0] error_pattern;
    wire         chien_fail;
    wire [351:0] corrected_word;

    reg [351:0] rx_hold;

    syndrome_calc u_syndrome_calc(
        .i_rx(i_rx),
        .o_syn(syndrome)
    );

    key_equation_solver u_key_equation_solver (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_valid(i_valid),
        .i_syn(syndrome),
        .o_valid(kes_valid),
        .o_lambda(lambda),
        .o_omega(omega_h)
    );

    chien_forney u_chien_forney (
        .i_lambda(lambda),
        .i_omega(omega_h),
        .o_err(error_pattern),
        .o_fail(chien_fail)
    );

    assign corrected_word = rx_hold ^ error_pattern;

    // Conservar la palabra recibida hasta que el KES entregue el resultado tras 16 ciclos.
    always @(posedge i_clk) begin
        if (i_rst) begin
            rx_hold         <= 352'h0;
            o_valid         <= 1'b0;
            o_msg           <= 224'h0;
            o_err           <= 352'h0;
            o_corrected     <= 1'b0;
            o_uncorrectable <= 1'b0;
        end else begin
            o_valid <= 1'b0;

            if (i_valid)
                rx_hold <= i_rx;

            if (kes_valid) begin
                o_valid <= 1'b1;
                o_uncorrectable <= chien_fail;
                if (chien_fail) begin
                    // Con esta bandera, la consigna considera invalidas las salidas de mensaje y error.
                    o_msg       <= 224'h0;
                    o_err       <= 352'h0;
                    o_corrected <= 1'b0;
                end else begin
                    o_msg       <= corrected_word[351:128];
                    o_err       <= error_pattern;
                    o_corrected <= (|error_pattern);
                end
            end
        end
    end
endmodule
