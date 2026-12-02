`timescale 1ns/1ns

module program_counter_top_tb;

    localparam DIVISOR = 4;  // en la placa son 25_000_000: aquí bastan 4 ciclos

    reg  clk = 0;
    wire [7:0] led;
    integer errors = 0;
    integer k;               // ciclo actual: número de flancos de subida ya pasados

    program_counter_top #(.DIVISOR(DIVISOR)) uut (.clk(clk), .led(led));

    always #5 clk = ~clk;

    // program_counter no tiene reset ni valor inicial: en la FPGA, q arranca en 0
    // (valor de los flip-flops al configurar) y en simulación valdría x. Aquí se
    // le da ese mismo valor, porque el top no tiene entrada de carga.
    initial uut.pc.q = 8'd0;

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("program_counter_top_tb.vcd");
            $dumpvars(0, program_counter_top_tb);
        end
    end

    initial begin
        // q cuenta un paso cada DIVISOR ciclos y vuelve a 0 tras 255. Se mira en
        // el flanco de bajada; el primero llega en el ciclo 1. 300 pasos cubren
        // la vuelta completa
        for (k = 1; k <= 300 * DIVISOR; k = k + 1) begin
            @(negedge clk);
            if (led !== (k / DIVISOR) % 256) begin
                $display("ERROR: ciclo %0d: se esperaba led=%0d, se obtuvo %b",
                         k, (k / DIVISOR) % 256, led);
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
