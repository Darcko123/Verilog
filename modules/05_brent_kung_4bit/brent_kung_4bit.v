module brent_kung_4bit (
    input wire [3:0] A,     // Operando A
    input wire [3:0] B,     // Operando B
    input wire Cin,         // Carry-in
    output wire [3:0] Sum,  // Salida de la suma
    output wire Cout        // Carry-Out
);

    // Lógica PG
    wire [3:0] P, G;

    pg_logic pg0(A[0], B[0], P[0], G[0]);
    pg_logic pg1(A[1], B[1], P[1], G[1]);
    pg_logic pg2(A[2], B[2], P[2], G[2]);
    pg_logic pg3(A[3], B[3], P[3], G[3]);

    wire G0_with_Cin;
    assign G0_with_Cin = G[0] | (P[0] & Cin);

    // Nivel 1
    wire [3:0] P_Stage1, G_Stage1;
    buffer_2in bf10(G0_with_Cin, P[0], G_Stage1[0], P_Stage1[0]);
    gray_cell gc11(G[1], P[1], G0_with_Cin, G_Stage1[1]);
    buffer_2in bf12(G[2], P[2], G_Stage1[2], P_Stage1[2]);
    black_cell bc13(G[3], P[3], G[2], P[2], G_Stage1[3], P_Stage1[3]);

    // Nivel 2
    wire [3:0] G_Stage2, P_Stage2;
    assign G_Stage2[0] = G_Stage1[0];
    assign P_Stage2[0] = P_Stage1[0];
    buffer_1in bf21(G_Stage1[1], G_Stage2[1]);
    assign G_Stage2[2] = G_Stage1[2];
    assign P_Stage2[2] = P_Stage1[2];
    gray_cell gc23(G_Stage1[3], P_Stage1[3], G_Stage1[1], G_Stage2[3]);

    // Nivel 3
    wire [3:0] G_Stage3, P_Stage3;
    assign G_Stage3[0] = G_Stage2[0];
    assign P_Stage3[0] = P_Stage2[0];
    assign G_Stage3[1] = G_Stage2[1];
    assign G_Stage3[2] = G_Stage2[2];
    assign P_Stage3[2] = P_Stage2[2];
    buffer_1in bf33(G_Stage2[3], G_Stage3[3]);

    // Nivel 4
    wire [3:0] G_Stage4, P_Stage4;
    assign G_Stage4[0] = G_Stage3[0];
    assign P_Stage4[0] = P_Stage3[0];
    assign G_Stage4[1] = G_Stage3[1];
    gray_cell gc72(G_Stage3[2], P_Stage3[2], G_Stage3[1], G_Stage4[2]);
    assign G_Stage4[3] = G_Stage3[3];

    // Sumas finales
    assign Sum[0] = Cin ^ P[0];
    assign Sum[1] = G_Stage4[0] ^ P[1];
    assign Sum[2] = G_Stage4[1] ^ P[2];
    assign Sum[3] = G_Stage4[2] ^ P[3];

    // Carry-out final
    assign Cout = G_Stage4[3];

endmodule
