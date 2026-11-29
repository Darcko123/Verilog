`timescale 1ns/1ns

module buffer_2in_tb;

    reg A;
    reg B;
    wire C;
    wire D;
    integer errors = 0;
    integer i, j;

    buffer_2in uut(A, B, C, D);

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("buffer_2in_tb.vcd");
            $dumpvars(0, buffer_2in_tb);
        end
    end

    initial begin
        for (i = 0; i < 2; i = i + 1) begin
            for (j = 0; j < 2; j = j + 1) begin
                A = i;
                B = j;
                #10;
                if (C !== A) begin
                    $display("ERROR: con A=%b se esperaba C=%b, se obtuvo C=%b", A, A, C);
                    errors = errors + 1;
                end
                if (D !== B) begin
                    $display("ERROR: con B=%b se esperaba D=%b, se obtuvo D=%b", B, B, D);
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
