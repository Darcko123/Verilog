module magnitude_comparator_4bit (
    input wire [3:0] A, B,
    output wire ALessB, AGreaterB, AequalB
);

    wire NotA0, NotA1, NotA2, NotA3;
    wire NotB0, NotB1, NotB2, NotB3;

    assign NotA3 = ~A[3];
    assign NotA2 = ~A[2];
    assign NotA1 = ~A[1];
    assign NotA0 = ~A[0];

    assign NotB3 = ~B[3];
    assign NotB2 = ~B[2];
    assign NotB1 = ~B[1];
    assign NotB0 = ~B[0];

    wire AND00, AND01, AND10, AND11, AND20, AND21, AND30, AND31;

    assign AND31 = (NotA3 & B[3]);
    assign AND30 = (NotB3 & A[3]);

    assign AND21 = (NotA2 & B[2]);
    assign AND20 = (NotB2 & A[2]);

    assign AND11 = (NotA1 & B[1]);
    assign AND10 = (NotB1 & A[1]);

    assign AND01 = (NotA0 & B[0]);
    assign AND00 = (NotB0 & A[0]);

    wire x3, x2, x1, x0;

    assign x3 = ~(AND31 | AND30);
    assign x2 = ~(AND21 | AND20);
    assign x1 = ~(AND11 | AND10);
    assign x0 = ~(AND01 | AND00);

    wire secondStage1, secondStage2, secondStage3, secondStage4, secondStage5, secondStage6;

    assign secondStage6 = (x3 & AND21);
    assign secondStage5 = (x3 & AND20);
    assign secondStage4 = (x3 & x2 & AND11);
    assign secondStage3 = (x3 & x2 & AND10);
    assign secondStage2 = (x3 & x2 & x1 & AND01);
    assign secondStage1 = (x3 & x2 & x1 & AND00);

    // Salidas
    assign ALessB = (AND31 | secondStage6 | secondStage4 | secondStage2);
    assign AGreaterB = (AND30 | secondStage5 | secondStage3 | secondStage1);
    assign AequalB = (x3 & x2 & x1 & x0);

endmodule
