# LED que parpadea (blinky)

## Concepto

`blinky` es el primer ejemplo de `fpga/` que usa el **reloj de la placa**: LED0 y LED1 parpadean de forma alterna, uno encendido mientras el otro está apagado, y cada uno completa un parpadeo por segundo. El oscilador va a 100 MHz, así que el diseño cuenta 50 000 000 ciclos (0,5 s) entre cada cambio de los LEDs.

La carpeta tiene dos módulos:

| Módulo | Archivo | Qué hace |
|--------|---------|----------|
| `tick_generator` | [tick_generator.v](tick_generator.v) | Da un pulso `tick` de un ciclo cada `DIVISOR` ciclos de `clk` |
| `blinky` | [blinky.v](blinky.v) | Instancia `tick_generator` y cambia `led1` y `led2` en cada pulso. Es el módulo *top* |

`tick_generator` se queda en esta carpeta, pero lo reutilizan los ejemplos siguientes: `04_program_counter_top` lo usará para que el contador avance a un ritmo visible.

Puertos de `tick_generator`:

| Puerto / parámetro | Tipo | Descripción |
|--------------------|------|-------------|
| `DIVISOR` | `parameter` | Ciclos entre pulsos. Por defecto `100_000_000` (1 s a 100 MHz). Mínimo 2 |
| `clk` | `input` | Reloj |
| `tick` | `output` | `1` durante un ciclo cada `DIVISOR` ciclos; el primero, en el ciclo `DIVISOR - 1` |

Puertos de `blinky`:

| Puerto / parámetro | Tipo | Descripción |
|--------------------|------|-------------|
| `DIVISOR` | `parameter` | Ciclos entre cambios de los LEDs. Por defecto `50_000_000`: cambia cada 0,5 s, un parpadeo completo por segundo (1 Hz) |
| `clk` | `input` | Reloj de la placa, 100 MHz en P126 |
| `led1` | `output` | LED0. Empieza apagado |
| `led2` | `output` | LED1. Empieza encendido: es siempre el opuesto de `led1` |

## Diagrama de bloques

### `blinky`

```mermaid
flowchart LR
    clk(["clk<br/>100 MHz"])
    subgraph top["blinky"]
        tg["tick_generator tg<br/>DIVISOR = 50 000 000"]
        ff1["registro led1<br/>valor inicial 0"]
        ff2["registro led2<br/>valor inicial 1"]
        n1["NOT"]
        n2["NOT"]
        tg -->|"tick → enable"| ff1
        tg -->|"tick → enable"| ff2
        ff1 --> n1
        n1 -->|"~led1 → D"| ff1
        ff2 --> n2
        n2 -->|"~led2 → D"| ff2
    end
    clk --> tg
    clk --> ff1
    clk --> ff2
    ff1 --> led1(["led1"])
    ff2 --> led2(["led2"])
```

Las formas redondeadas son los puertos del *top*; las cajas son la instancia `tg` y los dos flip-flops que describe el `always` de [blinky.v](blinky.v). Cada flip-flop se realimenta a través de un inversor, y su `enable` es `tick`.

**Todos los flip-flops del diseño van con el mismo reloj de 100 MHz.** `tick` no es un reloj, es una **habilitación**: los flip-flops de `led1` y `led2` solo cargan su valor invertido en el flanco en el que `tick = 1`, una vez cada `DIVISOR` ciclos. En la síntesis, XST se da cuenta de que `led2` es siempre `~led1` y deja un solo flip-flop ([informes](#qué-mirar-en-los-informes)).

### Interior de `tick_generator`

```mermaid
flowchart LR
    clk(["clk"])
    subgraph tgen["tick_generator"]
        cnt["registro count<br/>valor inicial 0"]
        inc["+ 1"]
        cmp["== DIVISOR − 1"]
        z["0"]
        mux["MUX"]
        cnt -->|"count · W"| inc
        cnt -->|"count · W"| cmp
        inc -->|"count + 1 (sel = 0)"| mux
        z -->|"sel = 1"| mux
        cmp -->|"tick → sel"| mux
        mux -->|"· W → D"| cnt
    end
    clk --> cnt
    cmp -->|tick| tick(["tick"])
```

`W = $clog2(DIVISOR)` bits: 26 con el `DIVISOR` de `blinky` ([por qué](#clog2-el-ancho-del-contador-sale-del-parámetro)). El multiplexor es el `if (tick) … else …` del `always`: `count` sube de uno en uno hasta que el comparador da `tick = 1`, y en el flanco siguiente vuelve a 0. `tick` es combinacional, sale del comparador, y solo dura el ciclo en el que `count = DIVISOR − 1`.

## Teoría de Verilog

Lo secuencial (`always @(posedge clk)`, `<=`, el reloj del TB) se explica en [09_program_counter](../../modules/09_program_counter/README.md#teoría-de-verilog). Lo nuevo aquí son los **parámetros**, el **valor inicial** de un registro y la forma correcta de hacer algo "más lento" que el reloj.

### `parameter`: un módulo configurable

```verilog
module tick_generator #(
    parameter DIVISOR = 100_000_000
) (
    input  wire clk,
    output wire tick
);
```

Un **parámetro** es una constante del módulo que se puede cambiar **en cada instancia**. Va en su propia lista, `#( … )`, entre el nombre del módulo y los puertos. El valor que se escribe ahí es el **valor por defecto**, que se usa si quien instancia el módulo no da otro.

No es una señal: no ocupa flip-flops ni cables. El compilador lo sustituye por su valor antes de construir el circuito, así que en la FPGA `DIVISOR - 1` es la constante `49_999_999` y no una resta.

### Dar valor a un parámetro al instanciar: `#(...)`

```verilog
tick_generator #(.DIVISOR(DIVISOR)) tg (
    .clk(clk),
    .tick(tick)
);
```

`#(.DIVISOR(…))` va entre el nombre del módulo y el de la instancia, y se escribe **por nombre**, igual que los puertos ([conexión por nombre](../../modules/04_prefix_cells/README.md#conexión-de-puertos-por-nombre)). Aquí `blinky` le pasa a `tick_generator` su propio parámetro, así que basta cambiar uno para cambiar los dos.

Es lo que permite simular el mismo código que va a la placa: el TB instancia `blinky #(.DIVISOR(4))` y los LEDs cambian cada 4 ciclos en lugar de cada 50 000 000. Con el valor de la placa habría que simular un segundo entero, 10⁸ ciclos, para ver un solo parpadeo. El TB de `tick_generator` incluso usa dos instancias del mismo módulo con dos valores distintos:

```verilog
tick_generator #(.DIVISOR(4)) uut4 (.clk(clk), .tick(tick4));
tick_generator #(.DIVISOR(5)) uut5 (.clk(clk), .tick(tick5));
```

### `localparam`: una constante que no se cambia desde fuera

[blinky_tb.v](blinky_tb.v) declara `localparam DIVISOR = 4;`. Un `localparam` es como un `parameter`, pero **no se puede cambiar al instanciar**: es una constante interna. Sirve para no repetir un número: el TB lo usa en la instancia, en la duración del bucle y en el valor esperado, y basta cambiarlo en un sitio.

### `$clog2`: el ancho del contador sale del parámetro

```verilog
reg [$clog2(DIVISOR)-1:0] count = 0;
```

El contador va de `0` a `DIVISOR - 1`. `$clog2(n)` da el logaritmo en base 2 de `n` redondeado hacia arriba, que es justo el número de bits que hacen falta para contar `n` valores: `$clog2(50_000_000) = 26`, porque 2²⁵ < 50 000 000 ≤ 2²⁶. Si se cambia `DIVISOR`, el contador cambia de ancho solo. XST lo confirma en el informe de síntesis: `Found 26-bit register for signal <count>`. Con `DIVISOR` = 4, 5, 8 y 9 da 2, 3, 3 y 4 bits, los mismos valores que usa Icarus.

Lo habitual sería guardarlo en un `localparam WIDTH = $clog2(DIVISOR);`, pero **XST no lo acepta**: en la síntesis da `ERROR:HDLCompiler:815 - … System function call clog2 is not allowed here`, aunque Icarus lo simula sin quejarse. Dentro del rango de la declaración sí lo acepta. Es un ejemplo de que "pasa en Icarus" no garantiza "sintetiza en ISE": por eso cada ejemplo se pasa por las dos herramientas.

### Valor inicial en la declaración: `reg count = 0`

```verilog
reg [$clog2(DIVISOR)-1:0] count = 0;    // tick_generator
output reg led1 = 1'b0, led2 = 1'b1    // blinky
```

Sin valor inicial, un `reg` empieza en `x` en simulación (ver [el reloj del TB en 09](../../modules/09_program_counter/README.md#generar-un-reloj-en-el-testbench)), y `x + 1` sigue siendo `x`: el contador no arrancaría nunca. El `= 0` de la declaración resuelve las dos herramientas a la vez:

- **Icarus** lo trata como una asignación en el instante 0.
- **XST** lo usa como el **valor de arranque** del flip-flop: tras configurar la FPGA, cada flip-flop del Spartan-6 empieza con el valor que se le diga (`INIT`), sin necesidad de un reset.

Así `count` empieza en `0` y los LEDs empiezan en estados opuestos (`led1` apagado, `led2` encendido), igual en la simulación y en la placa. Sirve para el **arranque**, no sustituye a un reset: no hay forma de volver a ese valor sin reconfigurar la FPGA. Si `tick_generator` no tiene valor inicial, su TB da `FAIL: 80 errores`; si `led2` empieza en `0` en lugar de `1`, el de `blinky` da `FAIL: 32 errores` (los dos LEDs iguales durante 32 ciclos).

### Pulso de habilitación, no un reloj más lento

La tentación es dividir el reloj: un contador que invierte una señal `slow_clk` cada 0,5 s y un segundo bloque con `always @(posedge slow_clk)`. En simulación funciona igual; en la FPGA es un **reloj derivado** (*clock gating*), y tiene tres problemas:

1. **No va por la red de reloj.** Los relojes llegan a todos los flip-flops a la vez gracias a una red dedicada, la de los `BUFG`. `slow_clk` sale de un flip-flop y va por rutado normal, así que llega a cada destino en un instante distinto.
2. **ISE no lo comprueba.** La restricción `PERIOD` está puesta sobre `clk`. `slow_clk` es otro reloj y queda fuera del análisis de temporización.
3. **Cruce de dominios.** Lo que pase de un bloque a otro cruza entre dos relojes sin relación de fase, el mismo problema que darán los pulsadores en `05_button_counter`.

Se probó pasando una versión así por el mismo flujo de ISE. **No sale ningún `WARNING`**. Solo hay un aviso informativo, `INFO:Xst:2169 - HDL ADVISOR - Some clock signals were not automatically buffered by XST with BUFG/BUFR resources`, y una segunda fila en la tabla *Clock Information* del informe de síntesis:

```
Clock Signal                       | Clock buffer(FF name)  | Load  |
-----------------------------------+------------------------+-------+
slow_clk                           | NONE(led1)             | 1     |
clk                                | BUFGP                  | 27    |
```

`NONE(led1)` significa que `slow_clk` no tiene buffer de reloj. En el Timing Report, `slow_clk` solo aparece si se piden los caminos sin restringir (*Unconstrained PERIOD analysis*). En `blinky` la tabla tiene **una sola fila**, `clk | BUFGP | 27`: es la forma rápida de comprobar que un diseño tiene un solo reloj.

La alternativa correcta es la de este ejemplo: el contador no genera un reloj, genera `tick`, y el registro lento sigue en el reloj rápido con `if (tick)`. Es el mismo `if` sin `else` que hace de habilitación en [program_counter](../../modules/09_program_counter/README.md#retener-sin-else-flip-flop-frente-a-latch).

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=tick_generator    # DIVISOR = 4 y 5, 40 ciclos
make sim M=blinky            # DIVISOR = 4, 32 ciclos
gtkwave build/blinky_tb.vcd
```

Los dos TB generan un reloj de 10 ns, como el de la placa, y miran las salidas en cada flanco de bajada, a mitad de ciclo:

- [tick_generator_tb.v](tick_generator_tb.v) comprueba, en cada uno de 40 ciclos, que `tick` vale `1` **solo** en los ciclos `DIVISOR - 1`, `2·DIVISOR - 1`… Así detecta un pulso que llega tarde, uno que dura dos ciclos o uno que falta. Se prueban un `DIVISOR` potencia de 2 (4, contador de 2 bits que usa todos sus valores) y otro que no lo es (5, contador de 3 bits que no llega a 7).
- [blinky_tb.v](blinky_tb.v) comprueba que `led1` empieza en `0` y cambia cada `DIVISOR` ciclos (`0000 1111 0000 …` durante 8 semiperiodos) y que `led2` es siempre su opuesto (`1111 0000 1111 …`).

Comprobado con mutantes: si el pulso sale en `count == DIVISOR` en lugar de `DIVISOR - 1`, o si el contador tiene un bit menos, los dos TB fallan. Si `led1` se invierte en cada ciclo (sin `if (tick)`), o si `led2` no se invierte, falla `blinky_tb`.

En GTKWave, añade `clk`, `uut.tg.count` en decimal, `uut.tg.tick`, `led1` y `led2`: `count` sube de 0 a 3, `tick` se pone a 1 justo en el 3 y en el flanco siguiente `count` vuelve a 0 y `led1` y `led2` cambian.

## En la placa

### Restricciones

[blinky.ucf](blinky.ucf) tiene el reloj y dos LEDs, copiados de [mimas.ucf](../mimas.ucf) con la [plantilla de la guía](../README.md#33-estructura-del-ucf-de-cada-ejemplo). También se puede generar de forma interactiva con PlanAhead ([§3.2](../README.md#32-generar-el-ucf-de-forma-interactiva-planahead)):

```
NET "clk" LOC = P126 | IOSTANDARD = LVCMOS33;
NET "clk" TNM_NET = "clk";
TIMESPEC "TS_clk" = PERIOD "clk" 10 ns HIGH 50%;

NET "led1" LOC = P119 | IOSTANDARD = LVCMOS33;
NET "led2" LOC = P118 | IOSTANDARD = LVCMOS33;
```

Dos cosas nuevas respecto a los ejemplos anteriores:

- **El reloj y su `PERIOD`.** `TNM_NET` le da al reloj un nombre de grupo y `TIMESPEC … PERIOD` le dice a ISE que llega cada 10 ns con un 50 % del tiempo a 1. Sin esa línea, ISE implementa el diseño igual, pero no comprueba si los caminos entre flip-flops caben en un ciclo. P126 es un pin de reloj global (`GCLK14`), y XST le pone solo un `BUFGP` (buffer de reloj global).
- **`led1` y `led2` son puertos de 1 bit**, así que en el UCF son `NET "led1"` y `NET "led2"`, no `NET "led<0>"` y `NET "led<1>"` como en `mimas.ucf`: se copia el pin y se pone el nombre del puerto del *top* (regla 2 de la [§3.3](../README.md#33-estructura-del-ucf-de-cada-ejemplo)). Con `led<0>`, *Translate* falla con `ERROR:ConstraintSystem:59 - Constraint <NET "led<0>" LOC = P119 |> …: NET "led<0>" not found`.

### Implementar

1. `xil ise` → **File → New Project** con **Name** `blinky` y **Location** `build/ise/`, y el dispositivo de la [§1.6 de la guía](../README.md#16-comprobar-la-instalación).
2. **Project → Add Source** → `fpga/03_blinky/blinky.v`, `fpga/03_blinky/tick_generator.v` y `fpga/03_blinky/blinky.ucf`. Los TB no se añaden. `blinky` queda como *top* porque nadie lo instancia; si no, clic derecho → **Set as Top Module**.
3. En **Generate Programming File → Process Properties**, marca **Create Binary Configuration File** ([§4](../README.md#4-generar-el-archivo-bin)).
4. Doble clic en **Generate Programming File**. Crea `build/ise/blinky/blinky.bin`.

### Qué mirar en los informes

**Síntesis**: ningún aviso salvo `Xst:29`. En *HDL Synthesis Report*, los bloques del diseño:

```
Found 26-bit register for signal <count>.
Found 26-bit adder for signal <count[25]_GND_2_o_add_1_OUT> created at line 20.
Found 1-bit register for signal <led1>.
Found 1-bit register for signal <led2>.
```

Pero `led2` es siempre el opuesto de `led1`, y XST lo detecta: `INFO:Xst:3203 - The FF/Latch <led1> in Unit <blinky> is the opposite to the following FF/Latch, which will be removed : <led2>`. No usa un segundo flip-flop, sino un inversor delante de la salida (por eso son 27 flip-flops y no 28).

En *Primitive and Black Box Usage*, 27 flip-flops (`FD`: 26 de `count` y 1 de `led1`), un `BUFGP` para el reloj y la cadena de acarreo del sumador (`MUXCY` y `XORCY`, la lógica de acarreo dedicada de cada *slice*). Los `LUT2` (uno por bit) eligen entre la suma y el `0` del borrado cuando llega `tick`, y los `LUT6` comparan `count` con 49 999 999. En *Clock Information*, una sola fila: `clk | BUFGP | 27`.

**Map**: 0 avisos. `Number of Slice Registers: 27`, `Number of Slice LUTs: 61`, `Number of bonded IOBs: 3 out of 102`, `Number of BUFG/BUFGMUXs: 1`. Todo el diseño ocupa el 1 % de la FPGA.

**Place & Route / Timing Report**: es el primer ejemplo con algo que cumplir. Al final del informe de *Place & Route*:

```
  Constraint                                |    Check    | Worst Case |  Best Case | Timing |   Timing
                                            |             |    Slack   | Achievable | Errors |    Score
----------------------------------------------------------------------------------------------------------
  TS_clk = PERIOD TIMEGRP "clk" 10 ns HIGH  | SETUP       |     6.203ns|     3.797ns|       0|           0
  50%                                       | HOLD        |     0.424ns|            |       0|           0

All constraints were met.
```

- **Slack** (holgura) = lo que sobra del periodo en el camino más lento: 10 ns − 3,797 ns ≈ 6,203 ns. Si fuera negativo, la restricción no se cumpliría: la línea empezaría con `*` y en lugar de `All constraints were met.` habría errores de temporización.
- **Best Case Achievable**: el periodo mínimo con el que funcionaría, 3,797 ns, unos 260 MHz.
- El camino más lento (en **Design Summary → Static Timing**, o en `blinky.twr`) va de un bit de `count` al borrado de otro pasando por la comparación: `tg/count_3 → … → tg/count_10`, con 3 niveles de lógica. El 66 % del retardo es rutado, no lógica.

**Pinout Report**: `clk` en P126 como `INPUT`, `led1` en P119 y `led2` en P118 como `OUTPUT`, todos `LVCMOS33` y `LOCATED`.

### Programar

Con la placa conectada por USB ([§5 de la guía](../README.md#5-programar-la-placa-desde-linux-mimasconfigpy)):

```bash
python3 ~/herramientas/mimas/mimasconfig.py /dev/ttyACM0 build/ise/blinky/blinky.bin
```

### Qué se debe ver

LED0 y LED1 parpadean a 1 Hz en oposición: cuando uno está encendido el otro está apagado, medio segundo cada uno. Los demás LEDs quedan apagados, porque el diseño no los usa y `bitgen` pone una resistencia de *pull-down* en los pines sin usar.

Para comprobar la frecuencia, **cuenta 60 encendidos de LED0 con un cronómetro: debería tardar 1 minuto**. Un oscilador de cristal se desvía del orden de decenas de ppm (milisegundos por minuto), así que con un cronómetro no debería notarse ninguna diferencia. Si la frecuencia de tu placa no fuera exactamente 100 MHz, ajusta `DIVISOR`, que es el valor por defecto del parámetro de [blinky.v](blinky.v): con los segundos medidos `t` para 60 parpadeos, `DIVISOR_nuevo = 50_000_000 × 60 / t`.

| Lo que ves | Causa probable |
|------------|----------------|
| LED0 parpadea a 1 Hz (60 en 1 minuto) | Correcto |
| LED0 parpadea a 0,5 Hz (60 en 2 minutos) | Se usó el `DIVISOR` por defecto de `tick_generator` (100 000 000) en lugar del de `blinky`: falta el `#(.DIVISOR(DIVISOR))` |
| LED0 encendido fijo, a media intensidad | Cambia demasiado rápido para verlo: `DIVISOR` muy pequeño (p. ej. el 4 del TB) |
| LED0 apagado fijo | `clk` no llega: revisa `LOC = P126` en el Pinout Report |
| *Translate* falla con `ERROR:ConstraintSystem:59` sobre `NET "led<0>"` | El UCF usa el nombre de `mimas.ucf` y no el del puerto de 1 bit: tiene que ser `NET "led1"` |
| LED0 y LED1 encendidos o apagados a la vez | `led2` no es el opuesto de `led1`: revisa el valor inicial de `led2` y que `blinky.v` lo invierta |
