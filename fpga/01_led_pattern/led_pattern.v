// Primer diseño para la placa: un patrón fijo en los 8 LEDs.
// No es simétrico ni se parece a su complemento, así que en la placa
// se nota si el bus está al revés o si los LEDs fueran activos a nivel bajo.
module led_pattern (
    output wire [7:0] led
);

    assign led = 8'b1000_0011;

endmodule
