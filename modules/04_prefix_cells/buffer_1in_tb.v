`timescale 1ns/1ns

module buffer_1in_tb;

    reg A;
    wire B;
    integer errors = 0;
    integer i;

    buffer_1in uut(A, B);

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("buffer_1in_tb.vcd");
            $dumpvars(0, buffer_1in_tb);
        end
    end

    initial begin
        for (i = 0; i < 2; i = i + 1) begin
            A = i;
            #10;
            if (B !== A) begin
                $display("ERROR: con A=%b se esperaba B=%b, se obtuvo B=%b", A, A, B);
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
