`timescale 1ns/1ns

module alu_tb;

    reg [7:0] A;
    reg [7:0] B;
    reg [1:0] ALU_Sel;
    wire [7:0] ALU_Result;
    wire CarryOrBorrow;
    integer errors = 0;

    alu uut(
        .A(A),
        .B(B),
        .ALU_Sel(ALU_Sel),
        .ALU_Result(ALU_Result),
        .CarryOrBorrow(CarryOrBorrow)
    );

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("alu_tb.vcd");
            $dumpvars(0, alu_tb);
        end
    end

    task check;
        input [7:0] tA;
        input [7:0] tB;
        input [1:0] tSel;
        input [7:0] expResult;
        input expCarry;
        begin
            A = tA;
            B = tB;
            ALU_Sel = tSel;
            #1;
            if (ALU_Result !== expResult || CarryOrBorrow !== expCarry) begin
                $display("ERROR: A=%h B=%h sel=%b, se esperaba result=%h carry=%b, se obtuvo result=%h carry=%b",
                         tA, tB, tSel, expResult, expCarry, ALU_Result, CarryOrBorrow);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        // 00: suma (incluye cero y desbordamiento)
        check(8'd3,   8'd1, 2'b00, 8'd4,   1'b0);
        check(8'd0,   8'd0, 2'b00, 8'd0,   1'b0);
        check(8'hff,  8'd1, 2'b00, 8'd0,   1'b1);

        // 01: resta (incluye cero, préstamo y B = 0)
        check(8'd3,   8'd1, 2'b01, 8'd2,   1'b0);
        check(8'd1,   8'd3, 2'b01, 8'd254, 1'b1);
        check(8'd0,   8'd0, 2'b01, 8'd0,   1'b0);
        check(8'hff,  8'd0, 2'b01, 8'hff,  1'b0);

        // 10: XOR
        check(8'hf0,  8'h5a, 2'b10, 8'hf0 ^ 8'h5a, 1'b0);
        check(8'h00,  8'h00, 2'b10, 8'd0, 1'b0);

        // 11: AND
        check(8'hf0,  8'h5a, 2'b11, 8'hf0 & 8'h5a, 1'b0);
        check(8'hff,  8'h00, 2'b11, 8'd0, 1'b0);

        if (errors == 0)
            $display("PASS");
        else
            $display("FAIL: %0d errores", errors);

        $finish;
    end

endmodule
