# Contador en la placa (program_counter_top)

## Concepto

`program_counter_top` lleva a la placa el [`program_counter`](../../modules/09_program_counter/) de `modules/09`: un contador de 8 bits cuyo valor se ve en binario en los 8 LEDs. Es el segundo ejemplo que usa el reloj de 100 MHz y junta dos piezas ya vistas:

- [`tick_generator`](../03_blinky/tick_generator.v), de [03_blinky](../03_blinky/), da un pulso de un ciclo cada `DIVISOR` ciclos.
- `program_counter` cuenta +1 en cada flanco de reloj en el que `enable = 1`.

Si `enable` fuera siempre `1`, el contador sumaría 100 millones de veces por segundo y los LEDs se verían todos a media luz. Con `enable = tick`, suma una vez cada `DIVISOR` ciclos, y los LEDs cuentan a un ritmo que se puede seguir con la vista.

| Puerto / parámetro | Tipo | Descripción |
|--------------------|------|-------------|
| `DIVISOR` | `parameter` | Ciclos entre cuentas. Por defecto `25_000_000`: 4 cuentas por segundo |
| `clk` | `input` | Reloj de la placa, 100 MHz en P126 |
| `led` | `output`, 8 bits | Valor del contador: `led[0]` = LED0 = bit menos significativo |

A `DIVISOR = 25_000_000` el contador da una vuelta completa (256 cuentas) en 64 s:

| LED | Bit | Cambia cada |
|-----|-----|-------------|
| LED0 | `q[0]` | 0,25 s |
| LED1 | `q[1]` | 0,5 s |
| LED2 | `q[2]` | 1 s |
| LED3 | `q[3]` | 2 s |
| LED4 | `q[4]` | 4 s |
| LED5 | `q[5]` | 8 s |
| LED6 | `q[6]` | 16 s |
| LED7 | `q[7]` | 32 s |

## Diagrama de bloques

```mermaid
flowchart LR
    clk(["clk<br/>100 MHz"])
    subgraph top["program_counter_top"]
        tg["tick_generator tg<br/>DIVISOR = 25 000 000"]
        pc["program_counter pc"]
        l0["1'b0"] -->|load| pc
        d0["8'd0"] -->|"dato · 8"| pc
        tg -->|"tick → enable"| pc
    end
    clk --> tg
    clk --> pc
    pc -->|"q · 8"| led(["led[7:0]"])
```

Las formas redondeadas son los puertos del *top* (los pines de la placa); las cajas son las instancias, con su tipo y su nombre en el `.v`. `· 8` indica un bus de 8 bits.

Los dos bloques van con el **mismo** reloj: `tick` entra por `enable`, así que es una habilitación y no un reloj ([por qué](../03_blinky/README.md#pulso-de-habilitación-no-un-reloj-más-lento)). `load` está fijo a `1'b0`, así que `dato` no se usa y el contador solo cuenta. El interior de cada bloque está en su propio README: [`tick_generator`](../03_blinky/README.md#interior-de-tick_generator) y [`program_counter`](../../modules/09_program_counter/README.md#diagrama-de-bloques).

## Teoría de Verilog

El contador se explica en [09_program_counter](../../modules/09_program_counter/README.md#teoría-de-verilog) y los parámetros en [03_blinky](../03_blinky/README.md#parameter-un-módulo-configurable). Lo nuevo es cómo se conectan dos módulos con constantes y qué valor tiene un registro sin reset al arrancar.

### Constantes en las entradas de un módulo

```verilog
program_counter pc (
    .clk(clk),
    .load(1'b0),
    .dato(8'd0),
    .enable(tick),
    .q(led)
);
```

Un puerto de entrada puede recibir una **constante** en lugar de un cable. `1'b0` es un literal de 1 bit con valor 0 y `8'd0`, uno de 8 bits en decimal con valor 0: llevan el **tamaño** escrito, así que coinciden con el ancho del puerto. Como `load` vale siempre `0`, el `if (load)` de `program_counter` nunca se cumple y `dato` no se usa; la síntesis lo sabe y no genera la lógica de carga. Se sigue conectando `dato` porque un puerto de entrada sin conectar queda a `z` y XST avisa.

La salida `.q(led)` conecta un `reg` de dentro de `program_counter` con un `wire` del *top* (`output wire [7:0] led`): fuera del módulo todo es un cable, aunque dentro sea un registro.

### Registro sin reset: el valor de arranque

`program_counter` no tiene reset ni valor inicial ([09](../../modules/09_program_counter/README.md#cómo-se-añadiría-un-reset)). En simulación, `q` vale `x` hasta la primera carga, y `x + 1` sigue siendo `x`. En la FPGA no pasa: al configurarla, cada flip-flop del Spartan-6 empieza en un valor concreto, y **XST usa `0` si el código no dice otro** ([03](../03_blinky/README.md#valor-inicial-en-la-declaración-reg-count--0)). Así, en la placa `q` arranca en `0` aunque el código no lo diga.

Eso significa que el mismo diseño se comporta distinto en las dos herramientas, y el testbench tiene que compensarlo. Como el *top* no tiene entrada de carga, el TB le da a `q` el valor que tendrá en la FPGA:

```verilog
initial uut.pc.q = 8'd0;
```

`uut.pc.q` es una **referencia jerárquica**: el nombre del módulo bajo prueba (`uut`), la instancia dentro de él (`pc`) y la señal (`q`), separados por puntos. Solo se puede usar en simulación; el sintetizador no la admite. Sin esa línea, el TB da `FAIL: 1200 errores`: `led` vale `x` todo el rato.

La consecuencia práctica es que **el contador solo vuelve a `0` reconfigurando la FPGA** (apagando y encendiendo, o volviendo a cargar el `.bin`). Un reset de verdad llega con un pulsador en [05_button_counter](../05_button_counter/).

### Dónde encuentra cada herramienta los módulos

El *top* instancia dos módulos de dos carpetas distintas, y ninguna es la suya:

- **Icarus**: el `Makefile` pasa un `-y` por cada carpeta de `modules/` y de `fpga/`, así que encuentra `tick_generator.v` en `fpga/03_blinky/` y `program_counter.v` en `modules/09_program_counter/` sin copiarlos.
- **ISE** no busca en carpetas: hay que añadir **los dos archivos** al proyecto ([Implementar](#implementar)). Si falta uno, la síntesis se detiene con `ERROR:HDLCompiler:1654 - ... Instantiating <…> from unknown module <…>`.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=program_counter_top    # DIVISOR = 4, 1200 ciclos (300 cuentas)
gtkwave build/program_counter_top_tb.vcd
```

[program_counter_top_tb.v](program_counter_top_tb.v) usa `DIVISOR = 4` (en la placa serían 100 000 000 de ciclos para una sola vuelta de LED0) y mira `led` en cada flanco de bajada: tras `k` ciclos tiene que valer `(k / DIVISOR) % 256`. Son 300 cuentas, para que se vea el **desbordamiento** (`255 → 0`) y la segunda vuelta empezada.

Comprobado con mutantes: con `enable` fijo a `1` falla (`FAIL: 1196 errores`, el contador va 4 veces más rápido); con `load` fijo a `1`, también (`FAIL: 1193 errores`, `q` se queda en `dato = 0`); y sin la línea `initial uut.pc.q = 8'd0;`, `FAIL: 1200 errores`.

En GTKWave, añade `clk`, `uut.tg.tick`, `uut.pc.q` en decimal y `led`: `q` cambia un ciclo después de cada `tick`.

## En la placa

### Restricciones

[program_counter_top.ucf](program_counter_top.ucf) tiene el reloj y los 8 LEDs, copiados de [mimas.ucf](../mimas.ucf) con la [plantilla de la guía](../README.md#33-estructura-del-ucf-de-cada-ejemplo). También se puede generar de forma interactiva con PlanAhead ([§3.2](../README.md#32-generar-el-ucf-de-forma-interactiva-planahead)):

```
NET "clk" LOC = P126 | IOSTANDARD = LVCMOS33;
NET "clk" TNM_NET = "clk";
TIMESPEC "TS_clk" = PERIOD "clk" 10 ns HIGH 50%;

NET "led<0>" LOC = P119 | IOSTANDARD = LVCMOS33;
...
NET "led<7>" LOC = P111 | IOSTANDARD = LVCMOS33;
```

No hay nada nuevo respecto a los ejemplos [01](../01_led_pattern/) y [03](../03_blinky/): el reloj con su `PERIOD` y un bus de 8 LEDs.

### Implementar

1. `xil ise` → **File → New Project** con **Name** `program_counter_top` y **Location** `build/ise/`, y el dispositivo de la [§1.6 de la guía](../README.md#16-comprobar-la-instalación).
2. **Project → Add Source** → `fpga/04_program_counter_top/program_counter_top.v`, `fpga/04_program_counter_top/program_counter_top.ucf`, **`fpga/03_blinky/tick_generator.v`** y **`modules/09_program_counter/program_counter.v`**. Los TB no se añaden. `program_counter_top` queda como *top* porque nadie lo instancia; si no, clic derecho → **Set as Top Module**.
3. En **Generate Programming File → Process Properties**, marca **Create Binary Configuration File** ([§4](../README.md#4-generar-el-archivo-bin)).
4. Doble clic en **Generate Programming File**. Crea `build/ise/program_counter_top/program_counter_top.bin`.

### Qué mirar en los informes

**Síntesis**: el único aviso es de `program_counter.v`:

```
WARNING:HDLCompiler:413 - ".../program_counter.v" Line 14: Result of 9-bit expression is truncated to fit in 8-bit target.
```

Es `q <= q + 1`: la suma se calcula con un bit más y se guardan 8, que es justo el desbordamiento deseado ([09](../../modules/09_program_counter/README.md#ancho-del-incremento-y-desbordamiento)). Icarus no lo avisa y aquí es inofensivo. En *HDL Synthesis Report*:

```
Found 25-bit register for signal <count>.
Found 25-bit adder for signal <count[24]_GND_2_o_add_1_OUT> created at line 20.
Found 8-bit register for signal <q>.
Found 8-bit adder for signal <q[7]_GND_3_o_add_1_OUT> created at line 14.
```

`count` mide 25 bits y no 26 como en `blinky`, porque `$clog2(25_000_000) = 25`. Son 33 flip-flops (25 + 8), 74 LUT, 9 IOB (el reloj y 8 LEDs) y un `BUFG`, y una sola fila en *Clock Information*: `clk | BUFGP`.

**Map**: 33 *Slice Registers*, 74 *Slice LUTs* en 21 *slices* ocupados, 9 IOB y 1 `BUFG`. Sin avisos.

**Place & Route / Timing Report**: termina con `All constraints were met.`, como en [03_blinky](../03_blinky/README.md#qué-mirar-en-los-informes). En la tabla de restricciones de PAR:

```
TS_clk = PERIOD TIMEGRP "clk" 10 ns HIGH  | SETUP |  5.851ns|  4.149ns| 0| 0
50%                                       | HOLD  |  0.447ns|          | 0| 0
```

El camino más largo es el del contador de 25 bits y tarda 4,149 ns: sobran 5,851 ns de los 10 del `PERIOD`. Es casi lo mismo que en `blinky` (3,797 ns con 26 bits): el contador de 8 bits de `program_counter` es más corto y no cuenta.

**Pinout Report**: `clk` en P126 como `INPUT` y los 8 `led<i>` como `OUTPUT`, todos `LVCMOS33` y `LOCATED`. Los pulsadores (P124, P123, P121, P120) aparecen como `UNUSED`.

### Programar

Con la placa conectada por USB ([§5 de la guía](../README.md#5-programar-la-placa-desde-linux-mimasconfigpy)):

```bash
python3 ~/herramientas/mimas/mimasconfig.py /dev/ttyACM0 build/ise/program_counter_top/program_counter_top.bin
```

### Qué se debe ver

Los LEDs cuentan en binario desde `0000_0000`, LED0 a la derecha, y a las 256 cuentas (64 s) vuelven a empezar. Para comprobar la frecuencia, **cronometra una vuelta**: LED7 se enciende a los 32 s y se apaga a los 64 s, cuando todos los LEDs vuelven a `0`. Si no sale 64 s, ajusta `DIVISOR` como en [03_blinky](../03_blinky/README.md#qué-se-debe-ver): `DIVISOR_nuevo = 25_000_000 × 64 / t`.

Probado en la placa (proyecto `build/ise/ProgramCounter/`).

Para comprobar la dirección del bus, vigila que LED0 sea el más rápido: si el más rápido fuera LED7, los LEDs estarían cruzados.

| Lo que ves | Causa probable |
|------------|----------------|
| LED0 parpadea a 2 Hz y LED7 cambia a los 32 s | Correcto |
| Todos los LEDs a media luz, sin cambios visibles | Se pasó el `DIVISOR` del TB (4) o `enable` está fijo a `1` |
| LED0 cambia cada 0,5 s y todo va al doble de lento | Falta el `#(.DIVISOR(DIVISOR))`: `tick_generator` usó su valor por defecto, 100 000 000 |
| El LED más rápido es LED7 | `LOC` de los `led<i>` cruzados: revisa el Pinout Report |
| Todos apagados y quietos | `clk` no llega: revisa `LOC = P126` en el Pinout Report |
| Empieza en un valor distinto de `0000_0000` | El valor inicial de los flip-flops no es `0`: no debería pasar con XST |
| *Translate* falla con `NET "led<0>" not found` | El UCF tiene un nombre que no existe en el *top*: el puerto es `led`, un bus de 8 bits |
