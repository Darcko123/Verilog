`timescale 1ns/1ns

module half_adder_tb;

    reg a1;
    reg b1;
    wire s1;
    wire c1;
    integer errors = 0;
    integer i, j;

    half_adder uut(a1, b1, s1, c1);

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("half_adder_tb.vcd");
            $dumpvars(0, half_adder_tb);
        end
    end

    initial begin
        for (i = 0; i < 2; i = i + 1) begin
            for (j = 0; j < 2; j = j + 1) begin
                a1 = i;
                b1 = j;
                #10;
                if (s1 !== (a1 ^ b1)) begin
                    $display("ERROR: a=%b b=%b, se esperaba s=%b, se obtuvo s=%b",
                             a1, b1, a1 ^ b1, s1);
                    errors = errors + 1;
                end
                if (c1 !== (a1 & b1)) begin
                    $display("ERROR: a=%b b=%b, se esperaba c=%b, se obtuvo c=%b",
                             a1, b1, a1 & b1, c1);
                    errors = errors + 1;
                end
            end
        end

        if (errors == 0)
            $display("PASS");
        else
            $display("FAIL: %0d errores", errors);

        $finish;
    end

endmodule
