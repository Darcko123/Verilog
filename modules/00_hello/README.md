# Hello (verificación del entorno)

## Concepto

`hello` es el paso 0 del recorrido. No enseña ningún bloque digital: sirve para comprobar que Icarus Verilog, `make` y GTKWave están instalados y que el flujo **compilar → simular → ver ondas** funciona antes de pasar a la puerta NAND.

El módulo es un **buffer**: copia la entrada `A` en la salida `B` mediante una asignación continua (`assign`). No tiene puertas ni retardo, así que `B` cambia en el mismo instante que `A`.

| Puerto | Dirección | Ancho | Descripción |
|--------|-----------|-------|-------------|
| `A`    | `input`   | 1 bit | Entrada     |
| `B`    | `output`  | 1 bit | Copia de `A` |

## Tabla de verdad

| A | B |
|---|---|
| 0 | 0 |
| 1 | 1 |

## Ecuaciones booleanas

```
B = A
```

En [hello.v](hello.v): `assign B = A;`

## Diagrama de bloques

```mermaid
graph LR
    A([A]) --> H[hello<br/>B = A] --> B([B])
```

## Teoría de Verilog

`hello` es el código más corto del repositorio, pero ya contiene la estructura que repiten todos los demás. Esta sección la explica una vez; los siguientes README solo explican lo que cada módulo añade.

### Estructura de un módulo

Un **módulo** es la unidad básica de Verilog: un bloque de hardware con entradas y salidas, como un circuito integrado. Siempre tiene cuatro partes:

```verilog
module hello (A, B);    // 1. Cabecera: nombre del módulo y lista de puertos

    input A;            // 2. Declaración de la dirección de cada puerto
    output B;

    assign B = A;       // 3. Cuerpo: lo que hace el circuito

endmodule               // 4. Cierre
```

- El nombre del módulo (`hello`) es el que se usa para instanciarlo desde otros módulos. En este repositorio coincide con el nombre del archivo (`hello.v`) para que `iverilog -y` lo encuentre automáticamente.
- Los puertos pueden ser `input`, `output` o `inout` (bidireccional). Si no se indica un ancho, miden 1 bit; un bus se declara con un rango, por ejemplo `input [7:0] A;` (8 bits, del 7 al 0).
- Este estilo, que lista los puertos en la cabecera y los declara después, se llama **no-ANSI** (Verilog-1995). El estilo **ANSI** (Verilog-2001) hace las dos cosas a la vez: `module hello (input A, output B);`. Ambos son equivalentes. El repositorio conserva el estilo original de cada archivo.

### `wire` y `reg`

Verilog tiene dos familias de señales:

| Tipo   | Qué representa | Cómo recibe su valor |
|--------|----------------|----------------------|
| `wire` | Un cable: no guarda nada, solo transporta lo que lo conduce | `assign` o la salida de un módulo instanciado |
| `reg`  | Una variable que **conserva** su último valor hasta que se le asigna otro | Dentro de un bloque `initial` o `always` |

`reg` no implica necesariamente un registro físico (un flip-flop); solo significa que la señal se asigna desde un bloque de procedimiento. Un `output` sin tipo, como `B` en `hello.v`, es un `wire` de forma implícita.

### Asignación continua: `assign`

`assign B = A;` describe una conexión permanente: cada vez que cambia `A`, Verilog recalcula `B`. No es una instrucción que se ejecute una vez como en C, sino una ecuación que siempre se cumple, igual que un cable soldado. Por eso el orden de varios `assign` dentro de un módulo no importa. A la derecha puede ir cualquier expresión: `assign z = ~(a & b);` es una NAND.

### Estructura de un testbench

Un **testbench** (TB) es un módulo que no representa hardware real: sirve para generar estímulos, observar las salidas y decidir si el diseño funciona. [hello_tb.v](hello_tb.v) sigue la misma plantilla que todos los TB del repositorio:

```verilog
`timescale 1ns/1ns              // Unidad de tiempo / precisión: #20 significa 20 ns

module hello_tb;                // Sin puertos: es el nivel superior de la simulación

    reg A;                      // Estímulo: reg, porque lo asigna el bloque initial
    wire B;                     // Salida observada: wire, porque la conduce el módulo
    integer errors = 0;         // Contador de errores (entero de 32 bits con signo)

    hello uut(A, B);            // Instancia del diseño bajo prueba ("unit under test")

    initial begin               // Se ejecuta una sola vez, desde t = 0
        A = 0;                  // Aplica un estímulo
        #20;                    // Espera 20 unidades de tiempo
        if (B !== A) ...        // Compara con el valor esperado
        ...
        $finish;                // Termina la simulación
    end

endmodule
```

- **`` `timescale ``**: las directivas que empiezan por acento grave (`` ` ``) las procesa el compilador antes que el código. `1ns/1ns` fija que cada unidad de retardo vale 1 ns y que la precisión es de 1 ns.
- **Instanciación**: `hello uut(A, B);` crea una copia del módulo `hello` llamada `uut` y conecta sus puertos **por posición**: el primer argumento va al primer puerto. También se puede conectar **por nombre**, `hello uut(.A(A), .B(B));`, que no depende del orden y es más seguro en módulos con muchos puertos. Lo verás a partir de [04_prefix_cells](../04_prefix_cells/).
- **`initial`**: un bloque de procedimiento que se ejecuta una vez. Dentro, las sentencias van en orden, como en un programa. Un módulo puede tener varios `initial`, y todos arrancan en paralelo en t = 0. `hello_tb` usa uno para el VCD y otro para los estímulos.
- **`#20`**: retardo. Detiene ese bloque 20 ns de tiempo simulado para que el circuito reaccione antes de comprobar la salida. Los retardos solo tienen sentido en simulación; un sintetizador los ignora.

### Lógica de cuatro valores: `===` y `!==`

Cada bit en Verilog puede valer `0`, `1`, `x` (desconocido, por ejemplo una señal sin inicializar) o `z` (alta impedancia, un cable sin conducir). Por eso hay dos tipos de igualdad:

| Operador | Con `x` o `z` | Uso |
|----------|---------------|-----|
| `==`, `!=`   | Devuelve `x` (ni verdadero ni falso) | Lógica de diseño |
| `===`, `!==` | Compara `x` y `z` literalmente, y siempre devuelve `0` o `1` | Testbenches |

Si `B` valiera `x` por un fallo, `B != A` devolvería `x` y el `if` no detectaría el error. `B !== A` sí lo detecta.

### Tareas del sistema

Las funciones que empiezan por `$` las proporciona el simulador; no generan hardware:

| Tarea | Qué hace |
|-------|----------|
| `$display("...", ...)` | Imprime un mensaje con formato, como `printf`: `%b` binario, `%d` decimal, `%h` hexadecimal; `%0d` sin espacios de relleno |
| `$finish` | Termina la simulación. Sin ella, un TB con reloj no acabaría nunca |
| `$dumpfile("archivo.vcd")` | Elige el archivo VCD donde se guardan las ondas |
| `$dumpvars(0, hello_tb)` | Registra todas las señales de `hello_tb` y de todo lo que contiene (el `0` significa "todos los niveles") |
| `$test$plusargs("vcd")` | Devuelve 1 si la simulación se lanzó con `+vcd` (`vvp sim.vvp +vcd`). Así el VCD solo se genera cuando se pide |

### Diseño frente a testbench

`hello.v` es **sintetizable**: se puede convertir en hardware real (en una FPGA, por ejemplo). `hello_tb.v` no lo es, porque usa `initial`, retardos `#` y tareas `$`, que solo existen en el simulador. Esta separación se mantiene en todo el repositorio: cada `<modulo>.v` es un diseño y cada `<modulo>_tb.v` es su banco de pruebas.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=hello              # compila, simula y genera build/hello_tb.vcd
gtkwave build/hello_tb.vcd    # abre las ondas
```

Si todo está bien instalado, la simulación imprime `PASS`. El testbench ([hello_tb.v](hello_tb.v)) aplica `A = 0`, `1` y `0`, espera 20 ns tras cada cambio y comprueba que `B === A`. Si falla alguna comprobación imprime `FAIL: <n> errores`.

## Qué observar en el VCD

Añade `hello_tb.A` y `hello_tb.B` en GTKWave:

| Instante | A | B |
|----------|---|---|
| 0 ns     | 0 | 0 |
| 20 ns    | 1 | 1 |
| 40 ns    | 0 | 0 |
| 60 ns    | — | — (`$finish`) |

- `B` es idéntica a `A` y sus flancos coinciden exactamente: la asignación continua no tiene retardo.
- La simulación termina en 60 ns. Si el VCD se genera y se abre, el entorno está listo para [01_nand_gate](../01_nand_gate/).
