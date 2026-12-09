# Cifras en un display de 7 segmentos (seg7_digits)

## Concepto

`seg7_digits` es el primer ejemplo con un **periférico externo**: un display de 7 segmentos de un dígito, montado en una protoboard y conectado a la cabecera P1 de la placa (la Mimas no trae display). Cuenta de 0 a 9 a una cifra por segundo y vuelve a 0; la misma cifra sale en binario por LED3..LED0, para comparar.

Sirve para **comprobar el cableado del display con un patrón conocido**. Un segmento cruzado o una resistencia mal puesta se ven enseguida al recorrer las diez cifras; el ejemplo siguiente, `07_counter_display`, no se prueba hasta que este funciona.

Un display de 7 segmentos son 7 LEDs con forma de barra, llamados `a`–`g`. En uno de **cátodo común** los 7 cátodos están unidos (el común, a GND) y cada ánodo es una patilla: un segmento se enciende con un `1` en su patilla, igual que los LEDs de la placa.

```
      a
     ───            seg[0] = a   seg[4] = e
 f │     │ b        seg[1] = b   seg[5] = f
     ─g─            seg[2] = c   seg[6] = g
 e │     │ c        seg[3] = d
     ───
      d
```

La carpeta tiene dos módulos:

| Módulo | Archivo | Qué hace |
|--------|---------|----------|
| `seg7_decoder` | [seg7_decoder.v](seg7_decoder.v) | Combinacional: cifra `0`–`9` → los 7 segmentos. `10`–`15` → apagado |
| `seg7_digits` | [seg7_digits.v](seg7_digits.v) | *Top*: contador de cifras 0–9 que avanza con [`tick_generator`](../03_blinky/tick_generator.v) y lo muestra con `seg7_decoder` |

`seg7_decoder` lo reutiliza `07_counter_display`.

| Puerto / parámetro | Tipo | Descripción |
|--------------------|------|-------------|
| `DIVISOR` | `parameter` | Ciclos por cifra. Por defecto `100_000_000`: 1 s a 100 MHz |
| `clk` | `input` | Reloj de la placa, 100 MHz en P126 |
| `led` | `output`, 4 bits | La cifra en binario: `led[0]` = LED0 |
| `seg` | `output`, 7 bits | Segmentos `a`–`g`, activos a nivel alto, en la cabecera P1 |

## Diagrama de bloques

```mermaid
flowchart LR
    clk(["clk<br/>100 MHz"])
    subgraph top["seg7_digits"]
        tg["tick_generator tg<br/>DIVISOR = 100 000 000"]
        cnt["registro digit<br/>contador módulo 10<br/>9 → 0, si no + 1"]
        dec["seg7_decoder dec"]
        tg -->|"tick → enable"| cnt
        cnt -->|"digit · 4"| dec
    end
    clk --> tg
    clk --> cnt
    cnt -->|"digit · 4"| led(["led[3:0]"])
    dec -->|"seg · 7"| seg(["seg[6:0]"])
```

Las formas redondeadas son los puertos del *top*; las cajas son las dos instancias y el registro `digit` del `always`. `tick` es una habilitación, como en [03](../03_blinky/README.md#pulso-de-habilitación-no-un-reloj-más-lento): `digit` va con el mismo reloj de 100 MHz y solo avanza cuando `tick = 1`.

`seg7_decoder` es **combinacional**: no recibe `clk`, y `seg` cambia en cuanto cambia `digit`. `led[3:0]` es el mismo `digit` sin decodificar (`assign led = digit`). El interior de `tick_generator` está en [03](../03_blinky/README.md#interior-de-tick_generator).

## Teoría de Verilog

`always @(*)` y `case` se presentan en [07_alu](../../modules/07_alu/README.md#case-otra-forma-de-decodificar-el-código-de-operación), y el pulso de habilitación y los parámetros en [03_blinky](../03_blinky/README.md#teoría-de-verilog). Lo nuevo es usar `case` como **tabla de verdad** y escribir sus salidas de forma que se puedan leer.

### `case` como tabla de verdad

```verilog
always @(*) begin
    case (digit)
        //             gfe_dcba
        4'd0:    seg = 7'b011_1111;
        4'd1:    seg = 7'b000_0110;
        ...
        default: seg = 7'b000_0000;
    endcase
end
```

Cada rama es una fila de la tabla de verdad: una entrada y su salida. Es la forma natural de escribir un **decodificador**, cuya salida no sale de una fórmula sino de una tabla que alguien decidió (aquí, la forma de cada cifra). XST lo reconoce y lo dice así:

```
INFO:Xst:3218 - HDL ADVISOR - The RAM <Mram_seg> will be implemented on LUTs ...
```

Es decir, ha entendido el `case` como una **memoria de solo lectura** de 16 posiciones de 7 bits, con `digit` como dirección, y la construye con LUT. Es un aviso informativo: no hay nada que corregir.

### `default`: toda rama asigna `seg`

`digit` tiene 4 bits, así que puede valer 16 cosas, y solo 10 son cifras. Sin la rama `default`, para `10`–`15` el `always @(*)` no asigna `seg`, y la única forma de cumplir eso en hardware es **guardar el valor anterior**: un latch, el mismo problema que el `if` sin `else` de [07_alu](../../modules/07_alu/README.md#ifelse-y-los-latches). Se comprobó quitando la línea:

- **Icarus**: `seg7_decoder_tb` da `FAIL: 6 errores`, uno por cada valor de `10` a `15` (`seg` se queda con la forma del `9`).
- **XST**: 7 avisos `WARNING:Xst:737 - Found 1-bit latch for signal <seg<0>>` …`<seg<6>>`, el aviso de la [§2.2 de la guía](../README.md#22-qué-mirar-en-cada-informe).

XST pone los latches **aunque en `seg7_digits` el contador nunca pase de 9**: sintetiza cada módulo por separado, y `seg7_decoder` tiene una entrada de 4 bits. Con el `default` apagado, los valores `10`–`15` sirven además para dejar el display **en blanco**, que es lo que usará `07_counter_display` entre cifras.

### Literales que se leen como el display

```verilog
//             gfe_dcba
4'd2:    seg = 7'b101_1011;    // a b d e g
```

El literal binario se escribe con el bit más significativo a la izquierda, así que se lee `g f e d c b a`: el `_` no cambia el valor ([literales con tamaño](../../modules/02_half_adder/README.md#literales-con-tamaño)), pero separa `gfe` de `dcba` y el comentario de encima pone la letra de cada columna. Así cada fila se comprueba de un vistazo contra el dibujo de la cifra.

El error más fácil es escribirlo al revés, `a b c d e f g` de izquierda a derecha: el `2` (`a b d e g`) quedaría `7'b110_1101`, que es el `5`. Por eso el TB no compara con otra copia de los bits, sino con las **letras** de cada cifra.

### Orden de los bits del bus de salida

`seg[0]` es `a` y `seg[6]` es `g` en todo el diseño, y el UCF asigna `seg<0>` a la patilla donde está cableado el segmento `a`. El orden dentro del Verilog no se ve en la placa: lo que cuenta es que el UCF y los cables digan lo mismo. Si se cruzan dos cables, el TB sigue en verde (el Verilog es correcto) y el error solo aparece en el display, con una forma característica: ver la tabla de [Qué se debe ver](#qué-se-debe-ver).

### `function` en el testbench

```verilog
function [6:0] letters_to_seg(input [8*7-1:0] s);
```

[seg7_decoder_tb.v](seg7_decoder_tb.v) guarda la forma de cada cifra como texto (`"abdeg"`) y la convierte en el patrón de bits con una **función**. Una `function` es como la [`task`](../../modules/07_alu/README.md#task-en-el-testbench) de 07, pero **devuelve un valor** (aquí de 7 bits, el tipo que va delante del nombre) y se usa dentro de una expresión: `seg !== letters_to_seg(...)`. Dentro no puede haber esperas (`#`, `@`): se evalúa en tiempo cero.

Una cadena en Verilog es un vector de 8 bits por carácter, con el **último carácter en los bits bajos**; si es más corta que el vector, se rellena con ceros por la izquierda. `s[8*i +: 8]` toma el byte `i` (8 bits a partir del bit `8*i`), y `c - "a"` da `0` para `a` y `6` para `g`: el índice del segmento.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=seg7_decoder    # los 16 valores de digit
make sim M=seg7_digits     # DIVISOR = 3, dos vueltas 0…9
gtkwave build/seg7_digits_tb.vcd
```

- [seg7_decoder_tb.v](seg7_decoder_tb.v) recorre los 16 valores de `digit` y compara `seg` con la tabla de letras: las 10 cifras y el apagado de `10`–`15`.
- [seg7_digits_tb.v](seg7_digits_tb.v) usa `DIVISOR = 3` (en la placa son 100 000 000) y comprueba en cada ciclo, durante dos vueltas, que `led` vale la cifra esperada y que `seg` es su forma. Para lo segundo instancia un `seg7_decoder` de referencia: aquí no se prueba el decodificador (ya tiene su TB) sino que el *top* lo conecta bien.

Comprobado con mutantes:

| Mutante | Resultado |
|---------|-----------|
| El `9` sin el segmento `f` | `seg7_decoder_tb`: `FAIL: 1 errores` |
| El `2` escrito en orden `abcdefg` (`7'b110_1101`) | `seg7_decoder_tb`: `FAIL: 1 errores` |
| Sin la rama `default` | `seg7_decoder_tb`: `FAIL: 6 errores` |
| La vuelta en `10` en lugar de `9` | `seg7_digits_tb`: `FAIL: 31 errores` (se ve `10` = apagado) |
| `if (1'b1)` en lugar de `if (tick)` | `seg7_digits_tb`: `FAIL: 52 errores` |
| `seg7_decoder` con la entrada a `4'd0` | `seg7_digits_tb`: `FAIL: 54 errores` |

En GTKWave, añade `clk`, `uut.tick`, `led` en decimal y `seg` en binario: `led` sube de 0 a 9 cada 3 ciclos y `seg` cambia en el mismo flanco.

## En la placa

### Cableado del display

Hace falta un display de 7 segmentos de **un dígito y cátodo común**, 7 resistencias de 330 Ω, una protoboard y cables macho-hembra.

> ⚠️ Antes de cablear, comprueba con la hoja de datos de tu display **qué patilla es cada segmento y cuáles son el común**. No hay un patillaje estándar. Si no tienes la hoja, conecta el común a GND y toca cada patilla con una resistencia de 330 Ω a 3,3 V (patilla P1-39): se enciende un segmento. Si no se enciende ninguno, el display es de **ánodo común** y este ejemplo no sirve tal cual (habría que invertir `seg` y llevar el común a 3,3 V).

Conexiones (números de patilla de la cabecera **según la serigrafía de la placa**):

| Segmento | Puerto | Pin FPGA | Cabecera P1 |
|----------|--------|----------|-------------|
| `a` | `seg<0>` | P131 | 38 |
| `b` | `seg<1>` | P132 | 37 |
| `c` | `seg<2>` | P133 | 36 |
| `d` | `seg<3>` | P134 | 35 |
| `e` | `seg<4>` | P137 | 34 |
| `f` | `seg<5>` | P138 | 33 |
| `g` | `seg<6>` | P139 | 32 |
| común (cátodo) | — | — | 40 (GND) |

- **Una resistencia por segmento**, entre la patilla de la cabecera y la del display. Nunca una sola en el común: la corriente se repartiría entre los segmentos encendidos y el `8` se vería más tenue que el `1`.
- Con 3,3 V y un LED rojo (~2 V), 330 Ω dan unos 4 mA por segmento y unos 28 mA con los 7 encendidos. Por eso el común va a **GND** y no a un pin de la FPGA, que no debe hundir esa corriente.
- La numeración de la cabecera tiene trampa: en el esquemático de Numato el conector está dibujado con la numeración interna de KiCad, que va **al revés** (la patilla 3 del dibujo es la 38 de la serigrafía). La tabla usa la de la serigrafía, que es la misma que la de la [documentación de Numato](https://docs.numato.com/docs/mimas-spartan-6-fpga-development-board/) (§2.8): P1-39 = VCCIO y P1-40 = GND. **Mira la serigrafía de tu placa** antes de conectar el común.
- El punto decimal (`dp`) no se conecta.

### Restricciones

[seg7_digits.ucf](seg7_digits.ucf) tiene el reloj, 4 LEDs y los 7 segmentos, copiados de [mimas.ucf](../mimas.ucf) con la [plantilla de la guía](../README.md#33-estructura-del-ucf-de-cada-ejemplo) (o con PlanAhead, [§3.2](../README.md#32-generar-el-ucf-de-forma-interactiva-planahead)):

```
NET "clk" LOC = P126 | IOSTANDARD = LVCMOS33;
NET "clk" TNM_NET = "clk";
TIMESPEC "TS_clk" = PERIOD "clk" 10 ns HIGH 50%;

NET "led<0>" LOC = P119 | IOSTANDARD = LVCMOS33;
...
NET "led<3>" LOC = P116 | IOSTANDARD = LVCMOS33;

NET "seg<0>" LOC = P131 | IOSTANDARD = LVCMOS33;   # a  P1-38
...
NET "seg<6>" LOC = P139 | IOSTANDARD = LVCMOS33;   # g  P1-32
```

Los 7 pines están en el **banco 0**, el mismo de los LEDs, así que van a 3,3 V con el puente `GS2` en 1-2 y usan `LVCMOS33`. Cuatro de ellos (P131–P134) son pines de reloj global (`GCLK16`–`GCLK19`); usados como salidas normales no tienen nada de especial.

### Implementar

1. `xil ise` → **File → New Project** con **Name** `seg7_digits` y **Location** `build/ise/`, y el dispositivo de la [§1.6 de la guía](../README.md#16-comprobar-la-instalación).
2. **Project → Add Source** → `fpga/06_seg7_digits/seg7_digits.v`, `fpga/06_seg7_digits/seg7_decoder.v`, `fpga/06_seg7_digits/seg7_digits.ucf` y **`fpga/03_blinky/tick_generator.v`**. Los TB no se añaden.
3. En **Generate Programming File → Process Properties**, marca **Create Binary Configuration File** ([§4](../README.md#4-generar-el-archivo-bin)).
4. Doble clic en **Generate Programming File**. Crea `build/ise/seg7_digits/seg7_digits.bin`.

### Qué mirar en los informes

Números del flujo por línea de comandos (`build/ise/06_seg7_digits/run.sh`).

**Síntesis**: **ningún `WARNING`**, solo el `INFO:Xst:3218` del `case` convertido en ROM. En *HDL Synthesis Report*:

```
Found 27-bit register for signal <count>.
Found 4-bit register for signal <led>.
```

`count` es el de `tick_generator`: `$clog2(100_000_000) = 27` bits. El registro de 4 bits es `digit`; XST le da el nombre del puerto `led` porque `assign led = digit` los une. En total 31 flip-flops, un `BUFGP` y 11 `OBUF` (4 LEDs y 7 segmentos). *Clock Information*: una sola fila, `clk | BUFGP | 31`.

**Map**: 0 avisos. `Number of Slice Registers: 31`, `Number of Slice LUTs: 71`, `Number of occupied Slices: 23`, `Number of bonded IOBs: 12`, `Number of BUFG/BUFGMUXs: 1`.

**Place & Route**: *slack* de 5,727 ns (periodo mínimo 4,273 ns), *hold* 0,454 ns, `All constraints were met.`

**Pinout Report**: lo importante de este ejemplo. Los 7 `seg<i>` tienen que salir como `OUTPUT`, `LVCMOS33` y `LOCATED`, en los pines de la tabla. El nombre del pin confirma el esquemático: `P131 | seg<0> | IO_L35N_GCLK16_0`, …, `P139 | seg<6> | IO_L3N_0`, todos con sufijo `_0` (banco 0).

### Programar

Con la placa conectada por USB ([§5 de la guía](../README.md#5-programar-la-placa-desde-linux-mimasconfigpy)):

```bash
python3 ~/herramientas/mimas/mimasconfig.py /dev/ttyACM0 build/ise/seg7_digits/seg7_digits.bin
```

### Qué se debe ver

El display muestra `0`, `1`, `2` … `9`, una cifra por segundo, y vuelve a `0`. LED3..LED0 muestran la misma cifra en binario: con el `5` en el display, `0101`.

| Lo que ves | Causa probable |
|------------|----------------|
| Las cifras 0…9 bien formadas, a 1 Hz, iguales a LED3..LED0 | Correcto |
| Los LEDs cuentan pero el display no enciende nada | Común sin conectar a GND, o display de ánodo común |
| Un segmento nunca se enciende | Su cable o su resistencia: el `8` lo delata |
| Un segmento está siempre encendido | Ese cable va a VCCIO (P1-39) en lugar de a su pin |
| El `0` se ve bien pero el `1` enciende `e` y `f` en lugar de `b` y `c` | Display conectado en espejo: `b`↔`f` y `c`↔`e` cruzados |
| El `0` se ve como `8` sin un segmento, y el `1` no es una barra vertical | `g` cruzado con otro segmento: busca cuál falta en el `0` |
| Las cifras son "letras raras" pero cambian a 1 Hz | Bus al revés: `seg<0>` cableado a `g`. Revisa la tabla de cableado |
| El display no cambia y LED3..LED0 tampoco | `clk` no llega: revisa `LOC = P126` en el Pinout Report |
| Brillo distinto entre cifras | Una sola resistencia en el común en lugar de una por segmento |

Para localizar un cable cruzado, mira cada cifra contra su forma: el `1` solo usa `b` y `c`, el `7` añade `a`, el `4` añade `f` y `g` al `1`, y el `8` los enciende todos.
