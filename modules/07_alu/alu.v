module alu (
    input wire [7:0] A, B,          // Entradas
    input wire [1:0] ALU_Sel,       // Selector  00 - SUMA   01 - RESTA  10 XOR  11 AND
    output reg [7:0] ALU_Result,    // Resultado Principal
    output reg CarryOrBorrow        // Acarreo de salida
);

    wire [7:0] Sum_out;     // Salida del sumador
    wire CarryOut;          // Acarreo de salida del sumador
    wire [7:0] Diff_out;    // Salida para resta
    wire BorrowOut;         // Préstamo de salida para resta

    wire [7:0] XOR_Result, AND_Result;  // Resultados lógicos

    // Complemento a uno de B; el +1 del complemento a dos entra por Cin del sumador
    wire [7:0] B_Complement = ~B;

    // Brent-Kung para suma y resta
    brent_kung_8bit adder(
        .A(A),
        .B(ALU_Sel[0] ? B_Complement : B),  // En resta se suma ~B
        .Cin(ALU_Sel[0]),                   // En resta se añade el +1 del complemento a dos
        .Sum(Sum_out),                      // Salida de la suma
        .Cout(CarryOut)                     // Acarreo de suma o préstamo invertido de resta
    );

    assign Diff_out = Sum_out;      // La resta se basa en A + B'
    assign BorrowOut = ~CarryOut;   // Préstamo de salida para resta

    // Operaciones lógicas
    assign XOR_Result = A ^ B;
    assign AND_Result = A & B;

    // Selección de resultados
    always @(*) begin
        if (ALU_Sel[1]) begin   // Operaciones lógicas
            ALU_Result = ALU_Sel[0] ? AND_Result : XOR_Result;
            CarryOrBorrow = 1'b0;   // Operaciones lógicas no usan acarreo/préstamo
        end else begin          // Operaciones aritméticas
            ALU_Result = ALU_Sel[0] ? Diff_out : Sum_out;
            CarryOrBorrow = ALU_Sel[0] ? BorrowOut : CarryOut;
        end
    end
endmodule
