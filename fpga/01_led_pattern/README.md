# Patrón fijo en los LEDs (led_pattern)

## Concepto

`led_pattern` es el primer diseño que se carga en la placa. No tiene entradas ni reloj: pone un valor constante en los 8 LEDs. Lo que se aprende aquí no es el circuito, sino el camino completo de un diseño hasta el hardware: **UCF → implementación → Pinout Report → `.bin` → placa**.

El patrón es `8'b1000_0011`, elegido para que cualquier fallo de cableado se vea a simple vista:

- **No es simétrico**: si el bus estuviera al revés, se vería `1100_0001`.
- **No se parece a su complemento**: si los LEDs fueran activos a nivel bajo, se encenderían cinco en lugar de tres (`0111_1100`).

Un patrón como `1010_0101` no serviría para lo primero: leído al revés da lo mismo.

| Puerto | Dirección | Ancho | Descripción |
|--------|-----------|-------|-------------|
| `led`  | `output`  | 8 bits | Un bit por LED: `led[0]` es `LED0` |

## Tabla de LEDs

| Bit | LED  | Pin  | Valor | Estado |
|-----|------|------|-------|--------|
| `led[7]` | LED7 | P111 | 1 | encendido |
| `led[6]` | LED6 | P112 | 0 | apagado |
| `led[5]` | LED5 | P114 | 0 | apagado |
| `led[4]` | LED4 | P115 | 0 | apagado |
| `led[3]` | LED3 | P116 | 0 | apagado |
| `led[2]` | LED2 | P117 | 0 | apagado |
| `led[1]` | LED1 | P118 | 1 | encendido |
| `led[0]` | LED0 | P119 | 1 | encendido |

Los LEDs de la placa son activos a **nivel alto** (pin → 330 Ω → LED → GND), así que un `1` enciende.

## Diagrama de bloques

```mermaid
flowchart LR
    subgraph top["led_pattern"]
        vcc["VCC<br/>1'b1"]
        gnd["GND<br/>1'b0"]
    end
    vcc --> l7(["led[7]"])
    vcc --> l1(["led[1]"])
    vcc --> l0(["led[0]"])
    gnd -->|"· 5"| l62(["led[6:2]"])
```

Las formas redondeadas son los puertos del *top* (los pines de la placa); `· 5` indica un bus de 5 bits. Dentro del módulo no hay ninguna puerta: cada bit de `led` va directo a `VCC` o a `GND`, que son justo los 2 BELS del [informe de XST](#una-constante-no-gasta-lógica).

## Teoría de Verilog

El código solo usa lo visto en [00_hello](../../modules/00_hello/README.md#teoría-de-verilog) (`assign`), [02_half_adder](../../modules/02_half_adder/README.md#literales-con-tamaño) (literales con tamaño y `_`) y [03_full_adder](../../modules/03_full_adder/README.md#vectores-buses) (vectores). Lo nuevo es qué significa ese código cuando el destino es una FPGA.

### El módulo *top*: sus puertos son pines

En simulación, el nivel superior es el testbench y el diseño es una instancia más. En la FPGA, el nivel superior es el **módulo *top*** del proyecto ISE, y cada uno de sus puertos sale a un pin físico del chip. Por eso:

- El nombre del puerto es el que se usa en el UCF: `output wire [7:0] led` obliga a escribir `NET "led<0>"`…`NET "led<7>"`. Cualquier diferencia (`leds`, `LED`) hace fallar *Translate*.
- En el UCF, los bits de un bus se escriben `led<0>` (o `led[0]`, que ISE también acepta; el repositorio usa `<>`).
- Todos los puertos del *top* necesitan un `LOC`. Un puerto sin él no da error, pero ISE le asigna un pin cualquiera (`UNLOCATED` en el Pinout Report).

### Una constante no gasta lógica

`assign led = 8'b1000_0011;` no describe ninguna puerta. XST lo sintetiza así ([informe de síntesis](#qué-mirar-en-los-informes)):

```
# BELS                             : 2
#      GND                         : 1
#      VCC                         : 1
# IO Buffers                       : 8
#      OBUF                        : 8
```

Ninguna LUT: los 8 buffers de salida se conectan a `VCC` (los tres bits a 1) o a `GND` (los cinco a 0). Es el circuito más pequeño posible que todavía hace algo visible.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=led_pattern              # comprueba los 8 bits; $finish a los 10 ns
gtkwave build/led_pattern_tb.vcd
```

[led_pattern_tb.v](led_pattern_tb.v) espera 10 ns y compara `led` con el patrón **bit a bit**, para que un fallo diga qué LED está mal. Imprime `PASS` si coinciden los 8. En GTKWave, `led` vale `83` en hexadecimal durante toda la simulación; no hay nada más que ver.

## En la placa

### Restricciones

[led_pattern.ucf](led_pattern.ucf) tiene solo las 8 líneas de los LEDs, copiadas de [mimas.ucf](../mimas.ucf) con la [plantilla de la guía](../README.md#33-estructura-del-ucf-de-cada-ejemplo). También se puede generar de forma interactiva con PlanAhead ([§3.2](../README.md#32-generar-el-ucf-de-forma-interactiva-planahead)):

```
NET "led<0>" LOC = P119 | IOSTANDARD = LVCMOS33;
NET "led<1>" LOC = P118 | IOSTANDARD = LVCMOS33;
...
NET "led<7>" LOC = P111 | IOSTANDARD = LVCMOS33;
```

### Implementar

1. `xil ise` → **File → New Project** con **Name** `led_pattern` y **Location** `build/ise/`, y el dispositivo de la [§1.6 de la guía](../README.md#16-comprobar-la-instalación). ISE no acepta `01_led_pattern` como nombre porque empieza por un número.
2. **Project → Add Source** → `fpga/01_led_pattern/led_pattern.v` y `fpga/01_led_pattern/led_pattern.ucf`.
3. En **Generate Programming File → Process Properties**, marca **Create Binary Configuration File** ([§4](../README.md#4-generar-el-archivo-bin)). Viene desactivada en cada proyecto nuevo; sin ella solo se genera el `.bit`.
4. Doble clic en **Generate Programming File**. Crea `build/ise/led_pattern/led_pattern.bin`.

### Qué mirar en los informes

- **Síntesis**: 0 LUT, solo `GND`, `VCC` y 8 `OBUF` (ver arriba). Ningún aviso salvo el informativo `Xst:29`.
- **Map**: `Number of bonded IOBs: 8 out of 102`.
- **Pinout Report**: los 8 `led<i>` en su pin de la tabla, `LVCMOS33` y `LOCATED`:

```
|P111 |led<7> |IOB |IO_L66N_SCP0_0 |OUTPUT |LVCMOS33 |0 |12 |SLOW |...|LOCATED |
...
|P119 |led<0> |IOB |IO_L63P_SCP7_0 |OUTPUT |LVCMOS33 |0 |12 |SLOW |...|LOCATED |
```

`12` y `SLOW` son la corriente de salida (mA) y la velocidad de flanco por defecto; para un LED sobran.

### Programar

Con la placa conectada por USB ([§5 de la guía](../README.md#5-programar-la-placa-desde-linux-mimasconfigpy)):

```bash
python3 ~/herramientas/mimas/mimasconfig.py /dev/ttyACM0 build/ise/led_pattern/led_pattern.bin
```

### Qué se debe ver

Tres LEDs encendidos: **LED7, LED1 y LED0**. Si la serigrafía no numera los LEDs y están en fila, el patrón también dice el orden: los dos encendidos juntos son LED0 y LED1, y el que está solo en el otro extremo es LED7.

El patrón sigue ahí al desconectar y volver a conectar el USB, porque `mimasconfig.py` lo escribe en la flash.

| Lo que ves | Causa probable |
|------------|----------------|
| Tres LEDs: dos juntos en un extremo y uno solo en el otro | Correcto |
| Cinco LEDs encendidos y tres apagados | Polaridad invertida: los LEDs serían activos a nivel bajo. No debería pasar en esta placa (esquemático, hoja 4/5) |
| Otro patrón | Algún `LOC` no coincide con la placa: revisa el Pinout Report contra la tabla de LEDs |
| Ningún cambio respecto a lo que había | El `.bin` no se escribió: revisa la salida de `mimasconfig.py` |
