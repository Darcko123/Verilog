`timescale 1ns/1ns

module black_cell_tb;

    reg Gik;
    reg Pik;
    reg Gkj;
    reg Pkj;
    wire Gij;
    wire Pij;
    integer errors = 0;
    integer i, j, k, l;

    black_cell uut(
        .Gik(Gik),
        .Pik(Pik),
        .Gkj(Gkj),
        .Pkj(Pkj),
        .Gij(Gij),
        .Pij(Pij)
    );

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("black_cell_tb.vcd");
            $dumpvars(0, black_cell_tb);
        end
    end

    initial begin
        for (i = 0; i < 2; i = i + 1) begin
            for (j = 0; j < 2; j = j + 1) begin
                for (k = 0; k < 2; k = k + 1) begin
                    for (l = 0; l < 2; l = l + 1) begin
                        Gik = i;
                        Pik = j;
                        Gkj = k;
                        Pkj = l;
                        #1;
                        if (Gij !== ((Pik & Gkj) | Gik)) begin
                            $display("ERROR: Gik=%b Pik=%b Gkj=%b Pkj=%b, se esperaba Gij=%b, se obtuvo %b",
                                     Gik, Pik, Gkj, Pkj, (Pik & Gkj) | Gik, Gij);
                            errors = errors + 1;
                        end
                        if (Pij !== (Pik & Pkj)) begin
                            $display("ERROR: Gik=%b Pik=%b Gkj=%b Pkj=%b, se esperaba Pij=%b, se obtuvo %b",
                                     Gik, Pik, Gkj, Pkj, Pik & Pkj, Pij);
                            errors = errors + 1;
                        end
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
