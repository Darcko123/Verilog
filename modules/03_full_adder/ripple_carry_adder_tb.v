`timescale 1ns/1ns

module ripple_carry_adder_tb;

    reg [3:0] a, b;
    reg cin;
    wire [3:0] s;
    wire cout;
    reg [4:0] expected;
    integer errors = 0;
    integer i, j, k;

    ripple_carry_adder uut(a, b, cin, s, cout);

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("ripple_carry_adder_tb.vcd");
            $dumpvars(0, ripple_carry_adder_tb);
        end
    end

    initial begin
        for (i = 0; i < 16; i = i + 1) begin
            for (j = 0; j < 16; j = j + 1) begin
                for (k = 0; k < 2; k = k + 1) begin
                    a = i;
                    b = j;
                    cin = k;
                    #1;
                    expected = a + b + cin;
                    if ({cout, s} !== expected) begin
                        $display("ERROR: a=%h b=%h cin=%b, se esperaba {cout,s}=%h, se obtuvo %h",
                                 a, b, cin, expected, {cout, s});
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
