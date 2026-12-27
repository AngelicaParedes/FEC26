`timescale 1ns/1ps

module chien_forney_tb;
    localparam integer CANTIDAD_VECTORES = 30;

    reg  [71:0]  i_lambda;
    reg  [63:0]  i_omega;
    wire [351:0] o_err;
    wire         o_fail;

    reg [499:0] vectores [0:CANTIDAD_VECTORES-1];
    reg [351:0] error_esperado;
    reg [7:0] id_caso;
    reg fallo_esperado;

    integer indice_vector;
    integer indice_error;

    chien_forney u_chien_forney (
        .i_lambda(i_lambda),
        .i_omega(i_omega),
        .o_err(o_err),
        .o_fail(o_fail)
    );

    initial begin
        $readmemh("vectores_prueba_chien.mem", vectores);

        for (indice_vector = 0; indice_vector < CANTIDAD_VECTORES; indice_vector = indice_vector + 1) begin
            error_esperado = vectores[indice_vector][351:0];
            i_omega = vectores[indice_vector][415:352];
            i_lambda = vectores[indice_vector][487:416];
            fallo_esperado = vectores[indice_vector][488];
            id_caso = vectores[indice_vector][496:489];
            #1;

            if (o_fail !== fallo_esperado)
                $fatal(1, "Vector %0d/caso %0d: fallo esperado %b, recibido %b",
                       indice_vector, id_caso, fallo_esperado, o_fail);
            if (!fallo_esperado && o_err !== error_esperado)
                $fatal(1, "Vector %0d/caso %0d: error esperado %h, recibido %h",
                       indice_vector, id_caso, error_esperado, o_err);

            $display("");
            $display("  Lambda=%018h Omega_h=%016h fallo=%b", i_lambda, i_omega, o_fail);

            if (!o_fail) begin
                for (indice_error = 0; indice_error < 44; indice_error = indice_error + 1)
                    if (o_err[8*indice_error +: 8] != 0)
                        $display("  posicion=%0d magnitud=0x%02h", indice_error, o_err[8*indice_error +: 8]);
            end

            $display("chien_forney vector %0d/%0d (caso %0d) OK", indice_vector + 1, CANTIDAD_VECTORES, id_caso);
        end

        $display("chien_forney: 30 vectores de Parte B pasaron");
        $finish;
    end
endmodule
