module full_adder(
    input wire a, b, cin,
    output wire s, cout
);

    wire salXor1, salAnd1, salAnd2;

    assign salXor1 = (a ^ b);

    assign s = (salXor1 ^ cin);
    assign salAnd1 = (salXor1 & cin);
    assign salAnd2 = (a & b);

    assign cout = (salAnd1 | salAnd2);

endmodule
