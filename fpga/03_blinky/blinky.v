// LED1 y LED2 parpadean de forma invertida: cambian de estado con cada pulso de tick_generator.
// Con el reloj de 100 MHz y DIVISOR = 50_000_000, cambian cada 0.5 s: 1 Hz.
module blinky #(
    parameter DIVISOR = 50_000_000    // ciclos entre cambios de los LEDs; ajústalo con un cronómetro
) (
    input  wire clk,
    output reg  led1 = 1'b0,
    output reg  led2 = 1'b1
);

    wire tick;

    tick_generator #(.DIVISOR(DIVISOR)) tg (
        .clk(clk),
        .tick(tick)
    );

    always @(posedge clk) begin
        if (tick) begin
            led1 <= ~led1;
            led2 <= ~led2;
        end
    end

endmodule
