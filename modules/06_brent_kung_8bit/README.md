# Sumador Brent-Kung de 8 bits

## Concepto

`brent_kung_8bit` suma dos números de 8 bits más un acarreo de entrada con un árbol de prefijos de Brent-Kung. Usa la misma receta que [05_brent_kung_4bit](../05_brent_kung_4bit/), las mismas tres etapas (PG, árbol, suma) y las mismas celdas de [04_prefix_cells](../04_prefix_cells/). Este README se centra en lo que cambia al duplicar el ancho.

### El árbol de 4 bits está dentro

Los bits 3…0 de este sumador tienen exactamente las mismas celdas, con los mismos nombres y las mismas ecuaciones, que `brent_kung_4bit`: `gc11`, `bc13`, `gc23` y `gc72`. El árbol de 8 bits añade siete celdas para los bits 7…4:

| Fase | Celda | Grupo | Resultado |
|------|-------|-------|-----------|
| Cin | `G0_with_Cin` (`assign`) | `[0:0]` + `Cin` | `c₁` |
| Ascenso, nivel 1 | `gc11` (gris) | `[1:0]` | `c₂` |
| Ascenso, nivel 1 | `bc13`, `bc15`, `bc17` (negras) | `[3:2]`, `[5:4]`, `[7:6]` | — (se usan en el nivel 2) |
| Ascenso, nivel 2 | `gc23` (gris) | `[3:0]` | `c₄` |
| Ascenso, nivel 2 | `bc27` (negra) | `[7:4]` | — (se usa en el nivel 3) |
| Ascenso, nivel 3 | `gc37` (gris) | `[7:0]` | `c₈` = `Cout` |
| Descenso, nivel 6 | `gc65` (gris) | `[5:0]` = `[5:4]` ∘ `[3:0]` | `c₆` |
| Descenso, nivel 7 | `gc72`, `gc74`, `gc76` (grises) | `[2:0]`, `[4:0]`, `[6:0]` | `c₃`, `c₅`, `c₇` |

- El **ascenso** combina parejas (`[1:0]`, `[3:2]`, `[5:4]`, `[7:6]`), luego parejas de parejas (`[3:0]`, `[7:4]`) y por último el grupo completo `[7:0]`. Al terminar se conocen los acarreos de las posiciones potencia de 2: `c₂`, `c₄` y `c₈`.
- El **descenso** rellena los demás. Primero `c₆`, que combina el grupo `[5:4]` con `c₄`. Después, cada acarreo impar sale de su bit y del acarreo par de debajo: `c₃` de `c₂`, `c₅` de `c₄` y `c₇` de `c₆`.

Las 11 celdas coinciden con la fórmula de la [tabla comparativa de 05](../05_brent_kung_4bit/README.md#comparación-con-otras-arquitecturas): 2n − 2 − log₂ n = 16 − 2 − 3 = 11. Un Kogge-Stone de 8 bits necesitaría 17.

| Puerto | Dirección | Ancho | Descripción |
|--------|-----------|-------|-------------|
| `A`, `B` | `input`  | 8 bits | Operandos |
| `Cin`    | `input`  | 1 bit  | Acarreo de entrada |
| `Sum`    | `output` | 8 bits | Suma |
| `Cout`   | `output` | 1 bit  | Acarreo de salida (bit de peso 2⁸) |

## Tabla de verdad

La tabla completa tendría 2¹⁷ = 131 072 filas (256 × 256 × 2). No se incluye porque no se puede leer, pero el testbench las comprueba **todas**. Estos casos muestran también el interior del árbol, con los bits en el orden `[7:0]`. La columna `G_Stage7` contiene los acarreos `c₈ … c₁`: el bit `i` de `G_Stage7` es `cᵢ₊₁`.

| A | B | Cin | G | P | G_Stage7 | Cout | Sum | Qué muestra |
|---|---|-----|---|---|----------|------|-----|-------------|
| 00 | 00 | 0 | `00000000` | `00000000` | `00000000` | 0 | 00 | Ningún bit genera ni propaga |
| 0f | 01 | 0 | `00000001` | `00001110` | `00001111` | 0 | 10 | El bit 0 genera y el acarreo llega hasta `c₄` (`gc23`) |
| 3f | 01 | 0 | `00000001` | `00111110` | `00111111` | 0 | 40 | Llega hasta `c₆`: lo calcula `gc65`, la primera celda del descenso |
| 7f | 01 | 0 | `00000001` | `01111110` | `01111111` | 0 | 80 | Llega hasta `c₇` por el camino más largo: `gc11` → `gc23` → `gc65` → `gc76` |
| 80 | 80 | 0 | `10000000` | `00000000` | `10000000` | 1 | 00 | Solo genera el bit 7: `bc17` → `bc27` → `gc37` = `Cout` |
| 55 | aa | 1 | `00000000` | `11111111` | `11111111` | 1 | 00 | Todos propagan y el `Cin` atraviesa los 8 bits |
| ff | 00 | 1 | `00000000` | `11111111` | `11111111` | 1 | 00 | Mismo `G` y `P` que el anterior: el árbol recorre el mismo camino |
| ff | ff | 1 | `11111111` | `00000000` | `11111111` | 1 | ff | Valor máximo: 255 + 255 + 1 = 511 |

Las columnas internas se obtuvieron con un testbench de sondeo por nombres jerárquicos, como en [05](../05_brent_kung_4bit/README.md#inspeccionar-señales-internas-desde-un-testbench).

## Ecuaciones booleanas

Tal como están en [brent_kung_8bit.v](brent_kung_8bit.v). Las celdas siguen las ecuaciones de [04_prefix_cells](../04_prefix_cells/README.md#ecuaciones-booleanas): gris `Gij = Gik + Pik·Gkj`; negra `Gij` y `Pij = Pik·Pkj`.

**PG y Cin**

```
Gᵢ = Aᵢ · Bᵢ,   Pᵢ = Aᵢ ⊕ Bᵢ                              (pg0 … pg7)
G0_with_Cin = G₀ + P₀·Cin                                 = c₁
```

**Nivel 1**: una celda en cada bit impar y un buffer (`bf10`, `bf12`, `bf14`, `bf16`) en cada bit par

```
G_Stage1[1] = G₁ + P₁·G0_with_Cin                         (gc11)  = c₂
G_Stage1[3] = G₃ + P₃·G₂,   P_Stage1[3] = P₃·P₂           (bc13)  = G[3:2], P[3:2]
G_Stage1[5] = G₅ + P₅·G₄,   P_Stage1[5] = P₅·P₄           (bc15)  = G[5:4], P[5:4]
G_Stage1[7] = G₇ + P₇·G₆,   P_Stage1[7] = P₇·P₆           (bc17)  = G[7:6], P[7:6]
```

**Nivel 2**: buffers `bf21` (solo `G`) y `bf25` (`G` y `P`)

```
G_Stage2[3] = G_Stage1[3] + P_Stage1[3]·G_Stage1[1]       (gc23)  = c₄
G_Stage2[7] = G_Stage1[7] + P_Stage1[7]·G_Stage1[5]       (bc27)  = G[7:4]
P_Stage2[7] = P_Stage1[7]·P_Stage1[5]                             = P[7:4]
```

**Nivel 3**: buffer `bf33`

```
G_Stage3[7] = G_Stage2[7] + P_Stage2[7]·G_Stage2[3]       (gc37)  = c₈
```

**Niveles 4 y 5**: sin celdas, solo el buffer `bf47` y copias con `assign`.

**Nivel 6**

```
G_Stage6[5] = G_Stage5[5] + P_Stage5[5]·G_Stage5[3]       (gc65)  = G[5:4] + P[5:4]·c₄ = c₆
```

**Nivel 7**: buffer `bf75`

```
G_Stage7[2] = G_Stage6[2] + P_Stage6[2]·G_Stage6[1]       (gc72)  = G₂ + P₂·c₂ = c₃
G_Stage7[4] = G_Stage6[4] + P_Stage6[4]·G_Stage6[3]       (gc74)  = G₄ + P₄·c₄ = c₅
G_Stage7[6] = G_Stage6[6] + P_Stage6[6]·G_Stage6[5]       (gc76)  = G₆ + P₆·c₆ = c₇
```

**Suma y acarreo de salida**

```
Sum[0] = Cin ⊕ P₀
Sum[i] = G_Stage7[i−1] ⊕ Pᵢ      (i = 1 … 7;  G_Stage7[i−1] = cᵢ)
Cout   = G_Stage7[7]             (= c₈)
```

### Observaciones sobre el código

- **Niveles dibujados frente a profundidad real.** El código tiene 7 niveles, pero el camino más largo atraviesa **4 celdas**: `gc11` (o `bc13`) → `gc23` → `gc65` → `gc76`, para `c₇`. `Cout` solo atraviesa 3 (`bc15` → `bc27` → `gc37`). El nivel 5 está vacío y el 4 solo tiene el buffer `bf47`. `gc65` depende de `gc23` (nivel 2) y `bc15` (nivel 1), así que podría ir en el nivel 3, junto a `gc37`. Por eso la profundidad es menor que los 5 niveles que da la fórmula 2·log₂ n − 1 de la [tabla de 05](../05_brent_kung_4bit/README.md#comparación-con-otras-arquitecturas). Pasaba lo mismo en el diseño de 4 bits, con su nivel 3 vacío. Sin retardos, la simulación no lo distingue.
- **`gc72` sí sigue el patrón aquí**: nivel 7, bit 2. En [05](../05_brent_kung_4bit/README.md#observaciones-sobre-el-código), la misma celda está en el nivel 4 pero conserva el nombre `gc72`, que encaja con este diseño de 8 bits.
- **Bits `P_Stage*` sin conductor**, como en 05 (ver [valor `z`](../05_brent_kung_4bit/README.md#bits-sin-conductor-el-valor-z)): `P_Stage1[1]`, `P_Stage2[1,3]`, `P_Stage3`…`P_Stage5[1,3,7]`, `P_Stage6[1,3,5,7]` y `P_Stage7[7:1]`. Ninguno se lee, porque detrás de esas posiciones solo hay celdas grises o la suma final, que usa el `P` original.

## Diagrama de bloques

![Árbol de prefijos de brent_kung_8bit](../../docs/img/brent_kung_8bit.drawio.svg)

Se lee igual que el [diagrama de 05](../05_brent_kung_4bit/README.md#diagrama-de-bloques): cada línea vertical lleva la señal de su columna, cada diagonal la del grupo bajo y un punto indica que la señal se reparte. El archivo `.drawio.svg` se puede abrir y editar en [draw.io](https://app.diagrams.net/).

La misma información en forma de tabla. Celdas por nivel (columnas de bit 7 a 0). ● celda negra, ◐ celda gris, ○ buffer, — copia con `assign`:

| Nivel | Bit 7 | Bit 6 | Bit 5 | Bit 4 | Bit 3 | Bit 2 | Bit 1 | Bit 0 |
|-------|-------|-------|-------|-------|-------|-------|-------|-------|
| PG    | `pg7` | `pg6` | `pg5` | `pg4` | `pg3` | `pg2` | `pg1` | `pg0` |
| 1     | `bc17` ● `[7:6]` | `bf16` ○ | `bc15` ● `[5:4]` | `bf14` ○ | `bc13` ● `[3:2]` | `bf12` ○ | `gc11` ◐ `[1:0]` | `bf10` ○ |
| 2     | `bc27` ● `[7:4]` | — | `bf25` ○ | — | `gc23` ◐ `[3:0]` | — | `bf21` ○ | — |
| 3     | `gc37` ◐ `[7:0]` | — | — | — | `bf33` ○ | — | — | — |
| 4     | `bf47` ○ | — | — | — | — | — | — | — |
| 5     | — | — | — | — | — | — | — | — |
| 6     | — | — | `gc65` ◐ `[5:0]` | — | — | — | — | — |
| 7     | — | `gc76` ◐ `[6:0]` | `bf75` ○ | `gc74` ◐ `[4:0]` | — | `gc72` ◐ `[2:0]` | — | — |
| Suma  | `c₇ ⊕ P₇` | `c₆ ⊕ P₆` | `c₅ ⊕ P₅` | `c₄ ⊕ P₄` | `c₃ ⊕ P₃` | `c₂ ⊕ P₂` | `c₁ ⊕ P₁` | `Cin ⊕ P₀` |

- Las celdas negras están en el ascenso y solo en grupos que **no llegan al bit 0**: su `P` hace falta más arriba. Las grises producen directamente un acarreo.
- Las columnas 3…0 son el árbol de [05](../05_brent_kung_4bit/README.md#diagrama-de-bloques) con dos niveles vacíos más.

La red de Brent-Kung de la literatura aparece en la figura 11.29 de Weste y Harris, p. 449 (ver [Referencias](#referencias)).

## Teoría de Verilog

Lo anterior se explica en [00](../00_hello/README.md#teoría-de-verilog)–[05](../05_brent_kung_4bit/README.md#teoría-de-verilog). `brent_kung_8bit.v` no introduce sintaxis nueva, pero su tamaño (11 celdas, 9 buffers, 8 `pg_logic` y 70 `assign`, casi todos copias) plantea tres preguntas prácticas: cómo escribir menos código repetido, cómo probar un espacio de entradas grande y cómo manejar un VCD de 36 MB.

### Código repetitivo y `generate`

Las ocho líneas `pg_logic pg0 … pg7` son idénticas salvo el índice. Verilog-2001 permite generarlas con un bucle:

```verilog
genvar i;
generate
    for (i = 0; i < 8; i = i + 1) begin : pg_row
        pg_logic pg(A[i], B[i], P[i], G[i]);
    end
endgenerate
```

- **`genvar`** es una variable que solo existe durante la **elaboración**, cuando el compilador construye el circuito. El bucle no se ejecuta en la simulación, sino que **replica hardware**: produce ocho instancias, igual que escribirlas a mano.
- El bloque necesita un nombre (`: pg_row`). Las instancias se llaman entonces `pg_row[0].pg` … `pg_row[7].pg`, y así aparecen en GTKWave y en los nombres jerárquicos.
- La fila de sumas también se puede escribir en una línea con la concatenación de [02](../02_half_adder/README.md#concatenación--):

  ```verilog
  assign Sum = {G_Stage7[6:0], Cin} ^ P;   // Sum[i] = cᵢ ⊕ Pᵢ, con c₀ = Cin
  ```

Las dos versiones se comprobaron contra el diseño original en el scratchpad (mismo `P`, `G` y `Sum` en los 2¹⁷ casos). El repositorio conserva el estilo explícito del código original: el árbol es **irregular** (cada nivel tiene celdas en posiciones distintas) y con instancias escritas a mano cada línea corresponde a una casilla del diagrama. `generate` compensa en las partes regulares (la fila PG y la fila de sumas) o en diseños parametrizados por el ancho.

### Pruebas exhaustivas grandes

[brent_kung_8bit_tb.v](brent_kung_8bit_tb.v) recorre los 2¹⁷ vectores con tres bucles, `Cin` en el exterior, como en 05:

```
n = 65536·Cin + 256·A + B        (instante en ns del vector)
```

Con 1 ns por vector, la simulación termina a los 131 072 ns y tarda unos 2 s. La prueba exhaustiva deja de ser viable enseguida: con 16 bits serían 2³³ ≈ 8600 millones de vectores. Ahí se combinan casos límite (todo propaga, todo genera, desbordamiento) con vectores aleatorios.

Si el diseño tuviera un fallo, podría fallar en decenas de miles de vectores. Por eso el testbench **cuenta** todos los errores pero solo **imprime** los diez primeros:

```verilog
if ({Cout, Sum} !== expected) begin
    if (errors < 10)
        $display("ERROR: A=%h B=%h Cin=%b, ...", A, B, Cin, ...);
    errors = errors + 1;
end
```

El mensaje final `FAIL: <n> errores` sigue dando el número exacto. `expected` mide 9 bits para recoger `Cout`, igual que los 5 bits de [03](../03_full_adder/README.md#testbench-con-vectores).

### Tamaño del VCD: el primer argumento de `$dumpvars`

`make sim M=brent_kung_8bit` genera un VCD de unos **36 MB**: 131 072 instantes con todas las señales de todas las instancias. El primer argumento de `$dumpvars` (ver [00](../00_hello/README.md#tareas-del-sistema)) limita la profundidad:

| Llamada | Qué registra | Tamaño medido |
|---------|--------------|---------------|
| `$dumpvars(0, brent_kung_8bit_tb)` | El TB y todos los niveles por debajo (lo que usa el repositorio) | ≈ 36 MB |
| `$dumpvars(1, brent_kung_8bit_tb)` | Solo las señales del propio TB: `A`, `B`, `Cin`, `Sum`, `Cout`, `expected`… | ≈ 6,9 MB |
| `$dumpvars(2, brent_kung_8bit_tb)` | El TB y las señales de `uut`, sin entrar en las celdas | ≈ 28 MB |
| `$dumpvars(0, brent_kung_8bit_tb.uut.gc37)` | Solo una instancia concreta: sus 4 puertos y la señal `aux` | ≈ 0,2 MB |

Se pueden encadenar varias llamadas para registrar el TB y una celda concreta. El repositorio usa el nivel 0 en todos los TB para que todo sea visible; en diseños grandes, elegir qué registrar es lo que mantiene el VCD manejable.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=brent_kung_8bit              # 131 072 combinaciones, 1 ns cada una; ≈ 2 s
gtkwave build/brent_kung_8bit_tb.vcd    # ≈ 36 MB
```

El testbench compara `{Cout, Sum}` con `A + B + Cin` calculado en 9 bits para los 2¹⁷ vectores e imprime `PASS` si coinciden todos.

## Qué observar en el VCD

![Captura de GTKWave de brent_kung_8bit](../../docs/gtkwave/brent_kung_8bit_gtkwave.png)

La captura muestra el intervalo 32509–32517 ns con el marcador a los 32513 ns (`7f + 01`): `uut/G_Stage7 = 01111111` y `uut/gc76/Gij = 1`, al final del camino más largo.

Añade `A`, `B`, `Sum` y `expected` en hexadecimal y `Cin` y `Cout` en binario. Desde `uut`, añade `G`, `P`, `G0_with_Cin` y `G_Stage7` en binario: `G_Stage7` contiene los acarreos `c₈…c₁`. Con 131 072 ns de simulación, conviene saltar a cada instante escribiéndolo en los campos *From*/*To* de la barra de GTKWave.

| Instante | A | B | Cin | Qué mirar |
|----------|---|---|-----|-----------|
| 3841 ns   | 0f | 01 | 0 | `G_Stage7 = 00001111`: acarreos hasta `c₄` (`uut.gc23.Gij` = 1), `Sum = 10` |
| 16129 ns  | 3f | 01 | 0 | `G_Stage7 = 00111111`: `uut.gc65.Gij` sube y lleva el acarreo hasta `c₆` |
| 32513 ns  | 7f | 01 | 0 | `G_Stage7 = 01111111`: `uut.gc76.Gij` = 1 al final del camino más largo, `Sum = 80`, `Cout = 0` |
| 32896 ns  | 80 | 80 | 0 | `G = 10000000`: `bc17`, `bc27` y `gc37` valen 1, `Cout = 1`, `Sum = 00` |
| 130816 ns | ff | 00 | 1 | `P = 11111111`: el `Cin` atraviesa los 8 bits, `G_Stage7 = 11111111` |
| 131071 ns | ff | ff | 1 | Último vector: `G = 11111111`, `Sum = ff`, `Cout = 1` |

- **Bits en `z`**: `P_Stage1` muestra `z` en el bit 1 y `P_Stage7` solo tiene valor en el bit 0 (`zzzzzzz0` en binario).
- **La profundidad no se ve**: aunque `c₇` atraviese 4 celdas y `c₁` ninguna, todos los acarreos cambian en el mismo instante que las entradas.
- **`expected` va un paso por detrás**, como en 03 y 05: se calcula 1 ns después de aplicar el vector.

## Referencias

- N. H. E. Weste y D. M. Harris, *CMOS VLSI Design: A Circuits and Systems Perspective*, 4.ª ed., Addison-Wesley, 2011. Capítulo 11, *Datapath Subsystems*, sección 11.2, *Addition/Subtraction*. La **figura 11.29**, *Tree adder PG networks* (p. 449), muestra la red de prefijos de Brent-Kung junto a otras arquitecturas de árbol.
- R. P. Brent y H. T. Kung, "A Regular Layout for Parallel Adders", *IEEE Transactions on Computers*, vol. C-31, n.º 3, pp. 260–264, 1982. Artículo original del sumador Brent-Kung.
