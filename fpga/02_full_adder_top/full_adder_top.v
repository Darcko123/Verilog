// full_adder de modules/03 en la placa: tres pulsadores -> sumador -> LEDs.
// Los pulsadores son activos a nivel bajo (pulsado = 0), así que se invierten
// antes de entrar al sumador. Los LEDs 7..5 repiten las entradas y los
// LEDs 1..0 muestran el resultado {cout, s}.
module full_adder_top (
    input  wire [2:0] sw,    // SW2 = a, SW1 = b, SW0 = cin
    output wire [7:0] led
);

    wire [2:0] pressed = ~sw;    // 1 = pulsador apretado

    full_adder fa (
        .a(pressed[2]),
        .b(pressed[1]),
        .cin(pressed[0]),
        .s(led[0]),
        .cout(led[1])
    );

    assign led[7:5] = pressed;   // LED7 = a, LED6 = b, LED5 = cin
    assign led[4:2] = 3'b000;    // separan las entradas del resultado

endmodule
