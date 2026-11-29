module pg_logic (
    input wire a, b,
    output wire p, g
);

    assign p = (a ^ b);
    assign g = (a & b);

endmodule
