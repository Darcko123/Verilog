`timescale 1ns/1ns

module debounce_tb;

    localparam S = 8;        // STABLE_CYCLES; en la placa son 2_000_000

    reg  clk = 0;
    reg  in  = 0;
    wire out;
    integer errors  = 0;
    integer changes = 0;     // cambios de nivel de out vistos hasta ahora
    reg     prev    = 0;     // out en el ciclo anterior
    integer i;

    debounce #(.STABLE_CYCLES(S)) uut (.clk(clk), .in(in), .out(out));

    always #5 clk = ~clk;

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("debounce_tb.vcd");
            $dumpvars(0, debounce_tb);
        end
    end

    // Pone la entrada a v (en el flanco de bajada, lejos del de subida) y la
    // mantiene n ciclos, contando cada cambio de out
    task hold(input v, input integer n);
        integer k;
        begin
            in = v;
            for (k = 0; k < n; k = k + 1) begin
                @(negedge clk);
                if (out !== prev) changes = changes + 1;
                prev = out;
            end
        end
    endtask

    task check(input integer exp_changes, input exp_out, input [8*24-1:0] what);
        begin
            if (changes !== exp_changes || out !== exp_out) begin
                $display("ERROR: %0s: se esperaban %0d cambios y out=%b, se obtuvieron %0d y out=%b",
                         what, exp_changes, exp_out, changes, out);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        @(negedge clk);
        hold(0, 2 * S);
        check(0, 0, "reposo");

        // Pulsar con rebotes: pulsos más cortos que S antes de quedarse a 1
        hold(1, 2); hold(0, 1); hold(1, 3); hold(0, S - 1); hold(1, 1); hold(0, 2);
        check(0, 0, "rebotes al pulsar");
        // Ya estable: out sube justo a los S + 2 ciclos, ni antes ni después
        hold(1, S + 1);
        check(0, 0, "pulsado, S + 1 ciclos");
        hold(1, 1);
        check(1, 1, "pulsado, S + 2 ciclos");
        hold(1, 2 * S);
        check(1, 1, "pulsado, estable");

        // Soltar con rebotes
        for (i = 1; i < S; i = i + 2) begin
            hold(0, i); hold(1, 1);
        end
        check(1, 1, "rebotes al soltar");
        hold(0, 2 * S);
        check(2, 0, "soltado");

        // Límite del filtro: S - 1 ciclos no pasan, S ciclos sí
        hold(1, S - 1); hold(0, 2 * S);
        check(2, 0, "pulso de S - 1 ciclos");
        hold(1, S); hold(0, 3 * S);
        check(4, 0, "pulso de S ciclos");

        if (errors == 0)
            $display("PASS");
        else
            $display("FAIL: %0d errores", errors);

        $finish;
    end

endmodule
