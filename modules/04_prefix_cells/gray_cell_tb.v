`timescale 1ns/1ns

module gray_cell_tb;

    reg Gik;
    reg Pik;
    reg Gkj;
    wire Gij;
    integer errors = 0;
    integer i, j, k;

    gray_cell uut(
        .Gik(Gik),
        .Pik(Pik),
        .Gkj(Gkj),
        .Gij(Gij)
    );

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("gray_cell_tb.vcd");
            $dumpvars(0, gray_cell_tb);
        end
    end

    initial begin
        for (i = 0; i < 2; i = i + 1) begin
            for (j = 0; j < 2; j = j + 1) begin
                for (k = 0; k < 2; k = k + 1) begin
                    Gik = i;
                    Pik = j;
                    Gkj = k;
                    #1;
                    if (Gij !== ((Pik & Gkj) | Gik)) begin
                        $display("ERROR: Gik=%b Pik=%b Gkj=%b, se esperaba Gij=%b, se obtuvo %b",
                                 Gik, Pik, Gkj, (Pik & Gkj) | Gik, Gij);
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
