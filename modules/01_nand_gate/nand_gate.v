module nand_gate(
    input wire a, b,
    output wire z
);

    assign z = ~(a & b);

endmodule
