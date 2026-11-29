`timescale 1ns/1ns

module hello_tb;

    reg A;
    wire B;
    integer errors = 0;

    hello uut(A, B);

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("hello_tb.vcd");
            $dumpvars(0, hello_tb);
        end
    end

    initial begin
        A = 0;
        #20;
        if (B !== A) begin
            $display("ERROR: con A=%b se esperaba B=%b, se obtuvo B=%b", A, A, B);
            errors = errors + 1;
        end

        A = 1;
        #20;
        if (B !== A) begin
            $display("ERROR: con A=%b se esperaba B=%b, se obtuvo B=%b", A, A, B);
            errors = errors + 1;
        end

        A = 0;
        #20;
        if (B !== A) begin
            $display("ERROR: con A=%b se esperaba B=%b, se obtuvo B=%b", A, A, B);
            errors = errors + 1;
        end

        if (errors == 0)
            $display("PASS");
        else
            $display("FAIL: %0d errores", errors);

        $finish;
    end

endmodule
