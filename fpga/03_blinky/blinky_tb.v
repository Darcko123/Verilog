`timescale 1ns/1ns

module blinky_tb;

    localparam DIVISOR = 4;  // en la placa son 50_000_000: aquí bastan 4 ciclos

    reg  clk = 0;
    wire led1;
    wire led2;
    integer errors = 0;
    integer k;               // ciclo actual: número de flancos de subida ya pasados

    blinky #(.DIVISOR(DIVISOR)) uut (.clk(clk), .led1(led1), .led2(led2));

    always #5 clk = ~clk;

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("blinky_tb.vcd");
            $dumpvars(0, blinky_tb);
        end
    end

    initial begin
        // led1 empieza en 0 y cambia cada DIVISOR ciclos: 0000 1111 0000 ...
        // led2 hace lo contrario: 1111 0000 1111 ...
        // Se mira en el flanco de bajada; el primero llega en el ciclo 1
        for (k = 1; k <= 8 * DIVISOR; k = k + 1) begin
            @(negedge clk);
            if (led1 !== (k / DIVISOR) % 2) begin
                $display("ERROR: ciclo %0d: se esperaba led1=%0d, se obtuvo %b",
                         k, (k / DIVISOR) % 2, led1);
                errors = errors + 1;
            end
            if (led2 !== 1 - (k / DIVISOR) % 2) begin
                $display("ERROR: ciclo %0d: se esperaba led2=%0d, se obtuvo %b",
                         k, 1 - (k / DIVISOR) % 2, led2);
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
