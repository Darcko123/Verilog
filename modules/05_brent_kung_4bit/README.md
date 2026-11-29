# Sumador Brent-Kung de 4 bits

## Concepto

`brent_kung_4bit` suma dos números de 4 bits más un acarreo de entrada, igual que el [sumador de propagación de acarreo](../03_full_adder/) (RCA). Da el mismo resultado, pero calcula los acarreos con un **árbol de prefijos** en lugar de una cadena. Las piezas de ese árbol (generar/propagar, celdas negras y grises, buffers) se explican en [04_prefix_cells](../04_prefix_cells/). Este README explica cómo se combinan.

El sumador tiene tres etapas:

1. **PG**: un `pg_logic` por bit calcula `Gᵢ = Aᵢ·Bᵢ` y `Pᵢ = Aᵢ ⊕ Bᵢ`. `Cin` se incorpora al bit 0: `G0_with_Cin = G₀ + P₀·Cin`.
2. **Árbol de prefijos**: las celdas combinan grupos de bits cada vez más grandes hasta obtener, para cada bit `i`, el grupo `[i:0]`. Su `G` es el acarreo `cᵢ₊₁`.
3. **Suma**: `Sᵢ = Pᵢ ⊕ cᵢ`, una XOR por bit.

### La idea de Brent-Kung

Brent-Kung construye el árbol en dos fases:

- **Ascenso** (*up-sweep*): combina los bits por parejas (`[1:0]`, `[3:2]`), luego las parejas de parejas (`[3:0]`), y así sucesivamente. Al final de esta fase solo se conocen los acarreos de las posiciones potencia de 2: `c₂` y `c₄`.
- **Descenso** (*down-sweep*): rellena los acarreos que faltan combinando lo ya calculado. En 4 bits solo falta uno: `[2:0] = [2:2] ∘ [1:0]`, que da `c₃`.

En este sumador:

| Fase | Celda | Grupo | Resultado |
|------|-------|-------|-----------|
| Cin | `G0_with_Cin` (`assign`) | `[0:0]` + `Cin` | `c₁` |
| Ascenso, nivel 1 | `gc11` (gris) | `[1:0]` | `c₂` |
| Ascenso, nivel 1 | `bc13` (negra) | `[3:2]` | — (se usa en el nivel 2) |
| Ascenso, nivel 2 | `gc23` (gris) | `[3:0]` | `c₄` = `Cout` |
| Descenso, nivel 4 | `gc72` (gris) | `[2:0]` | `c₃` |

### Comparación con otras arquitecturas

El objetivo de Brent-Kung es usar **pocas celdas** y **poco cableado** (dentro del árbol, cada señal alimenta como mucho a dos celdas), a cambio de algunos niveles más que el árbol más rápido posible. Para `n` bits, contando solo las celdas de prefijo:

| Arquitectura | Niveles de celdas | Celdas | n = 4 | n = 8 |
|--------------|-------------------|--------|-------|-------|
| Propagación de acarreo | n − 1 | n − 1 | 3 niveles, 3 celdas | 7 niveles, 7 celdas |
| **Brent-Kung** | 2·log₂ n − 1 | 2n − 2 − log₂ n | 3 niveles, **4 celdas** | 5 niveles, 11 celdas |
| Kogge-Stone | log₂ n | n·log₂ n − n + 1 | 2 niveles, 5 celdas | 3 niveles, 17 celdas |

Con 4 bits las diferencias son pequeñas; la ventaja del árbol se nota al crecer `n`. Con 64 bits, el RCA necesita 63 niveles y Brent-Kung, 11.

Las 4 celdas de la tabla coinciden con las de este diseño: `gc11`, `bc13`, `gc23` y `gc72`. `G0_with_Cin` es una celda adicional por tener `Cin`.

| Puerto | Dirección | Ancho | Descripción |
|--------|-----------|-------|-------------|
| `A`, `B` | `input`  | 4 bits | Operandos |
| `Cin`    | `input`  | 1 bit  | Acarreo de entrada |
| `Sum`    | `output` | 4 bits | Suma |
| `Cout`   | `output` | 1 bit  | Acarreo de salida (bit de peso 2⁴) |

## Tabla de verdad

La tabla completa tiene 2⁹ = 512 filas y el testbench las comprueba todas. Estos casos muestran también las señales internas, en el orden de bits `[3:0]`:

| A | B | Cin | G | P | G0_with_Cin | G_Stage1 | Cout | Sum | Qué muestra |
|---|---|-----|---|---|-------------|----------|------|-----|-------------|
| 0 | 0 | 0 | `0000` | `0000` | 0 | `0000` | 0 | 0 | Ningún bit genera ni propaga |
| c | 4 | 0 | `0100` | `1000` | 0 | `1100` | 1 | 0 | El bit 2 genera y el bit 3 propaga: `bc13` detecta que el grupo `[3:2]` genera, y `gc23` lo lleva a `Cout` |
| 7 | 8 | 1 | `0000` | `1111` | 1 | `0011` | 1 | 0 | Todos propagan y el `Cin` atraviesa los 4 bits por el árbol |
| f | 0 | 1 | `0000` | `1111` | 1 | `0011` | 1 | 0 | Mismo patrón de `G` y `P` que el anterior, con otros operandos |
| f | f | 1 | `1111` | `0000` | 1 | `1111` | 1 | f | Todos generan: 15 + 15 + 1 = 31 |

Las filas de `7 + 8 + 1` y `f + 0 + 1` muestran algo importante: el árbol solo ve `G` y `P`, no los operandos. Dos sumas distintas con el mismo patrón de generar/propagar recorren el árbol de la misma forma.

## Ecuaciones booleanas

Tal como están en [brent_kung_4bit.v](brent_kung_4bit.v), etapa por etapa. Las celdas siguen las ecuaciones de [04_prefix_cells](../04_prefix_cells/README.md#ecuaciones-booleanas): gris `Gij = Gik + Pik·Gkj`, negra `Gij` y `Pij = Pik·Pkj`.

**PG y Cin**

```
Gᵢ = Aᵢ · Bᵢ,   Pᵢ = Aᵢ ⊕ Bᵢ                       (pg0 … pg3)
G0_with_Cin = G₀ + P₀·Cin                          = c₁
```

**Nivel 1**

```
G_Stage1[0] = G0_with_Cin                          (bf10)
G_Stage1[1] = G₁ + P₁·G0_with_Cin                  (gc11)  = c₂
G_Stage1[2] = G₂                                   (bf12)
G_Stage1[3] = G₃ + P₃·G₂,  P_Stage1[3] = P₃·P₂     (bc13)  = G[3:2], P[3:2]
```

**Nivel 2**

```
G_Stage2[1] = G_Stage1[1]                          (bf21)
G_Stage2[3] = G_Stage1[3] + P_Stage1[3]·G_Stage1[1]  (gc23)  = c₄
```

**Nivel 3**

```
G_Stage3[3] = G_Stage2[3]                          (bf33)
```

**Nivel 4**

```
G_Stage4[2] = G₂ + P₂·c₂                           (gc72)  = c₃
```

**Suma y acarreo de salida**

```
Sum[0] = Cin ⊕ P₀
Sum[1] = c₁ ⊕ P₁        (c₁ = G_Stage4[0])
Sum[2] = c₂ ⊕ P₂        (c₂ = G_Stage4[1])
Sum[3] = c₃ ⊕ P₃        (c₃ = G_Stage4[2])
Cout   = c₄             (c₄ = G_Stage4[3])
```

Las demás posiciones de cada nivel son `assign` directos que copian la señal del nivel anterior.

### Observaciones sobre el código

- **El nivel 3 no tiene lógica**: solo contiene el buffer `bf33`. El camino más largo atraviesa dos celdas (por ejemplo, `bc13` → `gc23` para `Cout`), y `gc72` solo depende de `gc11`, del nivel 1. La profundidad lógica es, por tanto, menor que los 4 niveles dibujados. En la simulación no hay diferencia, porque no hay retardos (ver [03_full_adder](../03_full_adder/README.md#retardos-y-propagación-del-acarreo)).
- **El nombre `gc72`** no sigue el patrón `<tipo><nivel><bit>` del resto (`bc13`, `gc23`, `bf33`): por posición sería `gc42`. Se conserva el nombre original, como en todo el repositorio.

## Diagrama de bloques

![Árbol de prefijos de brent_kung_4bit](../../docs/img/brent_kung_4bit.drawio.svg)

- Cada **línea vertical** lleva la señal de la propia columna y cada **diagonal**, la del grupo bajo. Un punto indica que la señal se reparte a dos sitios.
- La fase de ascenso son las diagonales hacia el bit 3 (`bc13`, `gc23`) y hacia el bit 1 (`gc11`); la de descenso es la diagonal hacia `gc72`.
- Cada punto reparte la señal a dos celdas como máximo: esa es la propiedad de bajo *fan-out* de Brent-Kung.

Para comparar este árbol con la red de Brent-Kung de la literatura y con otras arquitecturas (Kogge-Stone, Sklansky…), consulta la figura 11.29 de Weste y Harris, p. 449 (ver [Referencias](#referencias)). El diagrama de arriba dibuja el circuito concreto de este repositorio, con sus buffers y su cuarto nivel.

## Teoría de Verilog

La base está en [00_hello](../00_hello/README.md#teoría-de-verilog) y las novedades de cada paso, en [01](../01_nand_gate/README.md#teoría-de-verilog), [02](../02_half_adder/README.md#teoría-de-verilog), [03](../03_full_adder/README.md#teoría-de-verilog) y [04](../04_prefix_cells/README.md#teoría-de-verilog). Este módulo es el primero con varios niveles de jerarquía y buses internos, y añade lo siguiente.

### Comentarios

`brent_kung_4bit.v` es el primer diseño del repositorio con comentarios:

```verilog
input wire [3:0] A,     // Operando A         ← comentario de línea
/* Comentario
   de bloque */
```

`//` comenta hasta el final de la línea y `/* … */` puede ocupar varias líneas, pero no se puede anidar. Los comentarios de los puertos y los separadores de etapa (`// Nivel 1`) hacen que un módulo largo se lea como el diagrama.

### Buses internos y asignación bit a bit

Las señales de cada nivel se declaran como vectores:

```verilog
wire [3:0] P, G;
wire [3:0] P_Stage1, G_Stage1;
```

Cada **bit** de un vector puede tener un conductor distinto, sea la salida de una instancia o un `assign`:

```verilog
buffer_2in bf10(G0_with_Cin, P[0], G_Stage1[0], P_Stage1[0]);   // bit 0: un buffer
gray_cell  gc11(G[1], P[1], G0_with_Cin, G_Stage1[1]);           // bit 1: una celda gris
assign G_Stage2[0] = G_Stage1[0];                                // otro nivel: un assign
```

La regla de [02_half_adder](../02_half_adder/README.md#varias-salidas-y-asignaciones-concurrentes) se aplica **bit a bit**: cada bit debe tener un único conductor, pero bits distintos del mismo vector pueden tener conductores distintos.

### Bits sin conductor: el valor `z`

Algunos bits de los vectores `P_Stage*` **no los conduce nada**:

- `P_Stage1[1]`: la celda de esa posición es `gc11`, una `gray_cell`, que no tiene salida `P`.
- `P_Stage2[1]`, `P_Stage2[3]`, `P_Stage3[1]` y `P_Stage3[3]`: nadie los copia del nivel anterior.
- `P_Stage4[1..3]`: solo se copia el bit 0.

Un `wire` sin conductor vale **`z`** (alta impedancia), el valor de un cable al aire. En este diseño no causa ningún problema, porque ningún bit `z` se lee: las celdas grises no necesitan `P` y las sumas finales usan el `P` original. Pero si una de esas señales llegara a una puerta, la `z` se convertiría en `x` y se extendería por el circuito.

Por eso conviene saber leerlo en las ondas (ver más abajo) y en `$display`, donde `%b` muestra la `z` tal cual: `P_Stage1 = 11z1`. Las herramientas de *lint*, como `verilator --lint-only`, avisan de los bits sin conductor (advertencia `UNDRIVEN`).

### Convención de nombres de instancias

Los nombres de las instancias son texto libre, pero aquí siguen un patrón que permite situar cada celda en el diagrama:

```
bc13  →  b(lack) c(ell), nivel 1, bit 3
gc23  →  g(ray) c(ell),  nivel 2, bit 3
bf21  →  b(u)f(fer),     nivel 2, bit 1
pg0   →  pg_logic del bit 0
```

Las señales siguen la misma idea: `G_Stage2[3]` es la salida `G` del nivel 2 en el bit 3. Con esta convención, `uut.gc23.Gij` en GTKWave se localiza sin leer el código. La excepción es `gc72` (ver las observaciones).

### Inspeccionar señales internas desde un testbench

Con los nombres jerárquicos de [03_full_adder](../03_full_adder/README.md#nombres-jerárquicos) se puede escribir un testbench rápido que imprima el interior del árbol sin modificar el diseño. Así se obtuvieron las columnas `G`, `P`, `G0_with_Cin` y `G_Stage1` de la tabla de verdad:

```verilog
A = 4'hc; B = 4'h4; Cin = 0;
#1 $display("G=%b P=%b G_Stage1=%b Cout=%b", uut.G, uut.P, uut.G_Stage1, Cout);
// G=0100 P=1000 G_Stage1=1100 Cout=1
```

### Orden de los bucles del testbench

[brent_kung_4bit_tb.v](brent_kung_4bit_tb.v) recorre los mismos 512 casos que el testbench del RCA, pero con `Cin` en el bucle **exterior**. El vector aplicado a los `n` ns es:

```
n = 256·Cin + 16·A + B
```

Primero se prueban las 256 sumas sin acarreo de entrada (0–255 ns) y después las 256 con acarreo (256–511 ns). El orden de los bucles no cambia qué se comprueba, solo dónde aparece cada caso en las ondas.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=brent_kung_4bit              # 512 combinaciones, 1 ns cada una → 512 ns
gtkwave build/brent_kung_4bit_tb.vcd
```

El testbench compara `{Cout, Sum}` con `A + B + Cin` calculado en 5 bits para las 512 combinaciones e imprime `PASS` si coinciden todas.

## Qué observar en el VCD

![Captura de GTKWave de brent_kung_4bit](../../docs/gtkwave/brent_kung_4bit_gtkwave.png)

La captura muestra el intervalo 372–380 ns con el marcador a los 376 ns (`7 + 8 + 1`): `P = 1111`, `P_Stage1 = 11z1` (en rojo, por la `z`) y `uut/gc23/Gij = 1`.

Añade `A`, `B`, `Cin`, `Sum`, `Cout` y `expected` en formato hexadecimal. Desde `uut`, añade `G`, `P`, `G0_with_Cin` y los vectores `G_Stage1`…`G_Stage4` y `P_Stage1` en binario.

| Instante | A | B | Cin | Qué mirar |
|----------|---|---|-----|-----------|
| 196 ns   | c | 4 | 0 | `G = 0100`, `P = 1000`: `uut.bc13.Gij` sube (el grupo `[3:2]` genera), `uut.gc23.Gij` sube y `Cout = 1` |
| 376 ns   | 7 | 8 | 1 | `P = 1111`: `G0_with_Cin`, `gc11`, `gc23` y `gc72` valen 1 a la vez y `Sum = 0`, `Cout = 1` |
| 496 ns   | f | 0 | 1 | El mismo estado interno que a los 376 ns, con otros operandos |
| 511 ns   | f | f | 1 | `G = 1111`: todo genera, `Sum = f`, `Cout = 1` |

- **Bits en `z`**: el vector `P_Stage1` en binario muestra `z` en el bit 1 (`11z1` a los 376 ns). Si despliegas el vector en sus bits, GTKWave dibuja `P_Stage1[1]` como una línea a media altura. En `P_Stage4` solo el bit 0 tiene valor. Es la señal de un cable sin conductor.
- **La profundidad no se ve**: los acarreos toman su valor final en el mismo instante en que cambian las entradas, aunque `c₄` atraviese dos celdas (`bc13` → `gc23`) y `c₁` ninguna. Sin retardos, el simulador no muestra la profundidad del árbol.
- **`expected` va un paso por detrás**, como en el testbench del RCA: se calcula 1 ns después de aplicar el vector.

## Referencias

- N. H. E. Weste y D. M. Harris, *CMOS VLSI Design: A Circuits and Systems Perspective*, 4.ª ed., Addison-Wesley, 2011. Capítulo 11, *Datapath Subsystems*, sección 11.2, *Addition/Subtraction*. La **figura 11.29**, *Tree adder PG networks* (p. 449), muestra la red de prefijos de Brent-Kung junto a otras arquitecturas de árbol.
- R. P. Brent y H. T. Kung, "A Regular Layout for Parallel Adders", *IEEE Transactions on Computers*, vol. C-31, n.º 3, pp. 260–264, 1982. Artículo original del sumador Brent-Kung.
