# Contador de programa (program counter) de 8 bits

Llévalo a la placa → [fpga/04_program_counter_top](../../fpga/04_program_counter_top/): `program_counter` contando en binario en los LEDs de la Mimas Spartan 6, y [fpga/05_button_counter](../../fpga/05_button_counter/): contando pulsaciones, con `load` como reset.

## Concepto

El **contador de programa** (*program counter*, PC) es el registro de un procesador que guarda la dirección de la siguiente instrucción. En cada ciclo de reloj, normalmente, **se incrementa** para pasar a la instrucción siguiente. Cuando hay un salto, **se carga** con una dirección nueva. Y si el procesador se detiene, **mantiene** su valor.

`program_counter` hace exactamente esas tres cosas con un registro de 8 bits:

- `load = 1`: en el próximo flanco de subida del reloj, `q` toma el valor de `dato` (salto).
- `load = 0` y `enable = 1`: `q` se incrementa en 1 (siguiente instrucción).
- `load = 0` y `enable = 0`: `q` conserva su valor (pausa).

Es el primer circuito **secuencial** del repositorio. Todos los anteriores eran **combinacionales**: sus salidas dependían solo de las entradas en ese instante. Aquí, la salida depende también de lo que pasó antes, porque el registro **guarda un estado**, y solo cambia en el **flanco de subida** de `clk`. Entre flancos, las entradas pueden cambiar sin que `q` se entere.

`load` tiene **prioridad** sobre `enable`: si las dos valen 1, se carga `dato`. El diseño no tiene entrada de **reset**, así que al arrancar `q` vale `x` (desconocido) hasta la primera carga. El testbench usa `load` para dar el valor inicial.

| Puerto | Dirección | Ancho | Descripción |
|--------|-----------|-------|-------------|
| `clk`    | `input`  | 1 bit  | Reloj; el registro cambia en su flanco de subida |
| `load`   | `input`  | 1 bit  | Carga `dato` en `q` (prioritario) |
| `dato`   | `input`  | 8 bits | Valor a cargar |
| `enable` | `input`  | 1 bit  | Incrementa `q` si `load = 0` |
| `q`      | `output` | 8 bits | Valor actual del contador |

## Tabla de verdad

En un circuito secuencial, la tabla relaciona las entradas y el **estado actual** `q` con el **estado siguiente** `q⁺`, el valor de `q` tras el próximo flanco de subida de `clk`:

| `load` | `enable` | `q⁺` | Acción |
|--------|----------|------|--------|
| 1 | · | `dato` | Carga (salto) |
| 0 | 1 | `q + 1` (módulo 256) | Incremento |
| 0 | 0 | `q` | Retención |

`·` significa "cualquier valor". Como `q` tiene 8 bits, después de `ff` viene `00`: el contador **desborda** y vuelve a empezar.

Esta es la secuencia que aplica el testbench. Las entradas cambian en el flanco de bajada y `q` se actualiza en el siguiente flanco de subida:

| Flanco de subida | `load` | `enable` | `dato` | `q` después | Qué muestra |
|------------------|--------|----------|--------|-------------|-------------|
| 5 ns   | 0 | 0 | 00 | `xx` | Sin reset: `q` es desconocido |
| 15 ns  | 1 | 0 | aa | aa | Carga inicial |
| 25, 35, 45 ns | 0 | 0 | 00 | aa | Retención durante 3 ciclos |
| 55 … 95 ns | 0 | 1 | 00 | ab, ac, ad, ae, af | 5 incrementos |
| 105 ns | 1 | 0 | 0f | 0f | Nueva carga |
| 115 … 135 ns | 0 | 1 | 00 | 10, 11, 12 | 3 incrementos, con acarreo de `0f` a `10` |
| 145 ns | 1 | 0 | ff | ff | Carga del valor máximo |
| 155 ns | 0 | 1 | 00 | 00 | Desbordamiento: `ff + 1 = 00` |
| 165 ns | 1 | 1 | 55 | 55 | `load` y `enable` a la vez: gana `load` |

## Ecuaciones booleanas

**Ecuación del estado siguiente**, tal como la describe [program_counter.v](program_counter.v):

```
q⁺ = load ? dato : (enable ? q + 1 : q)
```

En forma de suma de productos, con `·` aplicada a cada bit de los vectores:

```
q⁺ = load·dato + ~load·enable·(q + 1) + ~load·~enable·q
```

`q + 1` es un incrementador de 8 bits: un sumador en el que el segundo operando vale `00000001`. Bit a bit, el bit `i` cambia cuando todos los bits por debajo valen 1:

```
(q + 1)ᵢ = qᵢ ⊕ (q₀ · q₁ · … · qᵢ₋₁)        ((q + 1)₀ = ~q₀)
```

### Observaciones sobre el código

- **No hay reset.** Al empezar la simulación, `q` vale `xx` y un `x + 1` sigue siendo `x`, así que el contador no arranca solo: hace falta una carga. En hardware real, el valor inicial de un registro sin reset es imprevisible. La sección de teoría muestra cómo se añadiría uno.
- **La retención no necesita código.** No hay rama `else q <= q;`: si ni `load` ni `enable` están activos, el bloque no asigna `q` y el registro conserva su valor (ver más abajo por qué aquí no es un problema, a diferencia de la ALU).
- **`dato` está en español.** Es el nombre original del puerto. Al normalizar el repositorio se renombraron módulos y archivos, pero no los puertos ni las señales internas.

## Diagrama de bloques

![Contador de programa: incrementador, dos multiplexores y registro](../../docs/img/program_counter.drawio.svg)

Los dos multiplexores son el `if`/`else if` del bloque `always`: primero decide `enable` entre `q + 1` y `q`, y luego `load` decide entre eso y `dato`, por eso `load` tiene prioridad. La salida `q` del registro vuelve a entrar al incrementador y al multiplexor: ese lazo es lo que le da memoria. El archivo `.drawio.svg` se puede abrir y editar en [draw.io](https://app.diagrams.net/).

## Teoría de Verilog

Lo anterior se explica en [00](../00_hello/README.md#teoría-de-verilog)–[08](../08_magnitude_comparator_4bit/README.md#teoría-de-verilog). El bloque `always @(*)` de [07_alu](../07_alu/README.md#always--lógica-combinacional-con-procedimiento) describía lógica combinacional. Este módulo usa `always` para lo que lo distingue: describir **registros**.

### `always @(posedge clk)`: lógica secuencial

```verilog
always @(posedge clk) begin
    if (load)
        q <= dato;
    else if (enable)
        q <= q + 1;
end
```

- **`posedge clk`** hace que el bloque se ejecute solo en el **flanco de subida** de `clk` (de 0 a 1). `negedge` es el flanco de bajada. Entre flancos, el bloque está parado aunque cambien `load`, `enable` o `dato`.
- Un sintetizador convierte cada `reg` asignado en un bloque `@(posedge clk)` en **flip-flops D**: aquí, 8, uno por bit de `q`. Ahora sí, a diferencia de [07](../07_alu/README.md#always--lógica-combinacional-con-procedimiento), `output reg` es un registro físico.
- El `if`/`else if` se convierte en la lógica que calcula la entrada `D` de los flip-flops (los dos multiplexores del diagrama). El orden de las condiciones fija la **prioridad**: se evalúa `load` primero.

### Retener sin `else`: flip-flop frente a latch

En [07](../07_alu/README.md#ifelse-y-los-latches), un camino sin asignar en un `always @(*)` creaba un **latch** no deseado. En un bloque `@(posedge clk)`, no asignar `q` en un camino es justo lo que se quiere: el flip-flop ya guarda su valor entre flancos, y el sintetizador lo implementa como un flip-flop con **habilitación** (*enable*). Escribir `else q <= q;` daría el mismo circuito.

### Asignación no bloqueante `<=`

Dentro de un bloque secuencial se usa **`<=`** (no bloqueante) en lugar de `=` (bloqueante):

| Asignación | Cuándo se actualiza la variable | Uso |
|------------|----------------------------------|-----|
| `a = b;`  | Inmediatamente; la línea siguiente ya ve el valor nuevo | Lógica combinacional (`always @(*)`) |
| `a <= b;` | Al final del instante de simulación; todas las líneas leen los valores **anteriores** al flanco | Lógica secuencial (`always @(posedge clk)`) |

La diferencia se ve al intercambiar dos registros:

```verilog
always @(posedge clk) begin a <= b; b <= a; end   // a=1, b=2  →  a=2, b=1  (intercambio)
always @(posedge clk) begin c = d;  d = c;  end   // c=1, d=2  →  c=2, d=2  (d lee el c nuevo)
```

Con `<=`, las dos asignaciones leen los valores anteriores al flanco y se actualizan a la vez, como hacen los flip-flops reales: todos capturan su entrada en el mismo flanco. Con `=`, la segunda línea ya ve el `c` nuevo y el intercambio se pierde. Los dos resultados se comprobaron en el scratchpad. La regla práctica es: **`<=` en bloques con reloj, `=` en bloques combinacionales**, y no mezclarlas en el mismo bloque.

### Ancho del incremento y desbordamiento

`q + 1` mezcla un `reg` de 8 bits con el literal `1`, que no tiene tamaño (mide 32 bits). La suma se calcula con el ancho mayor y el resultado se **trunca** a los 8 bits de `q` al asignarlo (ver [ancho de expresión](../02_half_adder/README.md#concatenación--) en 02). Por eso `ff + 1` da `00`: el bit 8 se pierde. En un contador de programa es el comportamiento esperado.

### Cómo se añadiría un reset

El diseño del repositorio no tiene reset. Las dos formas habituales de añadirlo son estas (comprobadas en el scratchpad):

```verilog
// Reset síncrono: solo actúa en el flanco de reloj
always @(posedge clk) begin
    if (rst)         q <= 8'h00;
    else if (load)   q <= dato;
    else if (enable) q <= q + 1;
end

// Reset asíncrono: actúa en cuanto rst sube, sin esperar al reloj
always @(posedge clk or posedge rst) begin
    if (rst)         q <= 8'h00;
    else if (load)   q <= dato;
    else if (enable) q <= q + 1;
end
```

En la prueba, con `rst` subiendo a los 2 ns, la versión asíncrona daba `q = 00` a los 3 ns y la síncrona seguía en `xx` hasta el flanco de los 5 ns. El reset va primero en el `if` para tener la máxima prioridad.

### Generar un reloj en el testbench

[program_counter_tb.v](program_counter_tb.v) genera el reloj con un `always` sin lista de sensibilidad:

```verilog
always #5 clk = ~clk;   // invierte clk cada 5 ns → periodo de 10 ns
...
initial begin
    clk = 0;            // imprescindible
```

- `always` sin `@` se repite sin fin: espera 5 ns, invierte `clk` y vuelve a empezar. Por eso este testbench **necesita** `$finish`: sin él, la simulación no terminaría nunca (ver [00](../00_hello/README.md#tareas-del-sistema)).
- `clk = 0` en el `initial` es imprescindible: un `reg` empieza valiendo `x`, y `~x = x`, así que sin valor inicial el reloj se quedaría en `x` para siempre. Se comprobó en el scratchpad.

### Esperar a un flanco: `@(posedge clk)` en el testbench

La `task` del testbench (ver [tareas en 07](../07_alu/README.md#task-en-el-testbench)) sincroniza cada comprobación con el reloj:

```verilog
task check_cycle;
    ...
    begin
        @(negedge clk);                     // 1. espera al flanco de bajada
        load = tLoad; enable = tEnable; dato = tDato;
        @(posedge clk);                     // 2. espera al flanco de subida (el registro cambia)
        #1;                                 // 3. deja que se actualice q
        if (q !== tExpected) ...
    end
endtask
```

- `@(evento)` detiene el bloque hasta que ocurre el evento. Dentro de una `task`, eso hace que cada llamada dure **un ciclo de reloj**.
- **Las entradas cambian en el flanco de bajada**, a mitad de ciclo, lejos del flanco de subida. Si cambiaran justo en el flanco de subida, el resultado dependería del orden en que el simulador ejecuta los dos bloques (una **condición de carrera**). En hardware real equivale a respetar los tiempos de *setup* y *hold* de los flip-flops.
- La comprobación se hace **1 ns después** del flanco de subida, cuando `q` ya tiene su valor nuevo.

### Modelo de referencia en el testbench

En los incrementos, el valor esperado no se escribe a mano: el testbench lleva su propia copia del contador (`expected_q`) y la incrementa en cada ciclo:

```verilog
expected_q = 8'haa;
for (n = 0; n < 5; n = n + 1) begin
    expected_q = expected_q + 1;
    check_cycle(1'b0, 1'b1, 8'h00, expected_q);
end
```

Es la idea de los testbenches anteriores (comparar con `A + B`, `A < B`…) aplicada a un circuito con estado: el modelo de referencia también guarda estado.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=program_counter              # 16 ciclos de reloj; $finish a los 166 ns
gtkwave build/program_counter_tb.vcd
```

El testbench imprime `PASS` si `q` tiene el valor esperado después de cada uno de los 16 flancos comprobados (carga, retención, incremento, desbordamiento y prioridad de `load`).

## Qué observar en el VCD

![Captura de GTKWave de program_counter](../../docs/gtkwave/program_counter_gtkwave.png)

La captura muestra el intervalo 8–168 ns con el marcador a los 155 ns, en el desbordamiento `ff → 00`.

Este VCD está versionado en [docs/vcd/program_counter_tb.vcd](../../docs/vcd/program_counter_tb.vcd), así que se puede abrir sin simular: `gtkwave docs/vcd/program_counter_tb.vcd`. Añade `clk`, `load`, `enable`, `dato` y `q` (los dos últimos en hexadecimal).

| Instante | Qué mirar |
|----------|-----------|
| 0–15 ns   | `q = xx` (en rojo en GTKWave): sin reset, el registro no tiene valor |
| 10 ns     | Flanco de bajada: `load` sube y `dato = aa`. `q` **no** cambia todavía |
| 15 ns     | Flanco de subida: `q = aa`. El cambio de `q` coincide con el flanco, no con el de `load` |
| 25–45 ns  | `load = enable = 0`: `q` se mantiene en `aa` aunque el reloj siga |
| 55–95 ns  | `enable = 1`: `q` sube en cada flanco de subida (`ab` … `af`) |
| 155 ns    | `q` pasa de `ff` a `00`: desbordamiento |
| 165 ns    | `load = enable = 1` y `q = 55`: prioridad de `load` |
| 166 ns    | `$finish` |

- **Retardo de medio ciclo**: cada cambio de entradas (flanco de bajada) se refleja en `q` 5 ns después (flanco de subida). Es la diferencia visible entre un circuito secuencial y los combinacionales de los pasos anteriores, donde las salidas seguían a las entradas al instante.
- **`q` solo cambia en flancos de subida**: aunque `load`, `enable` y `dato` cambien a mitad de ciclo, `q` siempre cambia en múltiplos de 10 ns más 5 (15, 25, 35…).
