`timescale 1ns/1ns

module pg_logic_tb;

    reg a1;
    reg b1;
    wire p1;
    wire g1;
    integer errors = 0;
    integer i, j;

    pg_logic uut(a1, b1, p1, g1);

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("pg_logic_tb.vcd");
            $dumpvars(0, pg_logic_tb);
        end
    end

    initial begin
        for (i = 0; i < 2; i = i + 1) begin
            for (j = 0; j < 2; j = j + 1) begin
                a1 = i;
                b1 = j;
                #10;
                if (p1 !== (a1 ^ b1)) begin
                    $display("ERROR: a=%b b=%b, se esperaba p=%b, se obtuvo p=%b",
                             a1, b1, a1 ^ b1, p1);
                    errors = errors + 1;
                end
                if (g1 !== (a1 & b1)) begin
                    $display("ERROR: a=%b b=%b, se esperaba g=%b, se obtuvo g=%b",
                             a1, b1, a1 & b1, g1);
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
