`timescale 1ns/1ns

module seg7_decoder_tb;

    reg  [3:0] digit;
    wire [6:0] seg;
    integer errors = 0;
    integer v;

    // Segmentos encendidos de cada valor, escritos con sus letras: es la forma
    // en que se dibuja una cifra a mano, no una copia de los bits del case.
    reg [8*7-1:0] expected_letters [0:15];

    seg7_decoder uut (.digit(digit), .seg(seg));

    // Convierte una cadena de letras ("abdeg") en el patrón seg[6:0]: la letra
    // 'a' enciende seg[0], la 'g' enciende seg[6]. Los bytes a 0 (relleno de las
    // cadenas cortas) se ignoran.
    function [6:0] letters_to_seg(input [8*7-1:0] s);
        integer i;
        reg [7:0] c;
        begin
            letters_to_seg = 7'b000_0000;
            for (i = 0; i < 7; i = i + 1) begin
                c = s[8*i +: 8];
                if (c >= "a" && c <= "g")
                    letters_to_seg[c - "a"] = 1'b1;
            end
        end
    endfunction

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("seg7_decoder_tb.vcd");
            $dumpvars(0, seg7_decoder_tb);
        end
    end

    initial begin
        expected_letters[0] = "abcdef";
        expected_letters[1] = "bc";
        expected_letters[2] = "abdeg";
        expected_letters[3] = "abcdg";
        expected_letters[4] = "bcfg";
        expected_letters[5] = "acdfg";
        expected_letters[6] = "acdefg";
        expected_letters[7] = "abc";
        expected_letters[8] = "abcdefg";
        expected_letters[9] = "abcdfg";
        for (v = 10; v < 16; v = v + 1)
            expected_letters[v] = "";       // no es una cifra: apagado

        for (v = 0; v < 16; v = v + 1) begin
            digit = v;
            #10;
            if (seg !== letters_to_seg(expected_letters[v])) begin
                $display("ERROR: digit=%0d: se esperaba seg=%b (%0s), se obtuvo %b",
                         v, letters_to_seg(expected_letters[v]), expected_letters[v], seg);
                errors = errors + 1;
            end
        end

        if (errors == 0)
            $display("PASS");
        else
            $display("FAIL: %0d errores", errors);

        $finish;
    end

endmodule
