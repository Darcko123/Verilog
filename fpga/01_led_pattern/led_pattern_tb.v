`timescale 1ns/1ns

module led_pattern_tb;

    wire [7:0] led;
    integer errors = 0;
    integer i;

    // Patrón esperado: se encienden led[7], led[1] y led[0]
    reg [7:0] expected = 8'b1000_0011;

    led_pattern uut(.led(led));

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("led_pattern_tb.vcd");
            $dumpvars(0, led_pattern_tb);
        end
    end

    initial begin
        #10;
        // Bit a bit, para que un fallo diga qué LED está mal
        for (i = 0; i < 8; i = i + 1) begin
            if (led[i] !== expected[i]) begin
                $display("ERROR: led[%0d] se esperaba %b, se obtuvo %b", i, expected[i], led[i]);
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
