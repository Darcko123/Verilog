module program_counter(
    input wire clk,         // Señal de reloj
    input wire load,        // Señal de carga para dato
    input wire [7:0] dato,  // Entrada de 8 bits para cargar el contador
    input wire enable,      // Señal de habilitación
    output reg [7:0] q      // Salida de 8 bits, reg para asignaciones secuenciales
);

    // Bloque secuencial que actúa en el flanco positivo del reloj
    always @(posedge clk) begin
        if (load)       // Si load está activo, se carga el dato
            q <= dato;
        else if (enable) // Si enable está activo, se incrementa q
            q <= q + 1;
    end

endmodule
