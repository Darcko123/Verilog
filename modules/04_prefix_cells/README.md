# Celdas de prefijo: `pg_logic`, `black_cell`, `gray_cell` y buffers

Esta carpeta contiene las piezas con las que se construyen los sumadores Brent-Kung de [05_brent_kung_4bit](../05_brent_kung_4bit/) y [06_brent_kung_8bit](../06_brent_kung_8bit/):

| Módulo | Archivo | Qué calcula |
|--------|---------|-------------|
| `pg_logic`   | [pg_logic.v](pg_logic.v)     | Señales de propagación `p` y generación `g` de un bit |
| `black_cell` | [black_cell.v](black_cell.v) | Combina dos grupos de bits: `G` y `P` del grupo unido |
| `gray_cell`  | [gray_cell.v](gray_cell.v)   | Combina dos grupos de bits: solo `G` |
| `buffer_1in` | [buffer_1in.v](buffer_1in.v) | Pasa 1 señal sin cambios de un nivel al siguiente |
| `buffer_2in` | [buffer_2in.v](buffer_2in.v) | Pasa 2 señales sin cambios de un nivel al siguiente |

## Concepto

### El problema: el acarreo es lento

El sumador de propagación de acarreo de [03_full_adder](../03_full_adder/) calcula cada acarreo a partir del anterior: `c₄` espera a `c₃`, que espera a `c₂`… Con `n` bits, el retardo crece de forma **lineal**, proporcional a `n`.

Un **sumador de prefijos** calcula todos los acarreos **en paralelo**, con un árbol de celdas cuyo número de niveles crece de forma **logarítmica**, proporcional a log₂ `n`. Para ello reformula la suma con dos señales por bit.

### Generar y propagar: `pg_logic`

Para cada columna `i` se preguntan dos cosas:

- **Generar** (`gᵢ = aᵢ · bᵢ`): ¿la columna produce un acarreo por sí sola? Sí, si `aᵢ = bᵢ = 1`, porque 1 + 1 = 10 aunque no le llegue acarreo.
- **Propagar** (`pᵢ = aᵢ ⊕ bᵢ`): ¿la columna deja pasar el acarreo que le llega? Sí, si exactamente una de las dos entradas vale 1: entonces 1 + 0 + cᵢ produce acarreo solo si cᵢ = 1.

Con ellas, el acarreo de cada columna es:

```
cᵢ₊₁ = gᵢ + pᵢ · cᵢ        "sale acarreo si la columna lo genera, o si lo propaga y le llega"
sᵢ   = pᵢ ⊕ cᵢ
```

`pg_logic` es la primera fila de cualquier sumador de prefijos: hay una por bit. Sus ecuaciones son **idénticas** a las del [semisumador](../02_half_adder/): `p` es la suma del semisumador y `g` es su acarreo. Cambia la interpretación, no el circuito.

### Señales de grupo y el operador de prefijo

La idea clave es aplicar lo mismo a **grupos de bits**. Para el grupo que va del bit `i` al bit `j` (con `i ≥ j`):

- `G[i:j]` = 1 si el grupo **genera** un acarreo hacia el bit `i + 1`, sin importar lo que entre por el bit `j`.
- `P[i:j]` = 1 si el grupo **propaga** hacia el bit `i + 1` el acarreo que entra por el bit `j`. Ocurre solo si todos los bits del grupo propagan.

Dos grupos contiguos, uno alto `[i:k]` y otro bajo `[k−1:j]`, se combinan en el grupo `[i:j]`:

```
G[i:j] = G[i:k] + P[i:k] · G[k−1:j]      el grupo alto genera, o propaga lo que genera el bajo
P[i:j] = P[i:k] · P[k−1:j]               propaga si los dos grupos propagan
```

Esta combinación se llama **operador de prefijo** (`∘`) y es **asociativa**: `(x ∘ y) ∘ z = x ∘ (y ∘ z)`. Como no importa el orden en que se agrupan los bits, los grupos se pueden combinar en forma de árbol en lugar de en cadena. Cada arquitectura de prefijos (Brent-Kung, Kogge-Stone, Sklansky…) es una forma distinta de organizar ese árbol.

Cuando un grupo llega hasta el bit 0, `G[i:0]` es directamente el acarreo: `cᵢ₊₁ = G[i:0]` (con el `cin` incorporado al bit 0).

### Las celdas

| Celda | Símbolo habitual | Calcula | Cuándo se usa |
|-------|------------------|---------|---------------|
| `black_cell` | ● cuadrado negro | `G` y `P` del grupo unido | El grupo resultante todavía no llega al bit 0, así que su `P` hará falta más adelante |
| `gray_cell`  | ◐ cuadrado gris  | Solo `G` | El grupo resultante llega al bit 0: su `G` ya es un acarreo y su `P` no se vuelve a usar |
| `buffer_1in`, `buffer_2in` | ○ cuadrado blanco | Nada: copia la entrada | La señal no cambia en ese nivel, pero se dibuja una celda para mantener la estructura de niveles |

La `gray_cell` es una `black_cell` sin la AND de `P`: ahorra una puerta en cada posición donde `P` ya no es necesario.

**Sobre los buffers**: lógicamente son cables. En un chip real, un buffer sirve para **regenerar** una señal que alimenta muchas entradas (*fan-out*) o para igualar retardos entre caminos. En este RTL son solo `assign B = A`, y un sintetizador los eliminaría. Se conservan porque `brent_kung_4bit` los instancia: `bf10`, `bf12`, `bf21` y `bf33`.

### Notación de los puertos

Los puertos de las celdas siguen la notación de grupos, con `ik` = grupo alto `[i:k]`, `kj` = grupo bajo `[k−1:j]` e `ij` = grupo resultante `[i:j]`:

| Puerto | Significado |
|--------|-------------|
| `Gik`, `Pik` | Generar / propagar del grupo **alto** |
| `Gkj`, `Pkj` | Generar / propagar del grupo **bajo** |
| `Gij`, `Pij` | Generar / propagar del grupo **unido** |

La `gray_cell` no tiene `Pkj` ni `Pij`: no los necesita.

## Tabla de verdad

### `pg_logic`

| a | b | g | p | Significado |
|---|---|---|---|-------------|
| 0 | 0 | 0 | 0 | Absorbe: no genera ni propaga (*kill*) |
| 0 | 1 | 0 | 1 | Propaga |
| 1 | 0 | 0 | 1 | Propaga |
| 1 | 1 | 1 | 0 | Genera |

`g` y `p` nunca valen 1 a la vez.

### `gray_cell`

| Gik | Pik | Gkj | Gij |
|-----|-----|-----|-----|
| 0 | 0 | 0 | 0 |
| 0 | 0 | 1 | 0 |
| 0 | 1 | 0 | 0 |
| 0 | 1 | 1 | **1** |
| 1 | 0 | 0 | **1** |
| 1 | 0 | 1 | **1** |
| 1 | 1 | 0 | **1** |
| 1 | 1 | 1 | **1** |

### `black_cell`

`Gij` se comporta como en la `gray_cell` (no depende de `Pkj`), y además:

| Pik | Pkj | Pij |
|-----|-----|-----|
| 0 | 0 | 0 |
| 0 | 1 | 0 |
| 1 | 0 | 0 |
| 1 | 1 | **1** |

La tabla completa, con las 16 combinaciones de las cuatro entradas, es la combinación de las dos anteriores. El testbench las comprueba todas.

### `buffer_1in` y `buffer_2in`

| A | B (`buffer_1in`) |
|---|------------------|
| 0 | 0 |
| 1 | 1 |

| A | B | C | D (`buffer_2in`) |
|---|---|---|------------------|
| 0 | 0 | 0 | 0 |
| 0 | 1 | 0 | 1 |
| 1 | 0 | 1 | 0 |
| 1 | 1 | 1 | 1 |

## Ecuaciones booleanas

Tal como están en el código:

| Módulo | Ecuaciones |
|--------|------------|
| [pg_logic.v](pg_logic.v) | `p = a ⊕ b`<br>`g = a · b` |
| [black_cell.v](black_cell.v) | `aux = Pik · Gkj`<br>`Gij = aux + Gik`<br>`Pij = Pik · Pkj` |
| [gray_cell.v](gray_cell.v) | `aux = Pik · Gkj`<br>`Gij = aux + Gik` |
| [buffer_1in.v](buffer_1in.v) | `B = A` |
| [buffer_2in.v](buffer_2in.v) | `C = A`<br>`D = B` |

Las ecuaciones de `black_cell` y `gray_cell` coinciden con el operador de prefijo: `Gij = Gik + Pik · Gkj` y `Pij = Pik · Pkj`.

Algunos textos definen `p = a + b` (OR) en lugar de `a ⊕ b`. Las dos versiones calculan bien los acarreos, porque cuando `a = b = 1` ya genera `g`. La XOR tiene una ventaja que este repositorio aprovecha: el mismo `p` sirve para la suma final, `sᵢ = pᵢ ⊕ cᵢ`. Así lo hace [brent_kung_4bit.v](../05_brent_kung_4bit/brent_kung_4bit.v): `Sum[1] = G_Stage4[0] ^ P[1]`.

## Diagrama de bloques

### Interior de las celdas

```mermaid
graph LR
    subgraph pg_logic
        a([a]) --> X["XOR"] --> p([p])
        b([b]) --> X
        a --> A0["AND"] --> g([g])
        b --> A0
    end
```

![Celdas negra, gris y buffer: símbolo en el árbol y circuito de puertas](../../docs/img/prefix_cells.drawio.svg)

- **Fila superior**: el símbolo con el que aparece cada celda en un árbol de prefijos. La línea vertical trae el grupo alto `i:k`, la diagonal trae el grupo bajo `k−1:j` y la salida es el grupo unido `i:j`. El buffer recibe y entrega el mismo grupo `i:j`.
- **Fila inferior**: el circuito de cada módulo, con los nombres de puertos y la señal interna `aux` del código. La `gray_cell` es la `black_cell` sin la rama `Pkj → AND → Pij`, y los buffers son una copia de la entrada.

El archivo `.drawio.svg` se puede abrir y editar en [draw.io](https://app.diagrams.net/). La misma figura, en la versión del libro, está en Weste y Harris, p. 440 (ver [Referencias](#referencias)). El libro incluye además variantes invertidas de las celdas y celdas de valencia mayor, que este repositorio no usa.

### Dónde se usan en `brent_kung_4bit`

| Nivel | Bit 3 | Bit 2 | Bit 1 | Bit 0 |
|-------|-------|-------|-------|-------|
| PG    | `pg3` | `pg2` | `pg1` | `pg0` |
| 1     | `bc13` ● `[3:2]` | `bf12` ○ | `gc11` ◐ `[1:0]` | `bf10` ○ |
| 2     | `gc23` ◐ `[3:0]` | — | `bf21` ○ | — |
| 3     | `bf33` ○ | — | — | — |
| 4     | — | `gc72` ◐ `[2:0]` | — | — |

- `bc13` es negra porque el grupo `[3:2]` no llega al bit 0: su `P` hace falta en el nivel 2.
- `gc11`, `gc23` y `gc72` son grises porque sus grupos llegan al bit 0: producen directamente los acarreos `c₂`, `c₄` (= `Cout`) y `c₃`.
- El `cin` se incorpora antes del nivel 1 con `G0_with_Cin = G[0] | (P[0] & Cin)`. Es la ecuación de una `gray_cell`, escrita directamente con `assign` en lugar de instanciarla.

El diagrama del árbol completo, con estas celdas colocadas por nivel, y su funcionamiento se explican en [05_brent_kung_4bit](../05_brent_kung_4bit/).

## Teoría de Verilog

La base está en [00_hello](../00_hello/README.md#teoría-de-verilog) y las novedades de cada paso, en [01](../01_nand_gate/README.md#teoría-de-verilog), [02](../02_half_adder/README.md#teoría-de-verilog) y [03](../03_full_adder/README.md#teoría-de-verilog). Esta carpeta añade lo siguiente.

### Conexión de puertos por nombre

Los testbenches de `black_cell` y `gray_cell` conectan los puertos **por nombre** en lugar de por posición:

```verilog
black_cell uut(
    .Gik(Gik),      // .<puerto del módulo>(<señal del testbench>)
    .Pik(Pik),
    .Gkj(Gkj),
    .Pkj(Pkj),
    .Gij(Gij),
    .Pij(Pij)
);
```

- Lo que va tras el punto es el **nombre del puerto** dentro de `black_cell`; lo que va entre paréntesis es la **señal** del módulo que instancia. Aquí coinciden, pero no tienen por qué: `.Gik(G_alto)` es válido.
- El **orden no importa**. Con seis entradas y salidas del mismo ancho, una conexión por posición con dos argumentos intercambiados (`Gik` por `Gkj`) compilaría sin errores y daría un circuito distinto. Con nombres, ese error es imposible.
- Si el nombre de un puerto está mal escrito (`.Gjk(...)`), el compilador da un error en lugar de conectar algo inesperado.
- Un puerto se puede dejar **sin conectar** con paréntesis vacíos: `.Pij()`. Una salida sin conectar se descarta, y una entrada sin conectar vale `z`.
- No se pueden mezclar los dos estilos en la misma instancia.

La regla práctica: por posición solo en módulos con dos o tres puertos de significado evidente, como `pg_logic uut(a1, b1, p1, g1)`; por nombre en todos los demás casos. Los sumadores Brent-Kung conectan las celdas por posición. Si los modificas, revisa con cuidado el orden de los argumentos.

### Verilog distingue mayúsculas y minúsculas

`Gik`, `gik` y `GIK` son tres identificadores distintos. Las celdas usan mayúsculas en los puertos (`Gik`, `Pkj`) porque siguen la notación de grupos de la teoría, mientras que los nombres de **módulos y archivos** del repositorio están en minúsculas (`black_cell`). Un error habitual es escribir `gik` en una línea: el compilador lo trata como un `wire` implícito nuevo (ver [03_full_adder](../03_full_adder/README.md#señales-internas)) y la señal queda desconectada sin aviso.

Las palabras reservadas siempre van en minúsculas: `module`, `wire`, `assign`.

### Un módulo por responsabilidad

`pg_logic` tiene exactamente las mismas ecuaciones que `half_adder`, y `buffer_1in` es igual que `hello`. Verilog no ve ningún problema: lo que identifica a un módulo es su **nombre**, no su contenido. Tener módulos con nombres distintos sirve para que el código de nivel superior **se lea como el diagrama**: en `brent_kung_4bit.v`, `pg_logic pg0(...)` comunica la intención mejor que `half_adder pg0(...)`, aunque el hardware sea el mismo.

Por la misma razón existen los buffers: no hacen nada lógico, pero hacen que cada nivel del árbol tenga una celda por bit, como en los diagramas de los libros. Este es un criterio de **legibilidad**, no de funcionalidad.

### Puertos declarados uno por línea

`black_cell.v` declara cada puerto en su propia línea:

```verilog
module black_cell (
    input wire Gik,
    input wire Pik,
    input wire Gkj,
    input wire Pkj,
    output wire Gij,
    output wire Pij
);
```

Es el mismo estilo ANSI de [01_nand_gate](../01_nand_gate/README.md#puertos-en-estilo-ansi), solo que más vertical. Con muchos puertos, este formato facilita añadir comentarios a cada uno y revisar cambios con `git diff`, porque cada línea modificada corresponde a un único puerto.

### Bucles anidados y orden de los vectores

El testbench de `black_cell` tiene cuatro bucles anidados (2⁴ = 16 casos) y el de `gray_cell`, tres (2³ = 8 casos), con `#1` entre vectores. El bucle **exterior** recorre la entrada más significativa, así que el vector aplicado a los `n` ns es el número `n` en binario:

```
black_cell_tb:  n = 8·Gik + 4·Pik + 2·Gkj + Pkj
gray_cell_tb:   n = 4·Gik + 2·Pik + Gkj
```

Esto permite encontrar cualquier combinación en las ondas sin buscarla.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=pg_logic       # 4 combinaciones, 10 ns cada una  → 40 ns
make sim M=black_cell     # 16 combinaciones, 1 ns cada una  → 16 ns
make sim M=gray_cell      # 8 combinaciones, 1 ns cada una   → 8 ns
make sim M=buffer_1in     # 2 combinaciones, 10 ns cada una  → 20 ns
make sim M=buffer_2in     # 4 combinaciones, 10 ns cada una  → 40 ns

gtkwave build/<modulo>_tb.vcd
```

Todos los testbenches son exhaustivos: recorren todas las combinaciones de entrada, comparan cada salida con su ecuación de referencia e imprimen `PASS` si coinciden todas.

## Qué observar en el VCD

### `pg_logic`

Es la misma forma de onda que la del [semisumador](../02_half_adder/README.md#qué-observar-en-el-vcd), con `p1` en el lugar de la suma y `g1` en el del acarreo. Se ve que `p1` y `g1` nunca valen 1 a la vez: a los 30 ns (`a1 = b1 = 1`), `g1` sube y `p1` baja.

### `black_cell`

![Captura de GTKWave de black_cell](../../docs/gtkwave/black_cell_gtkwave.png)

La captura muestra la simulación completa (0–16 ns) con el marcador a los 6 ns, donde `aux` y `Gij` suben.

Añade `Gik`, `Pik`, `Gkj`, `Pkj`, `Gij`, `Pij` y, desde `uut`, la señal interna `aux`:

| Intervalo | Vector `n` | Qué ocurre |
|-----------|------------|------------|
| 0–6 ns    | 0–5        | `Gij = 0`: el grupo alto no genera y no se cumple `Pik · Gkj` |
| 5–6 ns    | 5 (`0101`) | `Pij = 1`: los dos grupos propagan |
| 6–8 ns    | 6–7        | `aux = 1` y `Gij = 1`: **el grupo alto propaga el acarreo que genera el bajo** |
| 7–8 ns    | 7 (`0111`) | `Pij = 1` otra vez |
| 8–16 ns   | 8–15       | `Gij = 1` siempre: **el grupo alto genera por sí solo** (`Gik = 1`) |
| 13–14 y 15–16 ns | 13, 15 | `Pij = 1` |

- `Gij` sube a los 6 ns y ya no baja: entre 6 y 8 ns lo mantiene `aux`; desde los 8 ns, `Gik`. A los 8 ns, `aux` baja y `Gik` sube en el mismo instante, y `Gij` no tiene ningún flanco.
- `Pij` es independiente de `Gik` y de `Gkj`: vale 1 en los vectores 5, 7, 13 y 15, los cuatro en los que `Pik = Pkj = 1`.

### `gray_cell`

Añade `Gik`, `Pik`, `Gkj`, `Gij` y `uut.aux`. `Gij` vale 0 de 0 a 3 ns y **1 desde los 3 ns hasta el final**:

- A los 3 ns (vector `011`: `Pik = Gkj = 1`), sube por el camino de `aux`.
- A los 4 ns, `aux` baja pero `Gik` sube, así que `Gij` se mantiene.
- A los 7 ns (`111`), `aux` vuelve a valer 1 aunque `Gij` ya valía 1 por `Gik`. Los dos caminos de la OR están activos a la vez.

### `buffer_1in` y `buffer_2in`

Las salidas son copias exactas de las entradas, sin ningún retardo, igual que en [00_hello](../00_hello/README.md#qué-observar-en-el-vcd). En `buffer_2in`, `C` sigue a `A` y `D` sigue a `B` de forma independiente: los dos canales no se mezclan.

## Referencias

- N. H. E. Weste y D. M. Harris, *CMOS VLSI Design: A Circuits and Systems Perspective*, 4.ª ed., Addison-Wesley, 2011. Capítulo 11, *Datapath Subsystems*, sección 11.2, *Addition/Subtraction*: generar/propagar, celdas de prefijo y comparación entre arquitecturas de árbol. La figura de la **p. 440** muestra el símbolo y el circuito de las celdas negra, gris y buffer, con sus variantes invertidas y de valencia mayor. La **figura 11.29**, *Tree adder PG networks* (p. 449), muestra la red de prefijos de Brent-Kung junto a otras arquitecturas de árbol.
- R. P. Brent y H. T. Kung, "A Regular Layout for Parallel Adders", *IEEE Transactions on Computers*, vol. C-31, n.º 3, pp. 260–264, 1982. Artículo original del sumador Brent-Kung.
