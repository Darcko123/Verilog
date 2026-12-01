// Pulso de habilitación: tick vale 1 durante un ciclo de clk cada DIVISOR
// ciclos. No genera un reloj nuevo: quien lo usa sigue en el reloj de la placa
// y solo actúa en los ciclos con tick = 1 (clock enable).
module tick_generator #(
    parameter DIVISOR = 100_000_000    // ciclos entre pulsos (>= 2); 1 s a 100 MHz
) (
    input  wire clk,
    output wire tick
);

    // $clog2(DIVISOR) bits bastan para contar de 0 a DIVISOR - 1. Va directamente
    // en el rango: XST no admite $clog2 en un localparam (HDLCompiler:815).
    // Valor inicial = el de los flip-flops tras configurar la FPGA.
    reg [$clog2(DIVISOR)-1:0] count = 0;

    always @(posedge clk) begin
        if (tick)
            count <= 0;
        else
            count <= count + 1'b1;
    end

    assign tick = (count == DIVISOR - 1);

endmodule
