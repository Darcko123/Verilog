# Sumador completo (full adder) y sumador de propagación de acarreo (ripple-carry adder)

Esta carpeta contiene dos módulos:

| Módulo | Archivo | Qué hace |
|--------|---------|----------|
| `full_adder` | [full_adder.v](full_adder.v) | Suma 3 bits: `a`, `b` y el acarreo de entrada `cin` |
| `ripple_carry_adder` | [ripple_carry_adder.v](ripple_carry_adder.v) | Suma dos números de 4 bits encadenando 4 `full_adder` |

Llévalo a la placa → [fpga/02_full_adder_top](../../fpga/02_full_adder_top/): `full_adder` con tres pulsadores y los LEDs de la Mimas Spartan 6.

## Concepto

### `full_adder`

El semisumador de [02_half_adder](../02_half_adder/) solo sirve para la columna de menor peso, porque no recibe acarreo. El **sumador completo** añade una tercera entrada, `cin` (*carry in*), con el acarreo que llega de la columna anterior. Suma tres bits, así que el resultado va de 0 a 3 y cabe en dos bits: la suma `s` y el acarreo de salida `cout` (*carry out*).

Internamente, [full_adder.v](full_adder.v) está construido como **dos semisumadores y una OR**, aunque no instancia `half_adder`, sino que escribe sus ecuaciones directamente:

1. El primer semisumador suma `a + b`: su suma es `salXor1 = a ⊕ b` y su acarreo es `salAnd2 = a · b`.
2. El segundo suma `salXor1 + cin`: su suma es `s` y su acarreo es `salAnd1 = salXor1 · cin`.
3. Los dos acarreos nunca valen `1` a la vez, así que `cout = salAnd1 + salAnd2`.

### `ripple_carry_adder`

Para sumar números de varios bits se hace lo mismo que en la suma a mano: se suma columna a columna, de derecha a izquierda, y el acarreo de cada columna pasa a la siguiente. El **sumador de propagación de acarreo** (*ripple-carry adder*, RCA) conecta un `full_adder` por bit: el `cout` de cada uno es el `cin` del siguiente.

```
        CS2  CS1  CS0  cin
         ↓    ↓    ↓    ↓
  a:    a3   a2   a1   a0
  b:  + b3   b2   b1   b0
  ─────────────────────────
 cout   s3   s2   s1   s0
```

Es el sumador más sencillo y el que menos puertas usa, pero también el más lento: en el peor caso (por ejemplo, `1111 + 0001`), el acarreo tiene que atravesar los 4 sumadores uno detrás de otro, así que el retardo crece **linealmente** con el número de bits. Los sumadores de prefijos de los pasos [04](../04_prefix_cells/)–[06](../06_brent_kung_8bit/) resuelven este problema.

| Puerto | Dirección | Ancho | Descripción |
|--------|-----------|-------|-------------|
| `a`, `b` | `input` | 4 bits | Sumandos |
| `cin`  | `input`  | 1 bit  | Acarreo de entrada |
| `s`    | `output` | 4 bits | Suma |
| `cout` | `output` | 1 bit  | Acarreo de salida (bit de peso 2⁴) |

## Tabla de verdad

### `full_adder`

| a | b | cin | cout | s | a + b + cin |
|---|---|-----|------|---|-------------|
| 0 | 0 | 0   | 0    | 0 | 0 |
| 0 | 0 | 1   | 0    | 1 | 1 |
| 0 | 1 | 0   | 0    | 1 | 1 |
| 0 | 1 | 1   | 1    | 0 | 2 |
| 1 | 0 | 0   | 0    | 1 | 1 |
| 1 | 0 | 1   | 1    | 0 | 2 |
| 1 | 1 | 0   | 1    | 0 | 2 |
| 1 | 1 | 1   | 1    | 1 | 3 |

### `ripple_carry_adder`

La tabla completa tiene 2⁹ = 512 filas (16 × 16 × 2) y el testbench las comprueba todas. Estos son algunos casos representativos:

| a (hex) | b (hex) | cin | cout | s (hex) | Qué muestra |
|---------|---------|-----|------|---------|-------------|
| 0 | 0 | 0 | 0 | 0 | Suma nula |
| 3 | 4 | 0 | 0 | 7 | Sin acarreos internos |
| 5 | 3 | 0 | 0 | 8 | El acarreo se propaga de `FA0` a `FA3` |
| 7 | 8 | 1 | 1 | 0 | El `cin` se propaga por los 4 bits |
| f | 0 | 1 | 1 | 0 | Peor caso: el acarreo atraviesa toda la cadena |
| f | f | 1 | 1 | f | Valor máximo: 15 + 15 + 1 = 31 |

## Ecuaciones booleanas

### `full_adder`

Tal como están en [full_adder.v](full_adder.v):

```
salXor1 = a ⊕ b
salAnd1 = salXor1 · cin
salAnd2 = a · b

s    = salXor1 ⊕ cin             = a ⊕ b ⊕ cin
cout = salAnd1 + salAnd2         = (a ⊕ b)·cin + a·b
```

La forma de `cout` del diseño es equivalente a la **función mayoría** (vale 1 si al menos dos de las tres entradas valen 1), que es la que usa el testbench como referencia:

```
cout = a·b + a·cin + b·cin
```

### `ripple_carry_adder`

Para cada bit `i` de 0 a 3, con `c₀ = cin`:

```
sᵢ     = aᵢ ⊕ bᵢ ⊕ cᵢ
cᵢ₊₁   = (aᵢ ⊕ bᵢ)·cᵢ + aᵢ·bᵢ
cout   = c₄
```

En [ripple_carry_adder.v](ripple_carry_adder.v), los acarreos intermedios `c₁`, `c₂` y `c₃` se llaman `CS0`, `CS1` y `CS2`.

## Diagrama de bloques

![full_adder con sus puertas y ripple_carry_adder con cuatro full_adder](../../docs/img/full_adder.drawio.svg)

- **Arriba**, `full_adder` tal como está en el código: dos XOR, dos AND y una OR, con las señales internas `salXor1`, `salAnd1` y `salAnd2`. Las XOR y la AND de la izquierda forman el primer semisumador; la segunda XOR y la AND de `salAnd1`, el segundo.
- **Abajo**, `ripple_carry_adder`: el acarreo entra por `FA0` y atraviesa los cuatro sumadores (`CS0`, `CS1`, `CS2`) hasta `cout`.

El archivo `.drawio.svg` se puede abrir y editar en [draw.io](https://app.diagrams.net/).

## Teoría de Verilog

Lo anterior está en [00_hello](../00_hello/README.md#teoría-de-verilog), [01_nand_gate](../01_nand_gate/README.md#teoría-de-verilog) y [02_half_adder](../02_half_adder/README.md#teoría-de-verilog). Esta carpeta introduce el **diseño jerárquico**: módulos que contienen otros módulos.

### Señales internas

`full_adder` necesita cables que no son ni entradas ni salidas, sino que conectan una puerta con otra dentro del módulo. Se declaran en el cuerpo, antes de usarlos:

```verilog
wire salXor1, salAnd1, salAnd2;

assign salXor1 = (a ^ b);
assign s = (salXor1 ^ cin);     // salXor1 se reutiliza en dos sitios
```

Darles nombre permite **reutilizar** un resultado (aquí, `a ^ b` alimenta a la XOR de salida y a la AND) y verlo en GTKWave. Si Verilog encuentra un nombre que no está declarado, crea un `wire` de 1 bit implícito sin avisar; un error de escritura (`salXorl` en lugar de `salXor1`) produce un cable nuevo desconectado. La directiva `` `default_nettype none `` desactiva ese comportamiento.

### Vectores (buses)

`ripple_carry_adder` trabaja con números de 4 bits, que se declaran como **vectores**:

```verilog
input wire [3:0] a, b,      // dos buses de 4 bits: a[3] a[2] a[1] a[0]
output wire [3:0] s,
```

- `[3:0]` significa "del bit 3 al bit 0". Por convención, el número de la izquierda es el bit **más significativo** (MSB) y el de la derecha, el **menos significativo** (LSB).
- **Selección de bit**: `a[0]` es el bit 0 de `a`. **Selección de rango**: `a[2:1]` son los bits 2 y 1, y forman un vector de 2 bits.
- Todos los operadores que ya conoces funcionan con vectores: `a & b` es una AND bit a bit de 4 bits y `a + b` es una suma de 4 bits.

### Instanciación de módulos propios

Hasta ahora, solo el testbench instanciaba un módulo. `ripple_carry_adder` es el primer **diseño** que instancia otros diseños: cuatro copias de `full_adder`.

```verilog
wire CS0, CS1, CS2;                                   // acarreos entre etapas

full_adder FA0(a[0], b[0], cin, s[0], CS0);
full_adder FA1(a[1], b[1], CS0, s[1], CS1);
full_adder FA2(a[2], b[2], CS1, s[2], CS2);
full_adder FA3(a[3], b[3], CS2, s[3], cout);
```

- Cada instancia necesita un **nombre único** (`FA0`…`FA3`). Las cuatro son circuitos independientes que funcionan a la vez, no llamadas a una función.
- La conexión es **por posición**: el orden de los argumentos sigue el de los puertos de `full_adder` (`a, b, cin, s, cout`).
- Los cables `CS0`, `CS1` y `CS2` **encadenan** las etapas: `CS0` es a la vez la salida `cout` de `FA0` y la entrada `cin` de `FA1`.
- A un puerto se le puede conectar un bit de un vector (`a[0]`), un vector entero o una expresión.

Esta forma de describir un circuito como una red de bloques conectados es el **nivel estructural** de la tabla de [02_half_adder](../02_half_adder/README.md#niveles-de-abstracción), pero con módulos propios en lugar de primitivas.

### Cómo encuentra el compilador los módulos: `iverilog -y`

`ripple_carry_adder.v` usa `full_adder`, pero no dice dónde está. Al compilar, el `Makefile` pasa a `iverilog` una opción `-y` por cada carpeta de `modules/`:

```bash
iverilog -o build/ripple_carry_adder_tb.vvp -y modules/00_hello -y modules/01_nand_gate ... modules/03_full_adder/ripple_carry_adder_tb.v
```

Cuando el compilador encuentra un módulo que no conoce (`full_adder`), busca en esas carpetas un archivo con el **mismo nombre** (`full_adder.v`) y lo carga. Por eso, en este repositorio, cada archivo se llama igual que su módulo.

La alternativa clásica es `` `include "full_adder.v" ``, que copia el texto del archivo en ese punto. Es más frágil: la ruta se rompe si se mueve una carpeta, y si dos archivos incluyen el mismo módulo, el compilador lo ve dos veces y da un error de "module redefined".

### Testbench con vectores

[ripple_carry_adder_tb.v](ripple_carry_adder_tb.v) aplica lo anterior al banco de pruebas:

```verilog
reg [3:0] a, b;          // estímulos de 4 bits
reg [4:0] expected;      // 5 bits: 4 de suma + 1 de acarreo

expected = a + b + cin;                 // referencia de comportamiento
if ({cout, s} !== expected) ...         // compara las dos salidas juntas
$display("... a=%h ...", a);            // %h: hexadecimal, cómodo para buses
```

- `expected` mide **5 bits** a propósito. Como se vio en [02_half_adder](../02_half_adder/README.md#concatenación--), con 4 bits la suma perdería el acarreo y el testbench daría por buenos resultados erróneos.
- Tres bucles anidados (16 × 16 × 2) recorren las **512** combinaciones. Con `#1` entre vectores, la simulación termina en 512 ns.
- Comparar con `a + b + cin` es comparar el diseño **estructural** con un modelo de **comportamiento**: si los dos coinciden en todos los casos, el circuito está bien.

### Nombres jerárquicos

Cada instancia crea un nivel en la jerarquía, y cualquier señal se puede nombrar con su ruta completa, separada por puntos:

```
ripple_carry_adder_tb.uut.FA2.salXor1
└── testbench ──┘ └┘ └┘ └── señal ──┘
                  RCA  tercer full_adder
```

GTKWave muestra este mismo árbol en el panel de la izquierda. Los nombres jerárquicos también se pueden usar en un testbench (`$display("%b", uut.FA2.salXor1);`) para inspeccionar señales internas sin sacarlas por un puerto.

### Retardos y propagación del acarreo

En el simulador, el acarreo **no se propaga poco a poco**: las asignaciones `assign` no tienen retardo, así que `s` y `cout` toman su valor final en el mismo instante en que cambian las entradas. El RCA es lento en un chip real, pero en esta simulación es instantáneo.

Para ver el efecto en las ondas, se puede añadir un **retardo de asignación**:

```verilog
assign #2 s = (salXor1 ^ cin);     // s cambia 2 unidades de tiempo después
```

Con retardos en `full_adder.v`, el peor caso (`f + 0 + 1`) mostraría cada bit de `s` asentándose unos nanosegundos después del anterior. Los retardos `#` sirven para modelar tiempos en simulación, pero el sintetizador los ignora; el retardo real depende de la tecnología. Los diseños de este repositorio no los usan para que los testbenches sean deterministas.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=full_adder                      # 8 combinaciones, 80 ns
gtkwave build/full_adder_tb.vcd

make sim M=ripple_carry_adder              # 512 combinaciones, 512 ns
gtkwave build/ripple_carry_adder_tb.vcd
```

- [full_adder_tb.v](full_adder_tb.v) recorre las 8 combinaciones de `a1`, `b1` y `cin1` cada 10 ns. Compara `s1` con `a1 ^ b1 ^ cin1` y `cout1` con la función mayoría.
- [ripple_carry_adder_tb.v](ripple_carry_adder_tb.v) recorre las 512 combinaciones de `a`, `b` y `cin` cada 1 ns y compara `{cout, s}` con `a + b + cin`.

Ambos imprimen `PASS` si no hay errores.

## Qué observar en el VCD

### `full_adder`

![Captura de GTKWave de full_adder](../../docs/gtkwave/full_adder_gtkwave.png)

La captura muestra la simulación completa (0–80 ns) con el marcador a los 60 ns, donde `salAnd1` baja, `salAnd2` sube y `cout1` no cambia.

Añade `full_adder_tb.a1`, `b1`, `cin1`, `s1` y `cout1`, y desde `uut`, las señales internas `salXor1`, `salAnd1` y `salAnd2`:

| Instante | a1 | b1 | cin1 | salXor1 | salAnd1 | salAnd2 | cout1 | s1 |
|----------|----|----|------|---------|---------|---------|-------|----|
| 0 ns     | 0  | 0  | 0    | 0       | 0       | 0       | 0     | 0  |
| 10 ns    | 0  | 0  | 1    | 0       | 0       | 0       | 0     | 1  |
| 20 ns    | 0  | 1  | 0    | 1       | 0       | 0       | 0     | 1  |
| 30 ns    | 0  | 1  | 1    | 1       | **1**   | 0       | 1     | 0  |
| 40 ns    | 1  | 0  | 0    | 1       | 0       | 0       | 0     | 1  |
| 50 ns    | 1  | 0  | 1    | 1       | **1**   | 0       | 1     | 0  |
| 60 ns    | 1  | 1  | 0    | 0       | 0       | **1**   | 1     | 0  |
| 70 ns    | 1  | 1  | 1    | 0       | 0       | **1**   | 1     | 1  |
| 80 ns    | —  | —  | —    | —       | —       | —       | —     | — (`$finish`) |

- `cout1` vale 1 en cuatro intervalos, pero **por dos caminos distintos**: de 30 a 60 ns lo produce `salAnd1` (el acarreo del segundo semisumador) y de 60 a 80 ns lo produce `salAnd2` (`a · b`). A los 60 ns, `salAnd1` baja y `salAnd2` sube a la vez, y `cout1` no tiene ningún flanco.
- `salAnd1` y `salAnd2` nunca valen 1 a la vez. Por eso basta una OR para combinarlos.

Este VCD está versionado en [docs/vcd/full_adder_tb.vcd](../../docs/vcd/full_adder_tb.vcd), así que se puede abrir sin simular: `gtkwave docs/vcd/full_adder_tb.vcd`.

### `ripple_carry_adder`

Añade `a`, `b`, `cin`, `s`, `cout` y `expected`. Para los buses, en GTKWave: clic derecho → *Data Format* → *Hex*. Despliega también `uut` para ver `CS0`, `CS1` y `CS2`.

- **Peor caso a los 481 ns** (`a = f`, `b = 0`, `cin = 1`): `CS0`, `CS1`, `CS2` y `cout` valen 1, y `s = 0`. El acarreo ha atravesado los 4 sumadores en el mismo instante, por la falta de retardos explicada arriba.
- **El vector `n` se aplica a los `n` ns**, con `n = 32·a + 2·b + cin`. Para encontrar un caso concreto, usa esa fórmula; por ejemplo, `a = 7`, `b = 8`, `cin = 1` está a los 241 ns.
- **`expected` va un paso por detrás**: el testbench aplica un vector, espera `#1` y entonces calcula `expected` y aplica el siguiente vector en el mismo instante. En las ondas, el valor de `expected` en el instante `t` corresponde a las entradas aplicadas en `t − 1`.
