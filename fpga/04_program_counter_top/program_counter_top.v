// program_counter de modules/09 en la placa: cuenta un paso cada DIVISOR ciclos
// del reloj de 100 MHz y muestra q en los 8 LEDs (LED0 = bit menos significativo).
// Con DIVISOR = 25_000_000 son 4 pasos por segundo.
module program_counter_top #(
    parameter DIVISOR = 25_000_000    // ciclos entre cuentas; ajústalo con un cronómetro
) (
    input  wire       clk,
    output wire [7:0] led
);

    wire tick;

    tick_generator #(.DIVISOR(DIVISOR)) tg (
        .clk(clk),
        .tick(tick)
    );

    // Sin carga: load = 0 y dato = 0. El contador solo cuenta.
    program_counter pc (
        .clk(clk),
        .load(1'b0),
        .dato(8'd0),
        .enable(tick),
        .q(led)
    );

endmodule
