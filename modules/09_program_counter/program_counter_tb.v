`timescale 1ns/1ns

module program_counter_tb;

    reg clk;
    reg load;
    reg enable;
    reg [7:0] dato;
    wire [7:0] q;
    integer errors = 0;
    integer n;
    reg [7:0] expected_q;

    program_counter uut(
        .clk(clk),
        .load(load),
        .dato(dato),
        .enable(enable),
        .q(q)
    );

    always #5 clk = ~clk;  // Periodo de 10 ns

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("program_counter_tb.vcd");
            $dumpvars(0, program_counter_tb);
        end
    end

    task check_cycle;
        input tLoad;
        input tEnable;
        input [7:0] tDato;
        input [7:0] tExpected;
        begin
            @(negedge clk);
            load = tLoad;
            enable = tEnable;
            dato = tDato;
            @(posedge clk);
            #1;
            if (q !== tExpected) begin
                $display("ERROR: load=%b enable=%b dato=%h, se esperaba q=%h, se obtuvo q=%h",
                         tLoad, tEnable, tDato, tExpected, q);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        clk = 0;
        load = 0;
        enable = 0;
        dato = 8'h00;

        // Carga inicial (el diseño no tiene pin de reset)
        check_cycle(1'b1, 1'b0, 8'haa, 8'haa);

        // Retención: sin load ni enable, q se mantiene
        for (n = 0; n < 3; n = n + 1)
            check_cycle(1'b0, 1'b0, 8'h00, 8'haa);

        // Incremento durante 5 ciclos
        expected_q = 8'haa;
        for (n = 0; n < 5; n = n + 1) begin
            expected_q = expected_q + 1;
            check_cycle(1'b0, 1'b1, 8'h00, expected_q);
        end

        // Nueva carga y tres incrementos
        check_cycle(1'b1, 1'b0, 8'h0f, 8'h0f);
        expected_q = 8'h0f;
        for (n = 0; n < 3; n = n + 1) begin
            expected_q = expected_q + 1;
            check_cycle(1'b0, 1'b1, 8'h00, expected_q);
        end

        // Desbordamiento: ff -> 00
        check_cycle(1'b1, 1'b0, 8'hff, 8'hff);
        check_cycle(1'b0, 1'b1, 8'h00, 8'h00);

        // load tiene prioridad sobre enable
        check_cycle(1'b1, 1'b1, 8'h55, 8'h55);

        if (errors == 0)
            $display("PASS");
        else
            $display("FAIL: %0d errores", errors);

        $finish;
    end

endmodule
