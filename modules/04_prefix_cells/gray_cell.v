module gray_cell(
    input wire Gik,
    input wire Pik,
    input wire Gkj,
    output wire Gij
);

    wire aux;

    assign aux = (Pik & Gkj);
    assign Gij = (aux | Gik);

endmodule
