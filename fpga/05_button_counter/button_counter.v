// Contador de pulsaciones: program_counter de modules/09 en los 8 LEDs.
//   btn_inc: +1 por pulsación.
//   btn_clr: vuelve a 0 (load con dato = 0).
//   btn_raw: mientras se mantiene, btn_inc se cuenta sin antirrebote.
// Los tres pulsadores son activos a nivel bajo (pulsado = 0).
module button_counter #(
    parameter STABLE_CYCLES = 2_000_000   // 20 ms a 100 MHz
) (
    input  wire       clk,
    input  wire       btn_inc,
    input  wire       btn_clr,
    input  wire       btn_raw,
    output wire [7:0] led
);

    // Camino filtrado: los tres pulsadores pasan por debounce (que ya sincroniza)
    wire inc_db, clr, raw_mode;
    debounce #(.STABLE_CYCLES(STABLE_CYCLES)) db_inc (.clk(clk), .in(~btn_inc), .out(inc_db));
    debounce #(.STABLE_CYCLES(STABLE_CYCLES)) db_clr (.clk(clk), .in(~btn_clr), .out(clr));
    debounce #(.STABLE_CYCLES(STABLE_CYCLES)) db_raw (.clk(clk), .in(~btn_raw), .out(raw_mode));

    // Camino crudo: solo el sincronizador, sin filtro. Cada rebote es un flanco.
    // Es igual que el de db_inc (misma entrada): XST deja uno solo (Xst:2261)
    (* SHREG_EXTRACT = "NO" *) reg [1:0] inc_sync = 2'b00;

    // Detección de flanco de subida: nivel de ahora y nivel del ciclo anterior
    reg inc_raw_q = 0, inc_db_q = 0;

    always @(posedge clk) begin
        inc_sync  <= {inc_sync[0], ~btn_inc};
        inc_raw_q <= inc_sync[1];
        inc_db_q  <= inc_db;
    end

    wire edge_raw = inc_sync[1] & ~inc_raw_q;
    wire edge_db  = inc_db & ~inc_db_q;

    program_counter pc (
        .clk(clk),
        .load(clr),
        .dato(8'd0),
        .enable(raw_mode ? edge_raw : edge_db),
        .q(led)
    );

endmodule
