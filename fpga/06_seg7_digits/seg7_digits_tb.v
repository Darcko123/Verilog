`timescale 1ns/1ns

module seg7_digits_tb;

    localparam DIVISOR = 3;  // en la placa son 100_000_000: aquí bastan 3 ciclos

    reg  clk = 0;
    wire [3:0] led;
    wire [6:0] seg;
    reg  [3:0] expected;     // cifra que debería verse en el ciclo k
    wire [6:0] expected_seg; // sus segmentos (seg7_decoder ya tiene su propio TB)
    integer errors = 0;
    integer k;               // ciclo actual: número de flancos de subida ya pasados

    seg7_digits #(.DIVISOR(DIVISOR)) uut (.clk(clk), .led(led), .seg(seg));

    // Comprueba que seg es la cifra de led, es decir, que el top conecta bien el
    // decodificador, no el decodificador en sí
    seg7_decoder ref_dec (.digit(expected), .seg(expected_seg));

    always #5 clk = ~clk;

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("seg7_digits_tb.vcd");
            $dumpvars(0, seg7_digits_tb);
        end
    end

    initial begin
        // La cifra cambia cada DIVISOR ciclos: 0 0 0 1 1 1 ... 9 9 9 0 0 0 ...
        // Dos vueltas completas, para ver el paso de 9 a 0 dos veces
        for (k = 1; k <= 20 * DIVISOR; k = k + 1) begin
            @(negedge clk);
            expected = (k / DIVISOR) % 10;
            #1;  // deja que expected_seg se actualice
            if (led !== expected || seg !== expected_seg) begin
                $display("ERROR: ciclo %0d: se esperaba led=%0d seg=%b, se obtuvo led=%0d seg=%b",
                         k, expected, expected_seg, led, seg);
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
