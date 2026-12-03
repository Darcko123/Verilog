// Antirrebote de una entrada asíncrona (un pulsador).
//   1. Sincronizador de dos flip-flops: la entrada cambia cuando quiere, y el
//      primer flip-flop puede quedar metaestable; el segundo le da un ciclo
//      entero para decidirse antes de que nadie lo lea.
//   2. Contador de estabilidad: out solo copia la entrada sincronizada cuando
//      esta lleva STABLE_CYCLES ciclos seguidos distinta de out. Cada rebote
//      pone el contador a 0.
// Un pulso de STABLE_CYCLES ciclos pasa; uno de STABLE_CYCLES - 1, no.
// out cambia STABLE_CYCLES + 2 ciclos después de que la entrada se estabilice.
module debounce #(
    parameter STABLE_CYCLES = 2_000_000   // >= 2; 20 ms a 100 MHz
) (
    input  wire clk,
    input  wire in,         // asíncrona: directa del pin
    output reg  out = 0     // sincronizada y sin rebotes
);

    // sync[1] es la entrada sincronizada. SHREG_EXTRACT = "NO": sin él, XST
    // mete los dos flip-flops en una LUT como registro de desplazamiento
    // (SRLC16E), que no sirve de sincronizador.
    (* SHREG_EXTRACT = "NO" *) reg [1:0] sync = 2'b00;
    reg [$clog2(STABLE_CYCLES)-1:0] count = 0;

    always @(posedge clk) begin
        sync <= {sync[0], in};                  // registro de desplazamiento
        if (sync[1] == out)
            count <= 0;                         // igual que out: nada que hacer
        else if (count == STABLE_CYCLES - 1) begin
            out   <= sync[1];                   // estable el tiempo pedido
            count <= 0;
        end else
            count <= count + 1'b1;
    end

endmodule
