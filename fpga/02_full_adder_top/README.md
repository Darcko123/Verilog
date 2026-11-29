# Sumador completo en la placa (full_adder_top)

## Concepto

`full_adder_top` es la primera vez que un diseño de [`modules/`](../../modules/) llega a la placa y el primero con **entradas**: tres pulsadores entran al [`full_adder`](../../modules/03_full_adder/) de `modules/03` y el resultado sale por los LEDs. El sumador no se copia ni se modifica: el *top* es un envoltorio (*wrapper*) que lo instancia y adapta sus puertos a lo que hay en la placa.

Lo que hay que adaptar son las polaridades:

- Los **pulsadores** cierran a GND: sin pulsar, el pin queda a `1` (por el `PULLUP` del UCF); pulsado, a `0`. El *top* los invierte para que pulsado = `1` = entrada a 1.
- Los **LEDs** son activos a nivel alto, como se vio en [01_led_pattern](../01_led_pattern/): un `1` enciende.

Los LEDs se reparten en dos grupos, separados por tres apagados, para leer a la vez la entrada y el resultado:

```
LED:  7    6    5    4  3  2    1     0
      a    b    cin  ·  ·  ·    cout  s
      └ pulsadores ┘   apagados └ a + b + cin ┘
```

| Puerto | Dirección | Ancho | Descripción |
|--------|-----------|-------|-------------|
| `sw`   | `input`   | 3 bits | Pulsadores, activos a nivel bajo: `sw[2]` = `a` (SW2), `sw[1]` = `b` (SW1), `sw[0]` = `cin` (SW0) |
| `led`  | `output`  | 8 bits | `led[7:5]` = entradas, `led[4:2]` = `0`, `led[1:0]` = `{cout, s}` |

SW3 no se usa: no está en los puertos ni en el UCF.

## Tabla de verdad en la placa

Es la [tabla de `full_adder`](../../modules/03_full_adder/README.md#full_adder) traducida a pulsadores y LEDs (● encendido, ○ apagado). Los LEDs 4..2 están siempre apagados y no se muestran.

| Pulsas | LED7 a | LED6 b | LED5 cin | LED1 cout | LED0 s | a + b + cin |
|--------|--------|--------|----------|-----------|--------|-------------|
| nada          | ○ | ○ | ○ | ○ | ○ | 0 |
| SW0           | ○ | ○ | ● | ○ | ● | 1 |
| SW1           | ○ | ● | ○ | ○ | ● | 1 |
| SW1 + SW0     | ○ | ● | ● | ● | ○ | 2 |
| SW2           | ● | ○ | ○ | ○ | ● | 1 |
| SW2 + SW0     | ● | ○ | ● | ● | ○ | 2 |
| SW2 + SW1     | ● | ● | ○ | ● | ○ | 2 |
| SW2 + SW1 + SW0 | ● | ● | ● | ● | ● | 3 |

Los pulsadores son momentáneos: hay que **mantenerlos pulsados** mientras se lee la fila.

## Teoría de Verilog

El código usa la [conexión de puertos por nombre](../../modules/04_prefix_cells/README.md#conexión-de-puertos-por-nombre), el operador `~` de [01_nand_gate](../../modules/01_nand_gate/README.md#teoría-de-verilog) y la [selección de rango](../../modules/03_full_adder/README.md#vectores-buses). Lo nuevo es cómo se encaja un módulo ya hecho en una placa.

### El *wrapper* de placa

El módulo *top* tiene los puertos de la placa (`sw`, `led`, con los nombres de [mimas.ucf](../mimas.ucf)) y dentro instancia el diseño, que tiene los suyos (`a`, `b`, `cin`, `s`, `cout`):

```verilog
wire [2:0] pressed = ~sw;    // 1 = pulsador apretado

full_adder fa (
    .a(pressed[2]),
    .b(pressed[1]),
    .cin(pressed[0]),
    .s(led[0]),
    .cout(led[1])
);
```

Así `full_adder` sigue siendo el mismo que se simula en `modules/03`, sin saber nada de pines ni de polaridades. Todo lo que depende de la placa (inversión de los pulsadores, qué LED es cada señal) queda en el *wrapper*. Es el patrón de todos los ejemplos de `fpga/` que reutilizan un módulo: el nombre acaba en `_top` y el diseño no se toca.

`wire [2:0] pressed = ~sw;` declara el cable y le asigna valor en la misma línea; equivale a `wire [2:0] pressed;` seguido de `assign pressed = ~sw;`.

### Señales activas a nivel bajo

Una señal **activa a nivel bajo** hace su función cuando vale `0`. Para no confundirse, la inversión se hace **una sola vez, en la frontera** (aquí, `pressed = ~sw`) y el resto del diseño trabaja con lógica positiva. Dar a la señal invertida un nombre propio (`pressed`) evita escribir `~sw[2]` en cada uso y olvidarlo en alguno.

La inversión no cuesta lógica en el sumador: XST la mete dentro de las LUT, que solo guardan otra tabla de verdad. El informe de síntesis lo muestra:

```
# BELS                             : 6
#      GND                         : 1
#      INV                         : 3
#      LUT3                        : 2
# IO Buffers                       : 11
#      IBUF                        : 3
#      OBUF                        : 8
```

Las dos `LUT3` son `s` y `cout`, ya con las entradas invertidas, como en el [`full_adder` sin UCF de la guía](../README.md#22-qué-mirar-en-cada-informe). Los tres `INV` son el camino directo de cada pulsador a su LED (`led[7:5] = pressed`), que no pasa por ninguna LUT. `GND` alimenta los LEDs 4..2.

Map va más allá: mete los tres `INV` en los propios bloques de entrada (cada IOB de Spartan-6 tiene un inversor opcional, `IINV`), así que `pressed` sale ya invertido del pin y llega igual a la LUT y a los LEDs 7..5. Las dos `LUT3` comparten las mismas tres entradas y caben en **una sola LUT6** con sus dos salidas, O5 y O6. Al final, la inversión de los pulsadores no gasta ni una LUT.

### Toda salida del *top* tiene valor

`led[4:2]` no tiene función, pero se le asigna `3'b000`. Una salida del *top* sin asignar no es un error en Verilog, y tampoco lo es para ISE: en simulación vale `z`, y XST quita sus `OBUF` **sin ningún aviso** (5 en lugar de 8), así que esos pines quedan como no usados y su estado lo decide `bitgen`, no el diseño. Asignarla deja el LED apagado por el código, y el TB, que compara el bus entero, lo comprueba (`z` ≠ `0`).

### Dónde encuentra cada herramienta `full_adder`

- **Icarus**: el `Makefile` pasa un `-y` por cada carpeta de `modules/` y de `fpga/` ([03_full_adder](../../modules/03_full_adder/README.md#cómo-encuentra-el-compilador-los-módulos-iverilog--y)), así que `full_adder_top_tb.v` encuentra `full_adder.v` sin copiarlo.
- **ISE** no busca módulos en carpetas: hay que añadir `modules/03_full_adder/full_adder.v` al proyecto como una fuente más (ver [Implementar](#implementar)). Si falta, la síntesis se detiene con `ERROR:HDLCompiler:1654 - ... Instantiating <fa> from unknown module <full_adder>`.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=full_adder_top           # 8 combinaciones, 80 ns
gtkwave build/full_adder_top_tb.vcd
```

[full_adder_top_tb.v](full_adder_top_tb.v) recorre las 8 combinaciones de `{a, b, cin}` cada 10 ns. Pone en `sw` el **complemento** de lo pulsado (`sw = ~abc`), como haría la placa, y compara los 8 LEDs de una vez con `{abc, 3'b000, a + b + cin}`. Imprime `PASS` si coinciden los 8 casos.

Comparar el bus entero, y no solo `led[1:0]`, comprueba también que los LEDs de entrada reflejan los pulsadores y que los del medio están apagados. Si se intercambian `s` y `cout` en el *wrapper*, el TB da `FAIL: 6 errores` (todos los casos salvo `000` y `111`, donde `s = cout`).

En GTKWave, añade `abc`, `uut.sw`, `uut.pressed` y `led` en binario: `sw` es siempre el complemento de `pressed`, y `led` sigue la tabla de arriba.

## En la placa

### Restricciones

[full_adder_top.ucf](full_adder_top.ucf) tiene 3 pulsadores y 8 LEDs, copiados de [mimas.ucf](../mimas.ucf) con la [plantilla de la guía](../README.md#33-estructura-del-ucf-de-cada-ejemplo). También se puede generar de forma interactiva con PlanAhead ([§3.2](../README.md#32-generar-el-ucf-de-forma-interactiva-planahead)):

```
NET "sw<0>" LOC = P124 | IOSTANDARD = LVCMOS33 | PULLUP;
NET "sw<1>" LOC = P123 | IOSTANDARD = LVCMOS33 | PULLUP;
NET "sw<2>" LOC = P121 | IOSTANDARD = LVCMOS33 | PULLUP;

NET "led<0>" LOC = P119 | IOSTANDARD = LVCMOS33;
...
NET "led<7>" LOC = P111 | IOSTANDARD = LVCMOS33;
```

El `PULLUP` es obligatorio: la placa no tiene resistencia de *pull-up*, y sin ella un pulsador suelto deja el pin al aire (ver la tabla de [Qué se debe ver](#qué-se-debe-ver)).

### Implementar

1. `xil ise` → **File → New Project** con **Name** `full_adder_top` y **Location** `build/ise/`, y el dispositivo de la [§1.6 de la guía](../README.md#16-comprobar-la-instalación).
2. **Project → Add Source** → `fpga/02_full_adder_top/full_adder_top.v`, `fpga/02_full_adder_top/full_adder_top.ucf` y **`modules/03_full_adder/full_adder.v`**. ISE marca `full_adder_top` como *top* porque es el único módulo que no instancia nadie; si no, clic derecho → **Set as Top Module**.
3. En **Generate Programming File → Process Properties**, marca **Create Binary Configuration File** ([§4](../README.md#4-generar-el-archivo-bin)).
4. Doble clic en **Generate Programming File**. Crea `build/ise/full_adder_top/full_adder_top.bin`.

### Qué mirar en los informes

- **Síntesis**: 2 `LUT3`, 3 `INV`, 3 `IBUF` y 8 `OBUF` (ver [arriba](#señales-activas-a-nivel-bajo)). Ningún aviso salvo el informativo `Xst:29`.
- **Map**: 0 avisos, `Number of Slice LUTs: 1`, con `Number using O5 and O6: 1` (`s` y `cout` en la misma LUT6), y `Number of bonded IOBs: 11 out of 102`.
- **Place & Route**: `All signals are completely routed.` No hay reloj, así que no hay restricción de temporización que cumplir.
- **Pinout Report**: los 3 `sw<i>` como `INPUT` con `PULLUP` y los 8 `led<i>` como `OUTPUT`, todos `LVCMOS33` y `LOCATED`. Si un `sw<i>` no muestra `PULLUP`, falta en el UCF:

```
|P119 |led<0> |IOB |IO_L63P_SCP7_0   |OUTPUT |LVCMOS33 |0 |12 |SLOW |       |...|LOCATED |
|P121 |sw<2>  |IOB |IO_L62P_0        |INPUT  |LVCMOS33 |0 |   |     |PULLUP |...|LOCATED |
|P123 |sw<1>  |IOB |IO_L37N_GCLK12_0 |INPUT  |LVCMOS33 |0 |   |     |PULLUP |...|LOCATED |
|P124 |sw<0>  |IOB |IO_L37P_GCLK13_0 |INPUT  |LVCMOS33 |0 |   |     |PULLUP |...|LOCATED |
```

P120 (SW3) aparece como `UNUSED`, igual que P126 (el reloj), porque este diseño no los usa.

### Programar

Con la placa conectada por USB ([§5 de la guía](../README.md#5-programar-la-placa-desde-linux-mimasconfigpy)):

```bash
python3 ~/herramientas/mimas/mimasconfig.py /dev/ttyACM0 build/ise/full_adder_top/full_adder_top.bin
```

### Qué se debe ver

Sin pulsar nada, **todos los LEDs apagados**. Recorre la [tabla de verdad](#tabla-de-verdad-en-la-placa) fila a fila: los LEDs 7..5 encienden con su pulsador y los LEDs 1..0 muestran la suma en binario. Con los tres pulsados se encienden cinco: LED7, LED6, LED5, LED1 y LED0 (1 + 1 + 1 = `11`).

| Lo que ves | Causa probable |
|------------|----------------|
| Todo apagado en reposo; la tabla se cumple | Correcto |
| En reposo, LED7..5 y LED0 o LED1 encendidos; se apagan al pulsar | Falta la inversión: el diseño trata `sw` como activo a nivel alto |
| LEDs que parpadean o cambian al acercar el dedo, sin pulsar | Falta `PULLUP` en el UCF: el pin queda flotando |
| Un pulsador enciende el LED de otro | `LOC` cruzados entre `sw<i>`: revisa el Pinout Report contra el UCF |
| `cout` y `s` intercambiados (SW0 enciende LED1) | Las conexiones `.s()` y `.cout()` del *wrapper* están cruzadas; el TB lo detecta |
