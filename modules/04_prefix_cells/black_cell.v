module black_cell (
    input wire Gik,
    input wire Pik,
    input wire Gkj,
    input wire Pkj,
    output wire Gij,
    output wire Pij
);

    wire aux;

    assign aux = (Pik & Gkj);
    assign Gij = (aux | Gik);
    assign Pij = (Pik & Pkj);

endmodule
