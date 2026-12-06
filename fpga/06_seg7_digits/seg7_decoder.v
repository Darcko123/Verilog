// Decodificador de 7 segmentos: una cifra decimal -> los segmentos a-g.
// Para un display de cátodo común: 1 = segmento encendido.
//
//      a
//     ---
//  f |   | b
//     -g-
//  e |   | c
//     ---
//      d
//
// Los valores 10-15 no son cifras decimales: el display queda apagado.
module seg7_decoder (
    input  wire [3:0] digit,
    output reg  [6:0] seg     // seg[0] = a ... seg[6] = g
);

    always @(*) begin
        case (digit)
            //             gfe_dcba
            4'd0:    seg = 7'b011_1111;
            4'd1:    seg = 7'b000_0110;
            4'd2:    seg = 7'b101_1011;
            4'd3:    seg = 7'b100_1111;
            4'd4:    seg = 7'b110_0110;
            4'd5:    seg = 7'b110_1101;
            4'd6:    seg = 7'b111_1101;
            4'd7:    seg = 7'b000_0111;
            4'd8:    seg = 7'b111_1111;
            4'd9:    seg = 7'b110_1111;
            default: seg = 7'b000_0000;   // sin default, XST infiere un latch (Xst:737)
        endcase
    end

endmodule
