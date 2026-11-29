`timescale 1ns/1ns

module brent_kung_4bit_tb;

    reg [3:0] A;
    reg [3:0] B;
    reg Cin;
    wire [3:0] Sum;
    wire Cout;
    reg [4:0] expected;
    integer errors = 0;
    integer i, j, k;

    brent_kung_4bit uut(
        .A(A),
        .B(B),
        .Cin(Cin),
        .Sum(Sum),
        .Cout(Cout)
    );

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("brent_kung_4bit_tb.vcd");
            $dumpvars(0, brent_kung_4bit_tb);
        end
    end

    initial begin
        for (k = 0; k < 2; k = k + 1) begin
            for (i = 0; i < 16; i = i + 1) begin
                for (j = 0; j < 16; j = j + 1) begin
                    A = i;
                    B = j;
                    Cin = k;
                    #1;
                    expected = A + B + Cin;
                    if ({Cout, Sum} !== expected) begin
                        $display("ERROR: A=%h B=%h Cin=%b, se esperaba {Cout,Sum}=%h, se obtuvo %h",
                                 A, B, Cin, expected, {Cout, Sum});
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
