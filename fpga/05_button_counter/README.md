# Contador de pulsaciones con antirrebote (button_counter)

## Concepto

`button_counter` cuenta pulsaciones en los 8 LEDs: SW0 suma 1, SW1 vuelve a 0 y, mientras se mantiene SW2, SW0 se cuenta **sin antirrebote**. Así se ven en la misma placa el problema y la solución.

Llévalo al display → [07_counter_display](../07_counter_display/): el mismo contador en decimal en un display de 7 segmentos.

Un pulsador tiene dos problemas que los interruptores de la simulación no tienen:

1. **Rebota.** Los contactos metálicos chocan y se separan varias veces antes de quedarse cerrados, durante unos milisegundos. A 100 MHz cada rebote dura miles de ciclos, así que el diseño ve varias pulsaciones donde hubo una:

   ```
   btn (pin)  ‾‾‾‾‾‾|_|‾|__|‾|_______________________|‾|_|‾‾‾‾‾‾‾
                    └── rebotes ──┘                └ rebote ┘
   sin filtro       +1  +1   +1                        +1        → +4
   con filtro       ______________________|‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾|______   → +1
                                  ←20 ms→
   ```

2. **Es asíncrono.** Cambia en cualquier momento, también justo en el flanco de reloj. El flip-flop que lo lee puede quedar **metaestable**: ni `0` ni `1` durante un tiempo, y dos partes del circuito pueden leer valores distintos.

El ejemplo resuelve cada problema con una pieza:

- [`debounce`](debounce.v): **sincronizador** de dos flip-flops (asincronía) y **contador de estabilidad** (rebotes). Su salida solo cambia cuando la entrada lleva `STABLE_CYCLES` ciclos seguidos con el mismo valor nuevo.
- **Detector de flanco**: convierte el nivel filtrado (`1` mientras está pulsado) en un pulso de un ciclo, que es lo que espera el `enable` de [`program_counter`](../../modules/09_program_counter/).

| Puerto / parámetro | Tipo | Descripción |
|--------------------|------|-------------|
| `STABLE_CYCLES` | `parameter` | Ciclos que la entrada tiene que estar estable. Por defecto `2_000_000`: 20 ms a 100 MHz |
| `clk` | `input` | Reloj de la placa, 100 MHz en P126 |
| `btn_inc` | `input` | SW0 (P124), activo a nivel bajo: +1 por pulsación |
| `btn_clr` | `input` | SW1 (P123), activo a nivel bajo: el contador vuelve a `0` |
| `btn_raw` | `input` | SW2 (P121), activo a nivel bajo: mientras se mantiene, SW0 se cuenta sin antirrebote |
| `led` | `output`, 8 bits | Valor del contador: `led[0]` = LED0 = bit menos significativo |

`debounce` tiene un único parámetro, `STABLE_CYCLES`, y dos puertos: `in` (asíncrona, directa del pin) y `out` (sincronizada y filtrada).

## Diagrama de bloques

### `button_counter`

```mermaid
flowchart LR
    clk(["clk<br/>100 MHz"])
    btn_inc(["btn_inc"])
    btn_raw(["btn_raw"])
    btn_clr(["btn_clr"])
    subgraph top["button_counter"]
        n_inc["NOT"]
        n_raw["NOT"]
        n_clr["NOT"]
        db_inc["debounce db_inc<br/>STABLE_CYCLES = 2 000 000"]
        sync["registros inc_sync<br/>sincronizador 2 FF"]
        db_raw["debounce db_raw<br/>STABLE_CYCLES = 2 000 000"]
        db_clr["debounce db_clr<br/>STABLE_CYCLES = 2 000 000"]
        ed_db["detector de flanco<br/>registro inc_db_q"]
        ed_raw["detector de flanco<br/>registro inc_raw_q"]
        mux["MUX"]
        pc["program_counter pc"]
        d0["8'd0"]
        n_inc -->|"~btn_inc → in"| db_inc
        n_inc -->|"~btn_inc"| sync
        n_raw -->|"~btn_raw → in"| db_raw
        n_clr -->|"~btn_clr → in"| db_clr
        db_inc -->|inc_db| ed_db
        sync -->|"inc_sync[1]"| ed_raw
        ed_db -->|"edge_db (sel = 0)"| mux
        ed_raw -->|"edge_raw (sel = 1)"| mux
        db_raw -->|"raw_mode → sel"| mux
        mux -->|enable| pc
        db_clr -->|"clr → load"| pc
        d0 -->|"dato · 8"| pc
    end
    btn_inc --> n_inc
    btn_raw --> n_raw
    btn_clr --> n_clr
    clk --> db_inc & db_raw & db_clr & sync & ed_db & ed_raw & pc
    pc -->|"q · 8"| led(["led[7:0]"])
```

Las formas redondeadas son los puertos del *top*; las cajas son las instancias, con su tipo y su nombre en el `.v`, y los registros del propio `button_counter`. **Todos los bloques van con el mismo `clk` de 100 MHz.**

SW0 (`btn_inc`) sigue dos caminos: el filtrado, por `db_inc`, y el crudo, que solo pasa por el sincronizador `inc_sync`. Cada camino tiene su detector de flanco: un flip-flop con el nivel del ciclo anterior y una AND, `x & ~x_q` ([detección de flanco](#detección-de-flanco)). El multiplexor es `raw_mode ? edge_raw : edge_db`, y `clr` entra por `load` con `dato` fijo a `8'd0`, así que hace de reset síncrono ([reset con `load`](#reset-con-load)). En la síntesis, XST ve que `inc_sync` es igual al sincronizador de `db_inc` y deja uno solo ([`Xst:2261`](#tres-instancias-del-mismo-módulo)). El interior de [`program_counter`](../../modules/09_program_counter/README.md#diagrama-de-bloques) está en su README, y el de `debounce` en el diagrama de abajo.

### Interior de `debounce`

```mermaid
flowchart LR
    clk(["clk"])
    pin(["in"])
    subgraph deb["debounce"]
        s0["registro sync[0]"]
        s1["registro sync[1]"]
        neq["sync[1] ≠ out"]
        cnt["registro count<br/>count + 1 o 0"]
        full["== STABLE_CYCLES − 1"]
        and1["AND"]
        ro["registro out<br/>valor inicial 0"]
        s0 --> s1
        s1 -->|"sync[1]"| neq
        ro -->|out| neq
        neq -->|"1: cuenta · 0: a 0"| cnt
        cnt -->|"count · W"| full
        neq --> and1
        full --> and1
        and1 -->|"a 0"| cnt
        and1 -->|enable| ro
        s1 -->|"sync[1] → D"| ro
    end
    pin --> s0
    clk --> s0 & s1 & cnt & ro
    ro --> pout(["out"])
```

`sync[0]` y `sync[1]` forman el sincronizador ([por qué dos](#sincronizador-dos-flip-flops-seguidos)). Mientras `sync[1]` es igual que `out`, `count` está a 0, y cada rebote lo devuelve a 0. Cuando lleva `STABLE_CYCLES` ciclos seguidos distinto, la AND da `1`: `out` copia `sync[1]` y `count` vuelve a 0 ([contador de estabilidad](#antirrebote-contador-de-estabilidad)). `W = $clog2(STABLE_CYCLES)` bits: 21 con el valor por defecto.

## Teoría de Verilog

El contador se explica en [09_program_counter](../../modules/09_program_counter/README.md#teoría-de-verilog), los parámetros y los valores iniciales en [03_blinky](../03_blinky/README.md#parameter-un-módulo-configurable) y las constantes en los puertos en [04_program_counter_top](../04_program_counter_top/README.md#constantes-en-las-entradas-de-un-módulo). Lo nuevo es cómo se lee una entrada asíncrona y ruidosa.

### Sincronizador: dos flip-flops seguidos

```verilog
reg [1:0] sync = 2'b00;
always @(posedge clk)
    sync <= {sync[0], in};
```

`sync[0]` lee el pin y puede quedar metaestable si `in` cambia justo en el flanco. `sync[1]` lo copia un ciclo después: en esos 10 ns `sync[0]` casi siempre se ha decidido por `0` o `1`, así que `sync[1]` sí tiene un valor válido. **Solo `sync[1]` se usa en el resto del diseño.** El precio es un retardo de 2 ciclos (20 ns), que en un pulsador no se nota.

`{sync[0], in}` es una [concatenación](../../modules/02_half_adder/README.md#concatenación--) de 2 bits: en cada flanco, `in` entra por el bit 0 y lo que había en el bit 0 pasa al bit 1. Es un **registro de desplazamiento** escrito en una línea.

Cualquier entrada que no venga del reloj de la placa necesita un sincronizador antes de usarse en lógica secuencial. En [02_full_adder_top](../02_full_adder_top/) no hacía falta porque no había reloj: el sumador es combinacional y sus salidas cambian en cuanto cambian las entradas.

### Atributos de síntesis: `(* SHREG_EXTRACT = "NO" *)`

```verilog
(* SHREG_EXTRACT = "NO" *) reg [1:0] sync = 2'b00;
```

Sin esta línea, XST reconoce el registro de desplazamiento y lo mete en **una LUT** configurada como memoria de desplazamiento (`SRLC16E`), que gasta menos que dos flip-flops. Para un sincronizador es justo lo que no se quiere: un `SRL` no es un flip-flop y no da el ciclo de margen contra la metaestabilidad. El informe de síntesis lo dice así:

```
Found 2-bit shift register for signal <db_clr/sync_1>.
# Shift Registers                  : 3
#      SRLC16E                     : 3
```

`(* ... *)` es un **atributo**: una indicación para la herramienta de síntesis que va delante de la declaración. Icarus lo acepta y lo ignora; XST lo lee y deja `sync` como dos flip-flops (`FD`). Probado con `(* ASYNC_REG = "TRUE" *)`, el atributo que se usa en Vivado: también quita los `SRL`, pero XST 14.7 lo trata como un `KEEP` y da tres avisos `Xst:638`/`Xst:1303`.

### Antirrebote: contador de estabilidad

```verilog
if (sync[1] == out)
    count <= 0;
else if (count == STABLE_CYCLES - 1) begin
    out   <= sync[1];
    count <= 0;
end else
    count <= count + 1'b1;
```

Mientras la entrada coincide con `out`, el contador está a `0`. Cuando cambia, empieza a contar, y **cada rebote lo devuelve a `0`**. Solo si la entrada se mantiene `STABLE_CYCLES` ciclos seguidos, `out` la copia. Por eso:

- un pulso de `STABLE_CYCLES` ciclos pasa y uno de `STABLE_CYCLES - 1` no;
- `out` cambia `STABLE_CYCLES + 2` ciclos después de que la entrada deje de rebotar (2 del sincronizador).

Con `STABLE_CYCLES = 2_000_000` son 20 ms: más que el rebote de un pulsador típico (unos pocos ms) y menos de lo que una persona nota como retraso. El contador tiene `$clog2(2_000_000) = 21` bits.

### Detección de flanco

```verilog
always @(posedge clk)
    inc_db_q <= inc_db;            // nivel del ciclo anterior

wire edge_db = inc_db & ~inc_db_q; // 1 solo en el ciclo en que inc_db pasa de 0 a 1
```

`inc_db` vale `1` todo el tiempo que se mantiene el pulsador, millones de ciclos. Si fuera directo al `enable`, el contador sumaría en cada uno de ellos. `inc_db_q` es el mismo nivel retrasado un ciclo: `edge_db` vale `1` solo en el ciclo en que el nivel es `1` ahora y era `0` antes, el **flanco de subida**. Es el mismo tipo de pulso de un ciclo que [`tick`](../03_blinky/README.md#pulso-de-habilitación-no-un-reloj-más-lento): el contador sigue con el reloj de la placa y solo avanza cuando el pulso vale `1`.

El flanco se detecta en cada camino (`edge_raw`, `edge_db`) y luego se elige con `raw_mode ? edge_raw : edge_db` ([operador condicional](../../modules/07_alu/README.md#el-operador-condicional--)). Si se eligiera primero el nivel y después se detectara el flanco, cambiar de modo con SW0 pulsado podría generar una cuenta falsa.

### Tres instancias del mismo módulo

```verilog
debounce #(.STABLE_CYCLES(STABLE_CYCLES)) db_inc (.clk(clk), .in(~btn_inc), .out(inc_db));
debounce #(.STABLE_CYCLES(STABLE_CYCLES)) db_clr (.clk(clk), .in(~btn_clr), .out(clr));
debounce #(.STABLE_CYCLES(STABLE_CYCLES)) db_raw (.clk(clk), .in(~btn_raw), .out(raw_mode));
```

Cada [instancia](../../modules/03_full_adder/README.md#instanciación-de-módulos-propios) es una copia independiente del circuito, con sus propios registros: tres sincronizadores y tres contadores de 21 bits. El `~` invierte el pulsador (pulsado = `0`, [02](../02_full_adder_top/README.md#señales-activas-a-nivel-bajo)) antes de entrar, así que dentro de `debounce` y del resto del diseño `1` significa "pulsado".

Los dos sincronizadores de SW0 (el de `db_inc` y `inc_sync`, el del camino crudo) leen la misma entrada y son idénticos. XST lo detecta y deja uno:

```
INFO:Xst:2261 - The FF/Latch <inc_sync_0> in Unit <button_counter> is equivalent to the following FF/Latch, which will be removed : <db_inc/sync_0>
```

### Reset con `load`

`program_counter` no tiene reset ([09](../../modules/09_program_counter/README.md#cómo-se-añadiría-un-reset)), pero tiene `load`, que tiene prioridad sobre `enable`. Con `dato = 8'd0` fijo, `load = clr` es un **reset síncrono** sin tocar `modules/09`. `clr` también pasa por `debounce`: aquí los rebotes no importan (poner a 0 varias veces da 0), pero el sincronizador sí.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=debounce          # STABLE_CYCLES = 8
make sim M=button_counter    # STABLE_CYCLES = 4
gtkwave build/debounce_tb.vcd
```

[debounce_tb.v](debounce_tb.v) usa `STABLE_CYCLES = 8` (en la placa son 2 000 000) y una tarea `hold(v, n)` que pone la entrada a `v` durante `n` ciclos y cuenta cada cambio de `out` ([`task`](../../modules/07_alu/README.md#task-en-el-testbench)). Comprueba que:

- los rebotes al pulsar y al soltar dan **un único cambio** de `out` cada uno;
- `out` sigue a `0` a los `S + 1` ciclos de estabilizarse la entrada y pasa a `1` justo a los `S + 2`;
- un pulso de `S - 1` ciclos no pasa y uno de `S`, sí.

[button_counter_tb.v](button_counter_tb.v) usa `STABLE_CYCLES = 4`. Pone el contador a 0 con `btn_clr` (sin esa carga, `q` valdría `x`), da 5 pulsaciones limpias (+1 al pulsar, nada más al mantener ni al soltar), una pulsación con rebotes (+1) y la misma pulsación con `btn_raw` pulsado (+4, uno por cada flanco de bajada de `btn_inc`), y vuelve a 0.

Comprobado con mutantes:

| Mutante | Resultado |
|---------|-----------|
| `debounce` sin sincronizador (`sync <= {in, in}`) | `FAIL: 1 errores` (cambia a los `S + 1` ciclos) |
| `debounce` con `STABLE_CYCLES - 2` | `FAIL: 3 errores` (pasa el pulso de `S - 1`) |
| `debounce` sin poner `count` a 0 en cada rebote | `FAIL: 4 errores` |
| `button_counter` sin invertir `btn_inc` | `FAIL: 5 errores` (cuenta al soltar) |
| `enable` = nivel `inc_db`, sin flanco | `FAIL: 12 errores` |
| `enable` = `edge_db` siempre, sin modo crudo | `FAIL: 1 errores` |
| `load` fijo a `0` | `FAIL: 14 errores` |

En GTKWave, con `debounce_tb.vcd`: `in`, `uut.sync`, `uut.count` en decimal y `out`. Se ve `count` empezar a contar con cada rebote y volver a 0, hasta que llega a 7 y `out` cambia.

## En la placa

### Restricciones

[button_counter.ucf](button_counter.ucf) tiene el reloj, tres pulsadores y los 8 LEDs, copiados de [mimas.ucf](../mimas.ucf) con la [plantilla de la guía](../README.md#33-estructura-del-ucf-de-cada-ejemplo) (o con PlanAhead, [§3.2](../README.md#32-generar-el-ucf-de-forma-interactiva-planahead)):

```
NET "clk" LOC = P126 | IOSTANDARD = LVCMOS33;
NET "clk" TNM_NET = "clk";
TIMESPEC "TS_clk" = PERIOD "clk" 10 ns HIGH 50%;

NET "btn_inc" LOC = P124 | IOSTANDARD = LVCMOS33 | PULLUP;   # SW0: +1
NET "btn_clr" LOC = P123 | IOSTANDARD = LVCMOS33 | PULLUP;   # SW1: a 0
NET "btn_raw" LOC = P121 | IOSTANDARD = LVCMOS33 | PULLUP;   # SW2: sin antirrebote

NET "led<0>" LOC = P119 | IOSTANDARD = LVCMOS33;
...
NET "led<7>" LOC = P111 | IOSTANDARD = LVCMOS33;
```

Los pulsadores tienen nombres propios en el *top* (`btn_inc`, no `sw<0>`): se copia el pin de `mimas.ucf` y se cambia el nombre (regla 2 de la plantilla). SW3 (P120) no se usa.

### Implementar

1. `xil ise` → **File → New Project** con **Name** `button_counter` y **Location** `build/ise/`, y el dispositivo de la [§1.6 de la guía](../README.md#16-comprobar-la-instalación).
2. **Project → Add Source** → `fpga/05_button_counter/button_counter.v`, `fpga/05_button_counter/debounce.v`, `fpga/05_button_counter/button_counter.ucf` y **`modules/09_program_counter/program_counter.v`**. Los TB no se añaden.
3. En **Generate Programming File → Process Properties**, marca **Create Binary Configuration File** ([§4](../README.md#4-generar-el-archivo-bin)).
4. Doble clic en **Generate Programming File**. Crea `build/ise/button_counter/button_counter.bin`.

### Qué mirar en los informes

**Síntesis**: el único aviso es el `HDLCompiler:413` de `program_counter.v`, igual que en [04](../04_program_counter_top/README.md#qué-mirar-en-los-informes). En *HDL Synthesis Report*, por cada `debounce`:

```
Found 2-bit register for signal <sync>.
Found 21-bit register for signal <count>.
Found 1-bit register for signal <out>.
Found 21-bit adder for signal <count[20]_GND_2_o_add_3_OUT> created at line 32.
```

En total, 82 flip-flops (3 × 24 de los `debounce`, 2 de los detectores de flanco y 8 de `q`; los 2 de `db_inc/sync` se quitan por ser iguales a `inc_sync`, `Xst:2261`), 168 LUT, 12 IOB (reloj, 3 pulsadores y 8 LEDs) y 1 `BUFG`. En *Primitive and Black Box Usage* **no debe aparecer ningún `SRLC16E`**: si aparece, falta el atributo `SHREG_EXTRACT`. XST estima un periodo mínimo de 4,594 ns, holgado para los 10 ns del `PERIOD`.

**Place & Route / Timing Report**: debe terminar con `All constraints were met.` El camino más largo es el de un contador de 21 bits, más corto que los de 25 y 26 bits de [03](../03_blinky/) y [04](../04_program_counter_top/).

**Pinout Report**: `clk` en P126, `btn_inc`/`btn_clr`/`btn_raw` en P124/P123/P121 como `INPUT` con `PULLUP`, y los 8 `led<i>` como `OUTPUT`; todos `LVCMOS33` y `LOCATED`. P120 (SW3) aparece como `UNUSED`.

### Programar

Con la placa conectada por USB ([§5 de la guía](../README.md#5-programar-la-placa-desde-linux-mimasconfigpy)):

```bash
python3 ~/herramientas/mimas/mimasconfig.py /dev/ttyACM0 build/ise/button_counter/button_counter.bin
```

### Qué se debe ver

Los LEDs arrancan en `0000_0000`. Cada pulsación de **SW0** suma exactamente 1, en el momento de pulsar (no al soltar), y mantenerlo pulsado no suma más. **SW1** vuelve a `0000_0000`.

Para ver los rebotes, **mantén SW2 y pulsa SW0** varias veces: algunas pulsaciones sumarán 2 o más. Cuántas depende del pulsador; si con pulsaciones normales no se ve, prueba a pulsar despacio o de lado, que es cuando más rebota. Suelta SW2 y la misma pulsación vuelve a sumar 1.

| Lo que ves | Causa probable |
|------------|----------------|
| Cada pulsación de SW0 suma 1, también despacio o de lado | Correcto |
| Con SW2 mantenido, alguna pulsación suma 2 o más | Correcto: son los rebotes |
| SW0 suma al soltar, no al pulsar | Falta el `~` de `btn_inc`: `debounce` ve "pulsado" al revés |
| Mientras se mantiene SW0, los LEDs cuentan solos muy deprisa o a media luz | `enable` recibe el nivel (`inc_db`) en lugar del flanco (`edge_db`) |
| Sin SW2, alguna pulsación suma 2 | `STABLE_CYCLES` demasiado pequeño (¿el 4 del TB?), o este pulsador rebota más de 20 ms: sube `STABLE_CYCLES` |
| Hay que pulsar con fuerza o la respuesta se nota lenta | `STABLE_CYCLES` demasiado grande |
| Los LEDs cuentan solos sin pulsar nada | Falta `PULLUP` en `btn_inc`: el pin flota. Revisa el Pinout Report |
| SW1 no hace nada y SW0 sí | `LOC` de `btn_clr` mal: revisa el Pinout Report |
| *Translate* falla con `NET "sw<0>" not found` | El UCF usa el nombre de `mimas.ucf`; el puerto es `btn_inc` |
