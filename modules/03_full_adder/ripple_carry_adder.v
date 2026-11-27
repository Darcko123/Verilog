module ripple_carry_adder(
    input wire [3:0] a, b,
    input wire cin,
    output wire [3:0] s,
    output wire cout
);

    wire CS0, CS1, CS2;

    full_adder FA0(a[0], b[0], cin, s[0], CS0);
    full_adder FA1(a[1], b[1], CS0, s[1], CS1);
    full_adder FA2(a[2], b[2], CS1, s[2], CS2);
    full_adder FA3(a[3], b[3], CS2, s[3], cout);

endmodule
