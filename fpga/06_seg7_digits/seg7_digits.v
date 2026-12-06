// Cuenta 0 -> 9 -> 0 a una cifra por segundo y la muestra en un display de
// 7 segmentos de cátodo común, conectado a la cabecera P1. La misma cifra sale
// en binario por LED3..LED0, para comparar.
module seg7_digits #(
    parameter DIVISOR = 100_000_000    // ciclos por cifra: 1 s a 100 MHz
) (
    input  wire       clk,
    output wire [3:0] led,
    output wire [6:0] seg              // seg[0] = a ... seg[6] = g
);

    wire tick;
    reg [3:0] digit = 4'd0;

    tick_generator #(.DIVISOR(DIVISOR)) tg (
        .clk(clk),
        .tick(tick)
    );

    always @(posedge clk) begin
        if (tick)
            digit <= (digit == 4'd9) ? 4'd0 : digit + 1'b1;
    end

    seg7_decoder dec (
        .digit(digit),
        .seg(seg)
    );

    assign led = digit;

endmodule
