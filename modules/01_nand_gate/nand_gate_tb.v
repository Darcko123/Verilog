`timescale 1ns/1ns

module nand_gate_tb;

    reg a1;
    reg b1;
    wire z1;
    integer errors = 0;
    integer i, j;

    nand_gate uut(a1, b1, z1);

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("nand_gate_tb.vcd");
            $dumpvars(0, nand_gate_tb);
        end
    end

    initial begin
        for (i = 0; i < 2; i = i + 1) begin
            for (j = 0; j < 2; j = j + 1) begin
                a1 = i;
                b1 = j;
                #10;
                if (z1 !== ~(a1 & b1)) begin
                    $display("ERROR: a=%b b=%b, se esperaba z=%b, se obtuvo z=%b",
                             a1, b1, ~(a1 & b1), z1);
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
