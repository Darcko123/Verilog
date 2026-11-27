module brent_kung_8bit (
    input wire [7:0] A,     // Operando A
    input wire [7:0] B,     // Operando B
    input wire Cin,         // Carry-in
    output wire [7:0] Sum,  // Salida de la suma
    output wire Cout        // Carry-Out
);

    // Lógica PG
    wire [7:0] P, G;

    pg_logic pg0(A[0], B[0], P[0], G[0]);
    pg_logic pg1(A[1], B[1], P[1], G[1]);
    pg_logic pg2(A[2], B[2], P[2], G[2]);
    pg_logic pg3(A[3], B[3], P[3], G[3]);
    pg_logic pg4(A[4], B[4], P[4], G[4]);
    pg_logic pg5(A[5], B[5], P[5], G[5]);
    pg_logic pg6(A[6], B[6], P[6], G[6]);
    pg_logic pg7(A[7], B[7], P[7], G[7]);

    wire G0_with_Cin;
    assign G0_with_Cin = G[0] | (P[0] & Cin);

    // Nivel 1
    wire [7:0] P_Stage1, G_Stage1;
    buffer_2in bf10(G0_with_Cin, P[0], G_Stage1[0], P_Stage1[0]);
    gray_cell gc11(G[1], P[1], G0_with_Cin, G_Stage1[1]);
    buffer_2in bf12(G[2], P[2], G_Stage1[2], P_Stage1[2]);
    black_cell bc13(G[3], P[3], G[2], P[2], G_Stage1[3], P_Stage1[3]);
    buffer_2in bf14(G[4], P[4], G_Stage1[4], P_Stage1[4]);
    black_cell bc15(G[5], P[5], G[4], P[4], G_Stage1[5], P_Stage1[5]);
    buffer_2in bf16(G[6], P[6], G_Stage1[6], P_Stage1[6]);
    black_cell bc17(G[7], P[7], G[6], P[6], G_Stage1[7], P_Stage1[7]);

    // Nivel 2
    wire [7:0] G_Stage2, P_Stage2;
    assign G_Stage2[0] = G_Stage1[0];
    assign P_Stage2[0] = P_Stage1[0];
    buffer_1in bf21(G_Stage1[1], G_Stage2[1]);
    assign G_Stage2[2] = G_Stage1[2];
    assign P_Stage2[2] = P_Stage1[2];
    gray_cell gc23(G_Stage1[3], P_Stage1[3], G_Stage1[1], G_Stage2[3]);
    assign G_Stage2[4] = G_Stage1[4];
    assign P_Stage2[4] = P_Stage1[4];
    buffer_2in bf25(G_Stage1[5], P_Stage1[5], G_Stage2[5], P_Stage2[5]);
    assign G_Stage2[6] = G_Stage1[6];
    assign P_Stage2[6] = P_Stage1[6];
    black_cell bc27(G_Stage1[7], P_Stage1[7], G_Stage1[5], P_Stage1[5], G_Stage2[7], P_Stage2[7]);

    // Nivel 3
    wire [7:0] G_Stage3, P_Stage3;
    assign G_Stage3[0] = G_Stage2[0];
    assign P_Stage3[0] = P_Stage2[0];
    assign G_Stage3[1] = G_Stage2[1];
    assign G_Stage3[2] = G_Stage2[2];
    assign P_Stage3[2] = P_Stage2[2];
    buffer_1in bf33(G_Stage2[3], G_Stage3[3]);
    assign G_Stage3[4] = G_Stage2[4];
    assign P_Stage3[4] = P_Stage2[4];
    assign G_Stage3[5] = G_Stage2[5];
    assign P_Stage3[5] = P_Stage2[5];
    assign G_Stage3[6] = G_Stage2[6];
    assign P_Stage3[6] = P_Stage2[6];
    gray_cell gc37(G_Stage2[7], P_Stage2[7], G_Stage2[3], G_Stage3[7]);

    // Nivel 4
    wire [7:0] G_Stage4, P_Stage4;
    assign G_Stage4[0] = G_Stage3[0];
    assign P_Stage4[0] = P_Stage3[0];
    assign G_Stage4[1] = G_Stage3[1];
    assign G_Stage4[2] = G_Stage3[2];
    assign P_Stage4[2] = P_Stage3[2];
    assign G_Stage4[3] = G_Stage3[3];
    assign G_Stage4[4] = G_Stage3[4];
    assign P_Stage4[4] = P_Stage3[4];
    assign G_Stage4[5] = G_Stage3[5];
    assign P_Stage4[5] = P_Stage3[5];
    assign G_Stage4[6] = G_Stage3[6];
    assign P_Stage4[6] = P_Stage3[6];
    buffer_1in bf47(G_Stage3[7], G_Stage4[7]);

    // Nivel 5
    wire [7:0] G_Stage5, P_Stage5;
    assign G_Stage5[0] = G_Stage4[0];
    assign P_Stage5[0] = P_Stage4[0];
    assign G_Stage5[1] = G_Stage4[1];
    assign G_Stage5[2] = G_Stage4[2];
    assign P_Stage5[2] = P_Stage4[2];
    assign G_Stage5[3] = G_Stage4[3];
    assign G_Stage5[4] = G_Stage4[4];
    assign P_Stage5[4] = P_Stage4[4];
    assign G_Stage5[5] = G_Stage4[5];
    assign P_Stage5[5] = P_Stage4[5];
    assign G_Stage5[6] = G_Stage4[6];
    assign P_Stage5[6] = P_Stage4[6];
    assign G_Stage5[7] = G_Stage4[7];

    // Nivel 6
    wire [7:0] G_Stage6, P_Stage6;
    assign G_Stage6[0] = G_Stage5[0];
    assign P_Stage6[0] = P_Stage5[0];
    assign G_Stage6[1] = G_Stage5[1];
    assign G_Stage6[2] = G_Stage5[2];
    assign P_Stage6[2] = P_Stage5[2];
    assign G_Stage6[3] = G_Stage5[3];
    assign G_Stage6[4] = G_Stage5[4];
    assign P_Stage6[4] = P_Stage5[4];
    gray_cell gc65(G_Stage5[5], P_Stage5[5], G_Stage5[3], G_Stage6[5]);
    assign G_Stage6[6] = G_Stage5[6];
    assign P_Stage6[6] = P_Stage5[6];
    assign G_Stage6[7] = G_Stage5[7];

    // Nivel 7
    wire [7:0] G_Stage7, P_Stage7;
    assign G_Stage7[0] = G_Stage6[0];
    assign P_Stage7[0] = P_Stage6[0];
    assign G_Stage7[1] = G_Stage6[1];
    gray_cell gc72(G_Stage6[2], P_Stage6[2], G_Stage6[1], G_Stage7[2]);
    assign G_Stage7[3] = G_Stage6[3];
    gray_cell gc74(G_Stage6[4], P_Stage6[4], G_Stage6[3], G_Stage7[4]);
    buffer_1in bf75(G_Stage6[5], G_Stage7[5]);
    gray_cell gc76(G_Stage6[6], P_Stage6[6], G_Stage6[5], G_Stage7[6]);
    assign G_Stage7[7] = G_Stage6[7];

    // Sumas finales
    assign Sum[0] = Cin ^ P[0];
    assign Sum[1] = G_Stage7[0] ^ P[1];
    assign Sum[2] = G_Stage7[1] ^ P[2];
    assign Sum[3] = G_Stage7[2] ^ P[3];
    assign Sum[4] = G_Stage7[3] ^ P[4];
    assign Sum[5] = G_Stage7[4] ^ P[5];
    assign Sum[6] = G_Stage7[5] ^ P[6];
    assign Sum[7] = G_Stage7[6] ^ P[7];

    // Carry-out final
    assign Cout = G_Stage7[7];

endmodule
