`timescale 1ns/1ns

module magnitude_comparator_4bit_tb;

    reg [3:0] A;
    reg [3:0] B;
    wire ALessB;
    wire AGreaterB;
    wire AequalB;
    integer errors = 0;
    integer i, j;

    magnitude_comparator_4bit uut(
        .A(A),
        .B(B),
        .ALessB(ALessB),
        .AGreaterB(AGreaterB),
        .AequalB(AequalB)
    );

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("magnitude_comparator_4bit_tb.vcd");
            $dumpvars(0, magnitude_comparator_4bit_tb);
        end
    end

    initial begin
        for (i = 0; i < 16; i = i + 1) begin
            for (j = 0; j < 16; j = j + 1) begin
                A = i;
                B = j;
                #1;
                if (ALessB !== (A < B)) begin
                    $display("ERROR: A=%h B=%h, ALessB=%b (esperado %b)", A, B, ALessB, A < B);
                    errors = errors + 1;
                end
                if (AGreaterB !== (A > B)) begin
                    $display("ERROR: A=%h B=%h, AGreaterB=%b (esperado %b)", A, B, AGreaterB, A > B);
                    errors = errors + 1;
                end
                if (AequalB !== (A == B)) begin
                    $display("ERROR: A=%h B=%h, AequalB=%b (esperado %b)", A, B, AequalB, A == B);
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
