`timescale 1ns/1ns

module tick_generator_tb;

    reg  clk = 0;
    wire tick4, tick5;
    integer errors = 0;
    integer k;               // ciclo actual: número de flancos de subida ya pasados

    // Dos instancias con distinto DIVISOR: potencia de 2 (contador justo, 2 bits)
    // y no potencia de 2 (contador de 3 bits que no llega a 7)
    tick_generator #(.DIVISOR(4)) uut4 (.clk(clk), .tick(tick4));
    tick_generator #(.DIVISOR(5)) uut5 (.clk(clk), .tick(tick5));

    always #5 clk = ~clk;    // 100 MHz, como la placa

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("tick_generator_tb.vcd");
            $dumpvars(0, tick_generator_tb);
        end
    end

    initial begin
        // Se mira a mitad de cada ciclo (flanco de bajada): el primero llega tras
        // un flanco de subida, por eso k empieza en 1. count empieza en 0,
        // así que tick vale 1 en los ciclos DIVISOR - 1, 2*DIVISOR - 1, ...
        for (k = 1; k <= 40; k = k + 1) begin
            @(negedge clk);
            if (tick4 !== (k % 4 == 3)) begin
                $display("ERROR: DIVISOR=4, ciclo %0d: se esperaba tick=%b, se obtuvo %b",
                         k, (k % 4 == 3), tick4);
                errors = errors + 1;
            end
            if (tick5 !== (k % 5 == 4)) begin
                $display("ERROR: DIVISOR=5, ciclo %0d: se esperaba tick=%b, se obtuvo %b",
                         k, (k % 5 == 4), tick5);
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
