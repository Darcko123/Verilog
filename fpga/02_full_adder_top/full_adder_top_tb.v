`timescale 1ns/1ns

module full_adder_top_tb;

    reg  [2:0] abc;          // {a, b, cin}: 1 = pulsado
    wire [7:0] led;
    reg  [1:0] sum;          // a + b + cin cabe en 2 bits: {cout, s}
    reg  [7:0] expected;
    integer errors = 0;
    integer i;

    // Los pulsadores son activos a nivel bajo: el TB pone en sw lo que
    // pondría la placa, el complemento de lo pulsado
    full_adder_top uut(.sw(~abc), .led(led));

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("full_adder_top_tb.vcd");
            $dumpvars(0, full_adder_top_tb);
        end
    end

    initial begin
        for (i = 0; i < 8; i = i + 1) begin
            abc = i;
            #10;
            // LEDs 7..5 = entradas, 4..2 apagados, 1..0 = a + b + cin
            sum = abc[2] + abc[1] + abc[0];
            expected = {abc, 3'b000, sum};
            if (led !== expected) begin
                $display("ERROR: a=%b b=%b cin=%b, se esperaba led=%b, se obtuvo led=%b",
                         abc[2], abc[1], abc[0], expected, led);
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
