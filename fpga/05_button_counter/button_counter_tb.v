`timescale 1ns/1ns

module button_counter_tb;

    localparam S = 4;        // STABLE_CYCLES; en la placa son 2_000_000

    reg  clk = 0;
    reg  btn_inc = 1, btn_clr = 1, btn_raw = 1;   // activos a nivel bajo: 1 = suelto
    wire [7:0] led;
    integer errors = 0;
    integer i;

    button_counter #(.STABLE_CYCLES(S)) uut (
        .clk(clk), .btn_inc(btn_inc), .btn_clr(btn_clr), .btn_raw(btn_raw), .led(led)
    );

    always #5 clk = ~clk;

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("button_counter_tb.vcd");
            $dumpvars(0, button_counter_tb);
        end
    end

    task wait_cycles(input integer n);
        integer k;
        for (k = 0; k < n; k = k + 1) @(negedge clk);
    endtask

    // btn_inc a v durante n ciclos: sirve para pulsaciones limpias y para rebotes
    task inc(input v, input integer n);
        begin
            btn_inc = v;
            wait_cycles(n);
        end
    endtask

    // Pulsación con rebotes al pulsar y al soltar: 4 flancos de bajada de btn_inc
    task bouncy_press;
        begin
            inc(0, 1); inc(1, 1); inc(0, 2); inc(1, 1); inc(0, 3 * S);   // 3 flancos
            inc(1, 1); inc(0, 1); inc(1, 3 * S);                         // 1 más
        end
    endtask

    task check(input [7:0] exp, input [8*24-1:0] what);
        if (led !== exp) begin
            $display("ERROR: %0s: se esperaba led=%0d, se obtuvo %b", what, exp, led);
            errors = errors + 1;
        end
    endtask

    initial begin
        @(negedge clk);

        // program_counter no tiene reset: q vale x hasta que btn_clr lo carga
        btn_clr = 0; wait_cycles(3 * S);
        btn_clr = 1; wait_cycles(3 * S);
        check(0, "reset");

        // Pulsaciones limpias: +1 al pulsar (no al soltar), y nada más aunque
        // se mantenga pulsado
        for (i = 1; i <= 5; i = i + 1) begin
            inc(0, 3 * S);
            check(i, "pulsado");
            inc(1, 3 * S);
            check(i, "soltado");
        end

        // Con rebotes y antirrebote: sigue siendo +1
        bouncy_press;
        check(6, "rebotes, filtrado");

        // Con rebotes y btn_raw pulsado: cuenta cada flanco del rebote
        btn_raw = 0; wait_cycles(3 * S);
        bouncy_press;
        check(10, "rebotes, crudo");
        btn_raw = 1; wait_cycles(3 * S);

        // Vuelta a 0 desde un valor distinto de 0
        btn_clr = 0; wait_cycles(3 * S);
        btn_clr = 1; wait_cycles(3 * S);
        check(0, "segundo reset");

        if (errors == 0)
            $display("PASS");
        else
            $display("FAIL: %0d errores", errors);

        $finish;
    end

endmodule
