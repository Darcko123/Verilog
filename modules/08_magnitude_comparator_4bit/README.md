# Comparador de magnitud de 4 bits

## Concepto

Un **comparador de magnitud** recibe dos números sin signo, `A` y `B`, y dice cuál es mayor. `magnitude_comparator_4bit` tiene tres salidas, de las que siempre vale 1 **exactamente una**:

- `ALessB`: `A < B`
- `AGreaterB`: `A > B`
- `AequalB`: `A = B`

El método es el mismo que se usa a mano para comparar dos números: se miran las cifras **de la más significativa a la menos significativa** y **la primera que difiere decide**. Si `A₃ ≠ B₃`, el bit 3 ya da la respuesta y los demás no importan. Si `A₃ = B₃`, se pasa al bit 2, y así sucesivamente. Si los cuatro bits son iguales, `A = B`.

El circuito tiene tres etapas:

1. **Comparación de cada bit**: para cada posición `i`, dos AND detectan si `Aᵢ < Bᵢ` (`ANDi1 = ~Aᵢ·Bᵢ`) o si `Aᵢ > Bᵢ` (`ANDi0 = Aᵢ·~Bᵢ`). Una NOR de las dos da `xᵢ`, que vale 1 si los bits son **iguales**.
2. **Segunda etapa**: cada resultado de un bit solo cuenta si todos los bits superiores son iguales. Por eso `ANDi1` y `ANDi0` se multiplican por las `x` de los bits de encima (`secondStage1`…`secondStage6`).
3. **Salidas**: `ALessB` es la OR de los cuatro términos "menor", `AGreaterB` la de los cuatro términos "mayor" y `AequalB` es la AND de las cuatro `x`.

| Puerto | Dirección | Ancho | Descripción |
|--------|-----------|-------|-------------|
| `A`, `B` | `input` | 4 bits | Números a comparar (sin signo, 0…15) |
| `ALessB` | `output` | 1 bit | 1 si `A < B` |
| `AGreaterB` | `output` | 1 bit | 1 si `A > B` |
| `AequalB` | `output` | 1 bit | 1 si `A = B` |

## Tabla de verdad

La tabla tiene 2⁸ = 256 filas, pero como siempre está activa una sola salida, cabe en una matriz de 16 × 16. Cada casilla indica qué salida vale 1 (`<` = `ALessB`, `>` = `AGreaterB`, `=` = `AequalB`). Se generó simulando el diseño, comprobando además que en ninguna combinación hay dos salidas activas o ninguna:

| A \ B | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | a | b | c | d | e | f |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **0** | = | < | < | < | < | < | < | < | < | < | < | < | < | < | < | < |
| **1** | > | = | < | < | < | < | < | < | < | < | < | < | < | < | < | < |
| **2** | > | > | = | < | < | < | < | < | < | < | < | < | < | < | < | < |
| **3** | > | > | > | = | < | < | < | < | < | < | < | < | < | < | < | < |
| **4** | > | > | > | > | = | < | < | < | < | < | < | < | < | < | < | < |
| **5** | > | > | > | > | > | = | < | < | < | < | < | < | < | < | < | < |
| **6** | > | > | > | > | > | > | = | < | < | < | < | < | < | < | < | < |
| **7** | > | > | > | > | > | > | > | = | < | < | < | < | < | < | < | < |
| **8** | > | > | > | > | > | > | > | > | = | < | < | < | < | < | < | < |
| **9** | > | > | > | > | > | > | > | > | > | = | < | < | < | < | < | < |
| **a** | > | > | > | > | > | > | > | > | > | > | = | < | < | < | < | < |
| **b** | > | > | > | > | > | > | > | > | > | > | > | = | < | < | < | < |
| **c** | > | > | > | > | > | > | > | > | > | > | > | > | = | < | < | < |
| **d** | > | > | > | > | > | > | > | > | > | > | > | > | > | = | < | < |
| **e** | > | > | > | > | > | > | > | > | > | > | > | > | > | > | = | < |
| **f** | > | > | > | > | > | > | > | > | > | > | > | > | > | > | > | = |

La matriz muestra **qué** calcula el circuito. La siguiente tabla muestra **cómo** lo decide: cada fila es un caso de "primer bit que difiere" y el término del código que se activa. `·` significa "cualquier valor".

| Bit 3 | Bit 2 | Bit 1 | Bit 0 | Resultado | Término que vale 1 |
|-------|-------|-------|-------|-----------|--------------------|
| `A₃ < B₃` | · | · | · | `A < B` | `AND31` |
| `A₃ > B₃` | · | · | · | `A > B` | `AND30` |
| = | `A₂ < B₂` | · | · | `A < B` | `secondStage6` |
| = | `A₂ > B₂` | · | · | `A > B` | `secondStage5` |
| = | = | `A₁ < B₁` | · | `A < B` | `secondStage4` |
| = | = | `A₁ > B₁` | · | `A > B` | `secondStage3` |
| = | = | = | `A₀ < B₀` | `A < B` | `secondStage2` |
| = | = | = | `A₀ > B₀` | `A > B` | `secondStage1` |
| = | = | = | = | `A = B` | `AequalB` |

Algunos casos con sus señales internas, obtenidos por sondeo (`x` en el orden `x₃x₂x₁x₀`):

| A | B | `x` | Primer bit distinto | Término activo | Salida | Qué muestra |
|---|---|-----|---------------------|----------------|--------|-------------|
| 9 (`1001`) | 9 (`1001`) | `1111` | — | `AequalB` | `=` | Todas las `x` valen 1 |
| 8 (`1000`) | 7 (`0111`) | `0000` | 3 | `AND30` | `>` | Todos los bits difieren, pero solo cuenta el 3: `AND21` = 1 queda anulado por `x₃ = 0` |
| 5 (`0101`) | 6 (`0110`) | `1100` | 1 | `secondStage4` | `<` | Los bits 3 y 2 son iguales y decide el bit 1 |
| 6 (`0110`) | 5 (`0101`) | `1100` | 1 | `secondStage3` | `>` | El caso simétrico del anterior |
| b (`1011`) | 3 (`0011`) | `0111` | 3 | `AND30` | `>` | Los tres bits bajos son iguales, pero el bit 3 decide |
| 0 (`0000`) | f (`1111`) | `0000` | 3 | `AND31` | `<` | Extremos |

## Ecuaciones booleanas

Tal como están en [magnitude_comparator_4bit.v](magnitude_comparator_4bit.v), para cada bit `i` de 0 a 3:

**Etapa 1: comparación de cada bit**

```
NotAi = ~Aᵢ,   NotBi = ~Bᵢ
ANDi1 = NotAi · Bᵢ                      (Aᵢ < Bᵢ)
ANDi0 = NotBi · Aᵢ                      (Aᵢ > Bᵢ)
xᵢ    = ~(ANDi1 + ANDi0)  = Aᵢ ⊙ Bᵢ     (Aᵢ = Bᵢ, XNOR)
```

**Etapa 2: un bit solo cuenta si los superiores son iguales**

```
secondStage6 = x₃ · AND21               secondStage5 = x₃ · AND20
secondStage4 = x₃ · x₂ · AND11          secondStage3 = x₃ · x₂ · AND10
secondStage2 = x₃ · x₂ · x₁ · AND01     secondStage1 = x₃ · x₂ · x₁ · AND00
```

**Salidas**

```
ALessB    = AND31 + secondStage6 + secondStage4 + secondStage2
AGreaterB = AND30 + secondStage5 + secondStage3 + secondStage1
AequalB   = x₃ · x₂ · x₁ · x₀
```

### Observaciones sobre el código

- **Nombres de las señales.** En `ANDi1` y `ANDi0`, el último dígito indica quién gana en el bit `i`: `1` si gana `B` (`Aᵢ < Bᵢ`) y `0` si gana `A`. Los `secondStage` pares van a `ALessB` y los impares a `AGreaterB`, numerados del bit menos significativo (`1`, `2`) al más significativo (`5`, `6`).
- **`x₀` solo se usa en `AequalB`.** Para decidir `<` o `>` no hace falta saber si el bit 0 es igual: si los cuatro son iguales, ningún término de la segunda etapa se activa.
- **Las salidas son excluyentes por construcción**: como mucho un término de cada fila de la tabla de decisión puede valer 1, y `AequalB` exige que no haya ningún bit distinto. Lo comprueba el propio testbench, porque compara cada salida por separado con su operador.
- **Crecimiento con el ancho.** Para `n` bits, el último término de la segunda etapa es una AND de `n` entradas (`x₃·x₂·x₁·AND00` tiene 4). En comparadores anchos se encadenan bloques pequeños, igual que el RCA encadena sumadores completos.

## Diagrama de bloques

![Comparador de magnitud: bloques de bit, segunda etapa y salidas](../../docs/img/magnitude_comparator_4bit.drawio.svg)

- **Arriba**, los cuatro bloques de bit. Cada uno da tres señales, que bajan como raíles verticales: `ANDi1` (`<`), `xᵢ` (`=`) y `ANDi0` (`>`).
- **En medio**, cada puerta AND toma sus entradas de los raíles (un punto es una conexión; un cruce sin punto no lo es). Las filas siguen la tabla de decisión: de arriba abajo, del bit 3 al bit 0.
- **Abajo**, el interior de un bloque de bit, con los nombres del código.

El archivo `.drawio.svg` se puede abrir y editar en [draw.io](https://app.diagrams.net/). La etapa 1 se repite para los cuatro bits; el bit 3 entra directamente en las OR (`AND31`, `AND30`) porque no tiene bits por encima.

## Teoría de Verilog

Lo anterior se explica en [00](../00_hello/README.md#teoría-de-verilog)–[07](../07_alu/README.md#teoría-de-verilog). Como en [07](../07_alu/README.md#varias-señales-en-una-declaración), los puertos se declaran en grupo (`input wire [3:0] A, B` y `output wire ALessB, AGreaterB, AequalB`). Este módulo vuelve al estilo de `assign` puro y sirve para presentar los operadores que faltaban: los **relacionales** y los de **reducción**.

### Operadores relacionales y de igualdad

El testbench usa como referencia los operadores de comparación de Verilog:

```verilog
if (ALessB !== (A < B)) ...
if (AGreaterB !== (A > B)) ...
if (AequalB !== (A == B)) ...
```

| Operador | Significado | Resultado |
|----------|-------------|-----------|
| `<`, `>`, `<=`, `>=` | Menor, mayor, menor o igual, mayor o igual | 1 bit |
| `==`, `!=` | Igual, distinto | 1 bit |

- El resultado siempre mide **1 bit**, aunque los operandos sean vectores, así que se puede comparar directamente con una salida de 1 bit.
- La comparación es **sin signo** salvo que los dos operandos se declaren `signed`. Con `reg signed [3:0] A, B;`, el valor `f` sería −1 y `A < B` daría otro resultado. El diseño también compara sin signo.
- `<=` es "menor o igual" **dentro de una expresión**. Como sentencia (`q <= q + 1;`) es la asignación no bloqueante de [09](../09_program_counter/). El compilador las distingue por el contexto.

### Operadores de reducción

Un operador de reducción se aplica a **un solo vector** y combina todos sus bits en uno:

| Operador | Resultado | Ejemplo con `v = 4'b1101` |
|----------|-----------|---------------------------|
| `&v`  | AND de todos los bits | `1·1·0·1 = 0` |
| `\|v`  | OR de todos los bits | `1` |
| `^v`  | XOR de todos los bits (paridad) | `1` |
| `~&v`, `~\|v`, `~^v` | NAND, NOR, XNOR de todos los bits | `1`, `0`, `0` |

Son los mismos símbolos que los operadores bit a bit de [01](../01_nand_gate/README.md#operadores-bit-a-bit-y-operadores-lógicos), pero con **un** operando en lugar de dos. Con ellos, la salida de igualdad del comparador se puede escribir de varias formas:

```verilog
assign AequalB = x3 & x2 & x1 & x0;      // como en el código
assign AequalB = &{x3, x2, x1, x0};      // reducción AND de una concatenación
assign AequalB = ~|(A ^ B);              // ningún bit distinto
```

La tercera usa que `A ^ B` tiene un 1 en cada bit distinto: si la OR de todos es 0, `A = B`. De la misma forma, el vector de las cuatro `x` es `A ~^ B` (XNOR bit a bit). Las tres formas se comprobaron en el scratchpad en las 256 combinaciones.

### Señales intermedias con nombre

El diseño podría escribirse con tres `assign` largos o incluso con `assign ALessB = A < B;` (ver [niveles de abstracción](../02_half_adder/README.md#niveles-de-abstracción)). En su lugar declara 26 `wire` intermedios (`NotA*`, `NotB*`, `AND*`, `x*`, `secondStage*`). Esto tiene dos ventajas:

- Cada `wire` corresponde a una puerta del diagrama, así que el código se lee como un esquema.
- Todas aparecen en el VCD con su nombre (`uut.x3`, `uut.secondStage4`…), y se puede seguir la decisión paso a paso.

Para el sintetizador da igual: las señales intermedias no añaden hardware y el resultado es el mismo circuito.

### Comprobar cada salida contra un modelo

El testbench recorre los 256 pares con dos bucles anidados (ver [04](../04_prefix_cells/README.md#bucles-anidados-y-orden-de-los-vectores)) y compara **cada** salida por separado, como en [02](../02_half_adder/README.md#varias-comprobaciones-por-estímulo). El modelo de referencia son los operadores `<`, `>` y `==`, no una tabla escrita a mano. Así, el TB no depende de cómo esté construido el circuito y además detecta el caso en que dos salidas valen 1 a la vez.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=magnitude_comparator_4bit              # 256 pares, 1 ns cada uno → 256 ns
gtkwave build/magnitude_comparator_4bit_tb.vcd
```

El testbench imprime `PASS` si las tres salidas coinciden con `A < B`, `A > B` y `A == B` en las 256 combinaciones.

## Qué observar en el VCD

![Captura de GTKWave de magnitude_comparator_4bit](../../docs/gtkwave/magnitude_comparator_4bit_gtkwave.png)

La captura muestra el intervalo 80–104 ns con el marcador a los 86 ns (`A = 5`, `B = 6`): `x3 = x2 = 1`, `AND11 = 1` y `secondStage4 = 1`. A los 101 ns (`6` frente a `5`) se ve el caso simétrico en `secondStage3`.

El vector `(A, B)` se aplica a los `n = 16·A + B` ns. Añade `A` y `B` en hexadecimal y las tres salidas. Desde `uut`, añade `x3`…`x0`, `AND31`, `AND30`, `AND21` y `secondStage1`…`secondStage6`.

| Instante | A | B | Qué mirar |
|----------|---|---|-----------|
| 15 ns  | 0 | f | `AND31 = 1` → `ALessB = 1` |
| 86 ns  | 5 | 6 | `x3 = x2 = 1` y `AND11 = 1` → `secondStage4 = 1` → `ALessB = 1`. `AND00` también vale 1, pero `x1 = 0` lo anula |
| 101 ns | 6 | 5 | El simétrico: `secondStage3 = 1` → `AGreaterB = 1` |
| 135 ns | 8 | 7 | Las cuatro `x` valen 0. `AND21 = 1`, pero `secondStage6 = 0` porque `x3 = 0`; decide `AND30` |
| 153 ns | 9 | 9 | `x3`…`x0` = 1 → `AequalB = 1` |

- **Diagonal de igualdad**: `AequalB` vale 1 cada 17 ns (0, 17, 34… 255 ns), cuando `A = B`.
- **Patrón de las salidas**: para cada valor de `A`, `AGreaterB` vale 1 durante los primeros `A` ns del bloque de 16, después `AequalB` durante 1 ns y luego `ALessB` hasta el final del bloque.
- La simulación termina en 256 ns.
