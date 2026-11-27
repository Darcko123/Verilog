`timescale 1ns/1ns

module full_adder_tb;

    reg a1;
    reg b1;
    reg cin1;
    wire s1;
    wire cout1;
    integer errors = 0;
    integer i, j, k;

    full_adder uut(a1, b1, cin1, s1, cout1);

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("full_adder_tb.vcd");
            $dumpvars(0, full_adder_tb);
        end
    end

    initial begin
        for (i = 0; i < 2; i = i + 1) begin
            for (j = 0; j < 2; j = j + 1) begin
                for (k = 0; k < 2; k = k + 1) begin
                    a1 = i;
                    b1 = j;
                    cin1 = k;
                    #10;
                    if (s1 !== (a1 ^ b1 ^ cin1)) begin
                        $display("ERROR: a=%b b=%b cin=%b, se esperaba s=%b, se obtuvo s=%b",
                                 a1, b1, cin1, a1 ^ b1 ^ cin1, s1);
                        errors = errors + 1;
                    end
                    if (cout1 !== ((a1 & b1) | (a1 & cin1) | (b1 & cin1))) begin
                        $display("ERROR: a=%b b=%b cin=%b, se esperaba cout=%b, se obtuvo cout=%b",
                                 a1, b1, cin1,
                                 (a1 & b1) | (a1 & cin1) | (b1 & cin1), cout1);
                        errors = errors + 1;
                    end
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
