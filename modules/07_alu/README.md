# Unidad aritmético-lógica (ALU) de 8 bits

## Concepto

Una **ALU** (*Arithmetic Logic Unit*) es el bloque de un procesador que hace las operaciones: recibe dos operandos y un **código de operación**, y devuelve el resultado. `alu` hace cuatro operaciones de 8 bits elegidas con `ALU_Sel`: suma, resta, XOR y AND.

Las dos operaciones aritméticas usan **un solo sumador**, el [Brent-Kung de 8 bits](../06_brent_kung_8bit/). La resta no necesita un circuito propio, porque se reescribe como una suma en **complemento a dos**:

```
A − B = A + (−B) = A + (~B + 1)
```

`~B` invierte los bits de `B` (complemento a uno), y el `+1` entra por el acarreo de entrada del sumador. Así, el mismo `brent_kung_8bit` calcula `A + B + 0` para la suma y `A + ~B + 1` para la resta. Solo cambian el operando `B` y `Cin`, y los dos dependen del bit `ALU_Sel[0]`.

Las operaciones lógicas no necesitan sumador: son una XOR y una AND bit a bit. Al final, un multiplexor elige qué resultado sale por `ALU_Result` según `ALU_Sel`.

### Acarreo y préstamo

La salida `CarryOrBorrow` cambia de significado según la operación:

- **Suma**: es el acarreo `Cout` del sumador. Vale 1 si el resultado no cabe en 8 bits (por ejemplo, `ff + 01`).
- **Resta**: es el **préstamo** (*borrow*), que vale 1 si `B > A`, es decir, si la resta sin signo "se pasa de cero". En complemento a dos, el sumador da `Cout = 1` cuando **no** hay préstamo, así que `BorrowOut = ~CarryOut`.
- **XOR y AND**: vale siempre 0.

| Puerto | Dirección | Ancho | Descripción |
|--------|-----------|-------|-------------|
| `A`, `B` | `input` | 8 bits | Operandos |
| `ALU_Sel` | `input` | 2 bits | Código de operación |
| `ALU_Result` | `output` | 8 bits | Resultado |
| `CarryOrBorrow` | `output` | 1 bit | Acarreo (suma), préstamo (resta) o 0 (lógicas) |

## Tabla de verdad

Con 2¹⁸ combinaciones de entrada, la tabla útil es la de **operaciones por código**:

| `ALU_Sel` | Operación | `ALU_Result` | `CarryOrBorrow` | Entradas del sumador |
|-----------|-----------|--------------|-----------------|----------------------|
| `00` | Suma  | `A + B` (módulo 256) | `Cout` | `B`, `Cin = 0` |
| `01` | Resta | `A − B` (módulo 256) | `~Cout` (préstamo) | `~B`, `Cin = 1` |
| `10` | XOR   | `A ⊕ B` | 0 | `B`, `Cin = 0` (resultado descartado) |
| `11` | AND   | `A · B` | 0 | `~B`, `Cin = 1` (resultado descartado) |

Estos son los 11 casos del testbench, con la salida del sumador interno (`uut.Sum_out`, `uut.CarryOut`) obtenida por sondeo:

| A | B | `ALU_Sel` | Sumador recibe | `Sum_out` | `CarryOut` | `ALU_Result` | `CarryOrBorrow` | Qué muestra |
|---|---|-----------|----------------|-----------|------------|--------------|-----------------|-------------|
| 03 | 01 | `00` | `03 + 01 + 0` | 04 | 0 | 04 | 0 | Suma simple |
| 00 | 00 | `00` | `00 + 00 + 0` | 00 | 0 | 00 | 0 | Cero |
| ff | 01 | `00` | `ff + 01 + 0` | 00 | 1 | 00 | 1 | Desbordamiento: 256 no cabe en 8 bits |
| 03 | 01 | `01` | `03 + fe + 1` | 02 | 1 | 02 | 0 | Resta simple: `Cout = 1` significa que no hay préstamo |
| 01 | 03 | `01` | `01 + fc + 1` | fe | 0 | fe | 1 | `1 − 3`: préstamo; `fe` = 254 = −2 en complemento a dos |
| 00 | 00 | `01` | `00 + ff + 1` | 00 | 1 | 00 | 0 | `0 − 0`: caso límite de `B = 0` (ver observaciones) |
| ff | 00 | `01` | `ff + ff + 1` | ff | 1 | ff | 0 | `B = 0` con `A` máximo |
| f0 | 5a | `10` | `f0 + 5a + 0` | 4a | 1 | aa | 0 | XOR; el `CarryOut` del sumador se ignora |
| 00 | 00 | `10` | `00 + 00 + 0` | 00 | 0 | 00 | 0 | XOR de ceros |
| f0 | 5a | `11` | `f0 + a5 + 1` | 96 | 1 | 50 | 0 | AND; el sumador calcula una resta que nadie usa |
| ff | 00 | `11` | `ff + ff + 1` | ff | 1 | 00 | 0 | AND con cero |

## Ecuaciones booleanas

Tal como están en [alu.v](alu.v), con `s₀ = ALU_Sel[0]` y `s₁ = ALU_Sel[1]`:

**Operandos del sumador**

```
B_Complement = ~B
B_adder      = s₀ ? B_Complement : B          = B ⊕ {8{s₀}}
Cin          = s₀
{CarryOut, Sum_out} = A + B_adder + Cin       (brent_kung_8bit adder)
```

`B ⊕ {8{s₀}}` es la forma habitual en hardware: cada bit de `B` pasa por una XOR con `s₀`, que lo invierte solo cuando `s₀ = 1`.

**Resultados parciales**

```
Diff_out   = Sum_out
BorrowOut  = ~CarryOut
XOR_Result = A ⊕ B
AND_Result = A · B
```

**Multiplexor de salida**

```
ALU_Result    = s₁ ? (s₀ ? AND_Result : XOR_Result)
                   : (s₀ ? Diff_out   : Sum_out)
CarryOrBorrow = s₁ ? 0 : (s₀ ? BorrowOut : CarryOut)
```

### Observaciones sobre el código

- **El `+1` entra por `Cin`, no se suma antes.** La versión original calculaba `B_Resta = ~B + 1` en 8 bits y pasaba `Cin = 0`. Con `B = 0`, `~B + 1 = ff + 1` desborda a `00` y el acarreo de ese `+1` se perdía. El sumador recibía `A + 00`, daba `Cout = 0` y la ALU señalaba préstamo en `0 − 0` y `ff − 0`. El testbench lo detectó (`FAIL: 2 errores`) y se corrigió al incorporar el módulo al repositorio. Pasar el `+1` por `Cin` es la forma estándar: el sumador hace la suma de 9 bits completa y el acarreo nunca se pierde.
- **El sumador siempre está activo.** En las operaciones lógicas, `brent_kung_8bit` sigue calculando (en `11`, una resta) y el multiplexor descarta su resultado. Funcionalmente no importa. En un circuito real, el sumador consumiría energía en cada cambio de entradas.
- **Solo hay indicadores sin signo.** `CarryOrBorrow` sirve para números sin signo (0…255). La ALU no tiene indicador de **desbordamiento con signo** (`V`) ni de **cero** (`Z`), que suelen tener las ALU de los procesadores. Por ejemplo, `7f + 01 = 80` da `CarryOrBorrow = 0`, pero con signo es `127 + 1 = −128`, un desbordamiento.
- **`Diff_out` y `BorrowOut` son nombres**, no lógica: `Diff_out` es el mismo cable que `Sum_out`. Sirven para que el multiplexor se lea como "diferencia" o "suma" según la operación.

## Diagrama de bloques

![Ruta de datos de la ALU](../../docs/img/alu.drawio.svg)

- El **multiplexor pequeño** de la izquierda es la expresión `ALU_Sel[0] ? B_Complement : B` escrita en la conexión del puerto `B`. Con el mismo bit `ALU_Sel[0]` como `Cin`, el sumador calcula `A + B` o `A + ~B + 1`.
- Los **dos multiplexores de la derecha** son el bloque `always @(*)`: eligen `ALU_Result` y `CarryOrBorrow` según `ALU_Sel`. `Sum_out` entra por `00` y, con el nombre `Diff_out`, por `01`.
- Las etiquetas azules son conexiones a `ALU_Sel`; no se dibujan los cables para no cruzar todo el diagrama.

El archivo `.drawio.svg` se puede abrir y editar en [draw.io](https://app.diagrams.net/).

## Teoría de Verilog

Lo anterior se explica en [00](../00_hello/README.md#teoría-de-verilog)–[06](../06_brent_kung_8bit/README.md#teoría-de-verilog). Hasta aquí, todos los diseños eran `assign` e instancias. `alu` es el primero con un **bloque de procedimiento** dentro del diseño y su testbench es el primero con una `task`.

### Varias señales en una declaración

```verilog
input wire [7:0] A, B,          // A y B comparten dirección, tipo y ancho
```

Todas las señales de la lista comparten la declaración: aquí, `A` y `B` son entradas de 8 bits. Es lo mismo que escribir dos líneas.

### Asignación en la declaración de un `wire`

```verilog
wire [7:0] B_Complement = ~B;
```

Es una abreviatura de `wire [7:0] B_Complement;` seguido de `assign B_Complement = ~B;`. Sigue siendo una **asignación continua**, no un valor inicial. Esto solo pasa con los `wire`: en un `reg` (como `integer errors = 0` en los testbenches), el `=` de la declaración sí es un valor inicial, que se asigna una vez en t = 0.

### El operador condicional `? :`

```verilog
.B(ALU_Sel[0] ? B_Complement : B)
```

`condición ? a : b` vale `a` si la condición es 1 y `b` si es 0. En hardware es un **multiplexor** 2 a 1. Se puede anidar, como en las ecuaciones de arriba, y usar en cualquier expresión: en un `assign`, dentro de un `always` o, como aquí, directamente en la **conexión de un puerto de entrada**. El compilador crea el multiplexor fuera de la instancia. Un puerto de **salida**, en cambio, debe conectarse a una señal (o a una concatenación de señales), no a una expresión.

### `always @(*)`: lógica combinacional con procedimiento

```verilog
output reg [7:0] ALU_Result,
...
always @(*) begin
    if (ALU_Sel[1]) begin
        ALU_Result = ALU_Sel[0] ? AND_Result : XOR_Result;
        CarryOrBorrow = 1'b0;
    end else begin
        ALU_Result = ALU_Sel[0] ? Diff_out : Sum_out;
        CarryOrBorrow = ALU_Sel[0] ? BorrowOut : CarryOut;
    end
end
```

- **`always`** es como `initial`, pero se repite indefinidamente. `@(...)` es la **lista de sensibilidad**: el bloque espera a que cambie alguna de esas señales y entonces se ejecuta de principio a fin.
- **`@(*)`** pone en la lista todas las señales que el bloque lee (Verilog-2001). Así, el bloque se recalcula cada vez que cambia cualquier entrada, igual que un `assign`. Escribir la lista a mano (`@(ALU_Sel or Sum_out or ...)`) y olvidar una señal produce una simulación que no coincide con el hardware sintetizado.
- Las salidas que se asignan dentro del `always` se declaran **`reg`** (`output reg`). Como se explicó en [00](../00_hello/README.md#wire-y-reg), `reg` no significa registro: este bloque es puramente combinacional y se sintetiza como puertas.
- Dentro de un `always` combinacional se usa la asignación **bloqueante `=`**: cada línea se ejecuta en orden, como en un programa. La otra asignación, `<=`, se explica en [09_program_counter](../09_program_counter/).

### `if`/`else` y los latches

`if`/`else` solo existe dentro de bloques de procedimiento (`initial`, `always`). En un `always @(*)`, describe un multiplexor.

Hay una regla importante: **en cada camino posible, el bloque debe asignar todas sus salidas.** Por eso las dos ramas asignan `ALU_Result` **y** `CarryOrBorrow`, aunque en las lógicas el valor sea un 0 fijo. Si en alguna rama no se asignara `CarryOrBorrow`, la señal tendría que "recordar" su valor anterior, y para eso el sintetizador crea un **latch**, un elemento de memoria que nadie pidió y que suele indicar un error.

### `case`: otra forma de decodificar el código de operación

`alu.v` decodifica `ALU_Sel` bit a bit, con `if` y `? :`. La forma más habitual de escribir una ALU es con `case`, que compara una expresión con varios valores:

```verilog
always @(*) begin
    case (ALU_Sel)
        2'b00: {CarryOrBorrow, ALU_Result} = A + B;
        2'b01: begin ALU_Result = A - B; CarryOrBorrow = (A < B); end
        2'b10: begin ALU_Result = A ^ B; CarryOrBorrow = 1'b0;    end
        2'b11: begin ALU_Result = A & B; CarryOrBorrow = 1'b0;    end
    endcase
end
```

Esta versión es de **comportamiento** (ver [niveles de abstracción](../02_half_adder/README.md#niveles-de-abstracción)): usa `+` y `-` y deja que el sintetizador elija el sumador. Se comprobó en el scratchpad que da las mismas salidas que `alu` en las 2¹⁸ combinaciones. El diseño del repositorio instancia el Brent-Kung para que se vea **qué** sumador hay dentro. Si un `case` no cubre todos los valores, hace falta una rama `default:` para no crear latches.

### Jerarquía de tres niveles

`alu` instancia `brent_kung_8bit`, que instancia las celdas de `04`. `make` pasa `-y` con todas las carpetas de `modules/` (ver [03](../03_full_adder/README.md#cómo-encuentra-el-compilador-los-módulos-iverilog--y)), así que el compilador encuentra los tres niveles sin `` `include ``. Los nombres jerárquicos llegan hasta el fondo: `alu_tb.uut.adder.gc37.Gij` es el acarreo `c₈` dentro del sumador de la ALU.

### `task` en el testbench

[alu_tb.v](alu_tb.v) agrupa "aplicar entradas, esperar y comprobar" en una **tarea**:

```verilog
task check;
    input [7:0] tA;
    input [7:0] tB;
    input [1:0] tSel;
    input [7:0] expResult;
    input expCarry;
    begin
        A = tA; B = tB; ALU_Sel = tSel;
        #1;
        if (ALU_Result !== expResult || CarryOrBorrow !== expCarry) begin
            $display("ERROR: ...");
            errors = errors + 1;
        end
    end
endtask

check(8'd1, 8'd3, 2'b01, 8'd254, 1'b1);   // 1 − 3 = 254 con préstamo
```

- Una `task` es como una subrutina: recibe argumentos (`input`) y ejecuta sentencias. Puede contener retardos (`#1`), algo que no puede hacer una `function`, que se usa para cálculos instantáneos que devuelven un valor.
- La tarea lee y escribe directamente `A`, `B`, `ALU_Sel` y `errors`, que están declaradas en el módulo del testbench.
- Cada caso de prueba ocupa una línea con su resultado esperado, así que añadir un caso es añadir una llamada.
- Los argumentos pueden ser expresiones constantes, como `8'hf0 ^ 8'h5a`: el testbench calcula el valor esperado con el operador de Verilog en lugar de escribirlo a mano.

Esta prueba **no es exhaustiva**: comprueba 11 casos elegidos (uno o más por operación y los límites: cero, desbordamiento, préstamo y `B = 0`). El sumador ya está probado de forma exhaustiva en [06](../06_brent_kung_8bit/), así que aquí basta con comprobar la selección y el complemento a dos.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=alu              # 11 casos, 1 ns cada uno → 11 ns
gtkwave build/alu_tb.vcd
```

El testbench imprime `PASS` si los 11 casos dan el resultado y el acarreo/préstamo esperados.

## Qué observar en el VCD

![Captura de GTKWave de alu](../../docs/gtkwave/alu_gtkwave.png)

La captura muestra el intervalo 2–10 ns con el marcador a los 4 ns (`1 − 3`): el sumador recibe `FC` (`~03`) y `Cin = 1`, da `Sum_out = FE` con `CarryOut = 0`, y la ALU señala préstamo.

Añade `A`, `B`, `ALU_Result` en hexadecimal y `ALU_Sel`, `CarryOrBorrow` en binario. Desde `uut`, añade `B_Complement`, `Sum_out`, `CarryOut` y `BorrowOut`, y desde `uut.adder`, `B` y `Cin`, para ver qué recibe el sumador.

| Instante | A | B | `ALU_Sel` | Qué mirar |
|----------|---|---|-----------|-----------|
| 2 ns  | ff | 01 | `00` | Desbordamiento: `Sum_out = 00`, `CarryOut = 1` → `CarryOrBorrow = 1` |
| 3 ns  | 03 | 01 | `01` | `uut.adder.B = fe` (el `~B`) y `uut.adder.Cin = 1`; `CarryOut = 1`, `BorrowOut = 0` |
| 4 ns  | 01 | 03 | `01` | Préstamo: `Sum_out = fe`, `CarryOut = 0`, `CarryOrBorrow = 1` |
| 5 ns  | 00 | 00 | `01` | El caso de la corrección: `uut.adder.B = ff`, `Cin = 1` → `CarryOut = 1`, sin préstamo |
| 9 ns  | f0 | 5a | `11` | `Sum_out = 96` y `CarryOut = 1`, pero `ALU_Result = 50` (AND) y `CarryOrBorrow = 0` |

- **El multiplexor en acción**: `Sum_out` cambia en cada caso aunque la operación sea lógica. `ALU_Result` solo lo sigue cuando `ALU_Sel[1] = 0`.
- **`uut.adder.B` frente a `B`**: en los casos con `ALU_Sel[0] = 1` (resta y AND), el sumador recibe el complemento de `B`.
- La simulación termina en 11 ns.
