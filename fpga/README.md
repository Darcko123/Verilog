# Guía FPGA — Numato Mimas Spartan 6

Esta carpeta lleva a una placa real los módulos que en [`modules/`](../modules/) solo se simulan. La placa es la **Numato Lab Mimas Spartan 6** original (Xilinx Spartan-6 XC6SLX9, encapsulado TQG144). No es la Mimas V2 ni la Mimas A7, que tienen otro encapsulado, otros pines y, en el caso de la A7, otra herramienta.

> **Estado:** guía en construcción. Cubre la instalación de las herramientas, el flujo de síntesis e implementación, las restricciones de pines y la programación de la placa. Los ejemplos se añaden tema a tema.
>
> Los testbenches de `fpga/*/` pasan por el mismo `make test` (y la misma CI) que los de `modules/`, y `make sim M=<modulo>` los encuentra en las dos carpetas.

## Ejemplos

| # | Ejemplo | Qué enseña | Reutiliza |
|---|---------|------------|-----------|
| 01 | [led_pattern](01_led_pattern/) | Primer UCF: un patrón fijo en los 8 LEDs | — |
| 02 | [full_adder_top](02_full_adder_top/) | Primeras entradas: pulsadores activos a nivel bajo, `PULLUP`, *wrapper* de placa | [`full_adder`](../modules/03_full_adder/) |
| 03 | [blinky](03_blinky/) | Reloj de 100 MHz, `PERIOD` y Timing Report, `parameter`, pulso de habilitación en lugar de un reloj derivado | — |
| 04 | [program_counter_top](04_program_counter_top/) | Un módulo de `modules/` con reloj lento: `tick_generator` como habilitación, valor de arranque de un registro sin reset | [`program_counter`](../modules/09_program_counter/), `tick_generator` de 03 |
| 05 | [button_counter](05_button_counter/) | Pulsadores con reloj: sincronizador, antirrebote, detección de flanco; crudo frente a filtrado en la misma placa | [`program_counter`](../modules/09_program_counter/) |
| 06 | [seg7_digits](06_seg7_digits/) | Primer periférico externo (display de 7 segmentos en la cabecera P1): `case` como tabla de verdad, `default` contra el latch, cableado y resistencias | `tick_generator` de 03 |

Todos los pines de la placa están en [mimas.ucf](mimas.ucf), comentados con su fuente; cada ejemplo copia de ahí solo los que usa (§3).

## La placa

Datos sacados del esquemático oficial de Numato ([MimasSpartan6ModuleSch.pdf](https://blog.numato.com/wp-content/uploads/2016/08/MimasSpartan6ModuleSch.pdf), KiCad, 3 dic 2013, hojas 4/5 y 5/5) y de su [página de documentación](https://docs.numato.com/docs/mimas-spartan-6-fpga-development-board/).

| Elemento | Valor | Nota |
|----------|-------|------|
| FPGA | `XC6SLX9-2TQG144C` | Familia Spartan6, encapsulado TQG144, *speed grade* -2 |
| Reloj | 100 MHz en **P126** (`IO_L36N_GCLK14_0`) | Pin de reloj global; periodo de 10 ns |
| LEDs | 8: `LED0..7` = P119, P118, P117, P116, P115, P114, P112, P111 | Activos a **nivel alto** (pin → 330 Ω → LED → GND) |
| Pulsadores | 4 táctiles: `SW0..3` = P124, P123, P121, P120 | Cierran a GND (pulsado = `0`). **Sin pull-up en placa**: hay que añadir `PULLUP` en el UCF |
| Tensión de E/S | Bancos 0, 1 y 3 a `VCCIO`, elegible con el puente de soldadura `GS2`: 1-2 = 3.3 V, 2-3 = 2.5 V | LEDs, pulsadores y reloj están en el banco 0. Con 3.3 V se usa `IOSTANDARD = LVCMOS33` |
| Flash | SPI M25P16 (16 Mb) | La FPGA arranca de ella al encender |
| Programación | USB (microcontrolador PIC18F14K50, aparece como `/dev/ttyACM0`) | Solo acepta archivos **`.bin`** |
| JTAG | Conector de 6 pines (`TCK`, `TDI`, `TDO`, `TMS`) | Necesita un cable de Xilinx; esta guía no lo usa |
| Alimentación | +5 V del USB por defecto | Reguladores a 3.3 V y 1.2 V en placa |

> ⚠️ **Antes del primer UCF**, mira en tu placa que el puente `GS2` esté en la posición 1-2 (3.3 V). Si está en 2-3, el banco 0 funciona a 2.5 V, hay que usar `LVCMOS25`, y el oscilador (alimentado a 3.3 V) entraría por encima de la tensión del banco.

## 1. Instalar ISE 14.7 en Ubuntu 24.04

La familia Spartan-6 solo la soporta **ISE 14.7**, la última versión de ISE (2013). Vivado empieza en la serie 7 y no sirve para esta placa. La edición gratuita **ISE WebPACK** cubre el XC6SLX9.

ISE 14.7 no está soportado oficialmente en ningún Ubuntu moderno, pero funciona de forma nativa con los ajustes de esta sección. Si algo falla sin remedio, la alternativa es la edición "ISE 14.7 para Windows 10" de AMD, que es una máquina virtual.

### 1.1 Descargar

1. Entra en el [centro de descargas de AMD](https://www.xilinx.com/support/download/index.html/content/xilinx/en/downloadNav/vivado-design-tools/archive-ise.html), sección **ISE Archive → 14.7**.
2. Descarga **Full Installer for Linux (TAR/GZIP)**: `Xilinx_ISE_DS_Lin_14.7_1015_1.tar`, unos 6 GB.
3. AMD pide iniciar sesión con una cuenta (gratuita) y rellenar un formulario de control de exportación.

### 1.2 Dependencias

ISE necesita las bibliotecas antiguas `libncurses5` y `libtinfo5`, que Ubuntu 24.04 ya no trae en sus repositorios. Comprueba si están:

```bash
dpkg -l libncurses5 libtinfo5 libxft2 libxtst6 libxi6 libsm6
```

Si falta alguna de las dos primeras, hay que instalarlas a mano desde los paquetes `.deb` de Ubuntu 22.04.

### 1.3 Instalar en tu carpeta personal (sin `sudo`)

Instalar en `~/Xilinx` en lugar de `/opt/Xilinx` evita ejecutar el instalador como root:

```bash
mkdir -p ~/instaladores && cd ~/instaladores
tar xf ~/Descargas/Xilinx_ISE_DS_Lin_14.7_1015_1.tar
cd Xilinx_ISE_DS_Lin_14.7_1015_1
./xsetup
```

En el asistente:

- **Edición**: *ISE WebPACK*.
- **Installation Options**: desmarca **Install Cable Drivers**. Necesita root, suele colgar el instalador en sistemas modernos y solo sirve para cables JTAG, que esta guía no usa.
- **Carpeta de destino**: `/home/<usuario>/Xilinx`.

### 1.4 Abrir ISE sin estropear el resto del sistema

ISE se configura con `settings64.sh`, que antepone sus propias bibliotecas a `PATH` y `LD_LIBRARY_PATH`. **No lo cargues en `~/.bashrc` ni en `~/.zshrc`**: rompería otros programas, incluidas herramientas de este repositorio. Es mejor cargarlo en un proceso aparte cada vez. Añade esta función a `~/.bashrc` o a `~/.zshrc`, según tu shell:

```bash
# Ejecuta una herramienta de ISE 14.7: xil ise, xil xlcm…
# settings64.sh es de bash, así que se carga en un bash aparte y no toca esta shell
xil() {
  # La licencia de ISE (FlexLM) solo lee la MAC de una interfaz llamada eth0
  if ! ip link show eth0 >/dev/null 2>&1; then
    sudo ip link add eth0 type dummy &&
    sudo ip link set eth0 address "$(cat /sys/class/net/wlp1s0/address)" &&
    sudo ip link set eth0 up
  fi
  bash -c 'source ~/Xilinx/14.7/ISE_DS/settings64.sh ~/Xilinx/14.7/ISE_DS >/dev/null && exec "$@"' xil "$@"
}
```

Dos detalles de la última línea:

- Se usa `bash -c` porque `settings64.sh` es un script de bash y, cargado desde zsh, falla.
- La ruta se le pasa como argumento porque, si no, el script toma como carpeta de instalación el primer argumento que reciba `xil` (por ejemplo, `ise`).

Cambia `wlp1s0` por una interfaz física de tu equipo. Puedes verlas con `ip -br link`; conviene una integrada, no un adaptador USB. La interfaz `eth0` ficticia desaparece al reiniciar, y la función la vuelve a crear (pide la contraseña de `sudo`) la primera vez que abres ISE.

Para abrir ISE: `xil ise`.

### 1.5 Licencia WebPACK y el problema de `eth0`

ISE comprueba la licencia con FlexLM, que identifica el equipo (*host ID*) por la MAC de la interfaz **`eth0`**. Ubuntu moderno no usa ese nombre (las interfaces se llaman `enp…`, `wlp…`), así que sin el apaño el *host ID* sale como `000000000000` y la licencia no valida. El problema y la solución de renombrar la interfaz están descritos en los [foros de soporte de AMD](https://adaptivesupport.amd.com/s/question/0D52E00006hpLoqSAE/re-licensing-vlm-indentify-the-hostid-as-000000000000-and-lmutil-indentify-it-correctly?language=en_US). La función `xil` usa una interfaz ficticia, que hace lo mismo sin tocar la configuración de red.

1. Abre el gestor de licencias: `xil xlcm`.
2. Comprueba que en *Manage Licenses* el *Host ID* muestre la MAC elegida y no ceros.
3. Pulsa **Get Free Vivado/ISE WebPACK License**. Se abre la web de licencias de AMD. Si devuelve *Internal Server Error* (el enlace del botón ya no funciona), abre a mano <https://www.xilinx.com/getlicense> e inicia sesión con tu cuenta de AMD.
4. En **Create New Licenses → Certificate Based Licenses**, marca **ISE Embedded Edition License** (*Certificate – No Charge*). El portal ya no ofrece "ISE WebPACK License", pero la Embedded Edition es gratuita y cubre todo lo de WebPACK. No vale ninguna licencia de Vivado, tampoco *Vivado HL WebPACK 2015 and Earlier*. Pulsa **Generate Node-Locked License**, añade un *Host ID* de tipo **Ethernet MAC** con la MAC de `eth0` (sin `:`) y descarga `Xilinx.lic` desde **Manage Licenses** o desde el correo.
5. En `xlcm`, **Manage Licenses → Load License** y elige `Xilinx.lic`. Se copia a `~/.Xilinx/`.

La licencia queda ligada a esa MAC. Si cambias de interfaz en la función `xil`, hay que generar otra.

### 1.6 Comprobar la instalación

`xil ise` → **File → New Project**. Como **Name** pon el nombre del módulo *top* (`led_pattern`, no `01_led_pattern`: ISE no acepta nombres que empiecen por un número) y como **Location** la carpeta `build/ise/` del repositorio. ISE crea el proyecto en `build/ise/<top>/`, que ya está ignorada por git. Añade las fuentes por referencia, sin copiarlas. Usa esta configuración:

| Campo | Valor |
|-------|-------|
| Family | Spartan6 |
| Device | XC6SLX9 |
| Package | TQG144 |
| Speed | -2 |
| Synthesis Tool | XST (VHDL/Verilog) |
| Preferred Language | Verilog |

La simulación se sigue haciendo con Icarus (`make test`); el simulador de ISE (ISim) no se usa.

La instalación está bien si el proyecto se crea con ese dispositivo y **Synthesize – XST** termina sin errores de licencia.

## 2. Del Verilog al bitstream: el flujo de ISE

Lo que en simulación es un solo paso (`iverilog` + `vvp`) en una FPGA son cuatro. ISE los muestra en la ventana *Processes* con el módulo *top* seleccionado; con doble clic en el último se ejecutan también los anteriores.

| Paso en ISE | Herramienta | Entrada → salida | Qué hace |
|-------------|-------------|------------------|----------|
| **Synthesize – XST** | `xst` | `.v` → `.ngc` | Traduce el Verilog a primitivas genéricas de Xilinx (LUT, flip-flops, buffers de E/S) |
| **Implement Design → Translate** | `ngdbuild` | `.ngc` + `.ucf` → `.ngd` | Une la netlist con las restricciones (pines, reloj) |
| **Implement Design → Map** | `map` | `.ngd` → `.ncd` | Encaja las primitivas en los recursos reales del XC6SLX9 (*slices*, IOB) |
| **Implement Design → Place & Route** | `par` | `.ncd` → `.ncd` | Coloca cada *slice* en un sitio concreto del chip y tiende las conexiones |
| **Generate Programming File** | `bitgen` | `.ncd` → `.bit` / `.bin` | Genera el archivo de configuración (§4) |

### 2.1 Primer recorrido: `full_adder` sin UCF

El primer diseño que se pasa por el flujo es [`modules/03_full_adder/full_adder.v`](../modules/03_full_adder/full_adder.v), tal cual, sin código nuevo:

1. `xil ise` → **File → New Project** en `build/ise/full_adder/`, con el dispositivo de la §1.6.
2. **Project → Add Source** → `modules/03_full_adder/full_adder.v`. No uses *Add Copy of Source*: así el proyecto apunta al archivo del repositorio y no a una copia.
3. Con `full_adder` seleccionado (icono de *top*), doble clic en **Implement Design**.

Al terminar, **Design Summary** (pestaña que se abre sola, o **Project → Design Summary/Reports**) da acceso a todos los informes.

### 2.2 Qué mirar en cada informe

**Informe de síntesis (XST, `full_adder.syr`)** — sección *Primitive and Black Box Usage*:

```
# BELS                             : 2
#      LUT3                        : 2
# IO Buffers                       : 5
#      IBUF                        : 3
#      OBUF                        : 2
```

Una `LUT3` (tabla de verdad de 3 entradas) por cada salida: `s` y `cout` dependen de las mismas `a`, `b`, `cin`. Las puertas XOR/AND/OR del código desaparecen; una FPGA no tiene puertas, tiene tablas. Los 5 buffers son los 5 puertos del módulo, que salen a pines.

**Informe de Map (`full_adder_map.mrp`)** — *Slice Logic Utilization*:

```
Number of Slice LUTs:                          1 out of   5,720    1%
  Number using O5 and O6:                      1
Number of bonded IOBs:                         5 out of     102    4%
```

Map ha metido las dos `LUT3` en **una sola LUT6**: cada LUT del Spartan-6 tiene dos salidas (`O5` y `O6`) y puede calcular dos funciones si comparten como mucho 5 entradas. Por eso XST cuenta 2 y Map cuenta 1.

**Avisos que Icarus no da.** Icarus simula cualquier Verilog válido; XST además avisa de lo que no conviene construir en hardware. Busca en el informe de síntesis (pestaña *Warnings* de la consola) sobre todo este:

```
WARNING:Xst:737 - Found 1-bit latch for signal <q>. Latches may be generated
from incomplete case or if statements.
```

Sale cuando un `always @(*)` no asigna la señal en todas las ramas (un `if` sin `else`, un `case` sin `default`). En simulación funciona; en la FPGA es un *latch* sensible a nivel, con problemas de temporización. `full_adder` usa solo `assign` y no da ningún aviso de este tipo. El único aviso que aparece, `WARNING:Xst:29 - Optimization Effort not specified`, es informativo y se puede ignorar.

**Esquema RTL** — **Synthesize – XST → View RTL Schematic** dibuja el circuito tal como lo entendió XST (puertas y bloques), y **View Technology Schematic** lo dibuja con las LUT reales. Es la forma rápida de comprobar que XST ha entendido lo mismo que el diagrama del README del módulo.

**Pad Report (`full_adder_pad.txt`, en *Design Summary → Pinout Report*)**:

```
P45|a|IOB|IO_L49N_D4_2|INPUT|LVCMOS25*|...|UNLOCATED|...
P48|cout|IOB|IO_L48P_D7_2|OUTPUT|LVCMOS25*|...|UNLOCATED|...
```

`UNLOCATED` significa que el pin lo ha elegido ISE (aquí, pines del banco 2 que en la placa no van a ningún LED ni pulsador) y `LVCMOS25*` que el estándar de E/S es el de por defecto, no el de la placa. Esto es lo que corrige el UCF (§3). **Este bitstream se puede generar, pero no se carga en la placa.**

## 3. Restricciones de pines: el UCF

El **UCF** (*User Constraints File*) le dice a ISE a qué pin físico va cada puerto del módulo *top* y con qué estándar eléctrico. Una línea de [mimas.ucf](mimas.ucf):

```
NET "led<0>" LOC = P119 | IOSTANDARD = LVCMOS33;
```

| Parte | Significado |
|-------|-------------|
| `NET "led<0>"` | La red: un puerto del módulo *top*. ISE acepta los bits de un bus con `<>` o con `[]` (`led<0>` y `led[0]` son lo mismo). Este repositorio usa `<>` porque es como aparecen en los informes de ISE; PlanAhead escribe `[]` (§3.2) |
| `LOC = P119` | Pin del encapsulado TQG144 (`P` + número de pata) |
| `IOSTANDARD = LVCMOS33` | Niveles eléctricos: CMOS a 3.3 V, la tensión del banco 0 con `GS2` en 1-2 |
| `PULLUP` | Activa la resistencia de *pull-up* interna del pin (los pulsadores la necesitan) |
| `\|` y `;` | `\|` separa varias restricciones de la misma red; `;` termina la línea. `#` empieza un comentario |

[mimas.ucf](mimas.ucf) tiene los 13 pines comprobados de la placa (reloj, 8 LEDs, 4 pulsadores), cada uno con el documento y la hoja de donde sale. **Ningún ejemplo lo usa directamente**: si el UCF nombra una red que el diseño no tiene, *Translate* se para con un error por cada línea:

```
ERROR:ConstraintSystem:59 - Constraint <NET "clk" LOC = P126 |>
   [.../fpga/mimas.ucf(19)]: NET "clk" not found.
```

Por eso cada ejemplo lleva su propio `.ucf` con solo las líneas que usa, copiadas de `mimas.ucf`.

### 3.1 Añadir el UCF al proyecto y comprobarlo

1. **Project → Add Source** → el `.ucf` del ejemplo. ISE lo asocia al módulo *top*.
2. Ejecuta **Implement Design**. Si un nombre del UCF no coincide con un puerto (por ejemplo, `leds<0>` en lugar de `led<0>`), falla en *Translate* con el error de arriba.
3. Abre **Design Summary → Pinout Report** y comprueba, para cada puerto:
   - **Pin Number**: el de la tabla de [La placa](#la-placa).
   - **IO Standard**: `LVCMOS33`, sin el `*` que marca un valor por defecto.
   - **Constraint**: `LOCATED`. Si sale `UNLOCATED`, ese puerto no tiene `LOC` y ISE le ha elegido un pin cualquiera: no cargues ese `.bin`.

### 3.2 Generar el UCF de forma interactiva: PlanAhead

ISE 14.7 trae **PlanAhead**, que tiene una vista de asignación de pines (*I/O Planning*) parecida a la de STM32CubeMX: un dibujo del encapsulado con los bancos, una tabla con los puertos del diseño y columnas para elegir el pin y el estándar de E/S. Al guardar, escribe el UCF.

**La diferencia con CubeMX** es que PlanAhead no sabe nada de la placa: conoce el chip (XC6SLX9 en TQG144), pero no que P119 va a un LED o que P124 es un pulsador. CubeMX trae una definición de cada placa de ST; para la Mimas no existe nada equivalente en ISE. Los números de pin hay que sacarlos igualmente del esquemático, es decir, de la tabla de [La placa](#la-placa) o de [mimas.ucf](mimas.ucf).

Lo que sí aporta frente a escribir el UCF a mano:

- Solo ofrece los puertos que existen en el diseño, así que no hay errores de nombre.
- Comprueba las reglas eléctricas al asignar: avisa si dos puertos van al mismo pin, si se mezclan estándares incompatibles en un banco, etc.
- Marca qué pines son de reloj global (`GCLK`), útil para la entrada de reloj de los ejemplos con reloj.

**Cómo abrirlo desde ISE:**

1. Con el proyecto abierto y el módulo *top* seleccionado, en *Processes* despliega **User Constraints** y haz doble clic en **I/O Pin Planning (PlanAhead) - Pre-Synthesis**. Si el proyecto no tiene UCF, ISE ofrece crear uno y añadirlo.
2. En PlanAhead, abre la pestaña **I/O Ports**. Por cada puerto, rellena la columna **Site** (el pin, p. ej. `P119`) y **I/O Std** (`LVCMOS33`). Para un pulsador, pon **Pull Type** = `PULLUP`.
3. **File → Save Constraints** (Ctrl+S) y cierra PlanAhead. ISE vuelve a ejecutar *Implement Design* con el UCF nuevo.
4. Comprueba el Pinout Report igual que en la §3.1.

**Qué escribe.** Probado con PlanAhead 14.7 por Tcl sobre `led_pattern`, al guardar deja una restricción por línea y los buses con corchetes:

```
NET "led[0]" LOC = P119;
NET "led[0]" IOSTANDARD = LVCMOS33;
```

Si el UCF ya existía, lo **reescribe** con ese formato: conserva los comentarios del principio del archivo, pero cambia `led<0>` por `led[0]` y separa `LOC | IOSTANDARD` en dos líneas. ISE lo acepta igual; solo cambia el aspecto.

**Qué se usa en este repositorio:** los UCF de los ejemplos se escriben copiando de `mimas.ucf`, que ya tiene los pines comprobados, cada uno con su fuente. Es más rápido que asignarlos uno a uno y no pierde los comentarios. PlanAhead es útil para explorar el encapsulado o para conectar algo nuevo a las cabeceras P1/P2 de la placa. En ese caso, una vez comprobado el pin, se añade a `mimas.ucf` con su fuente.

> La vista gráfica de PlanAhead no se ha probado aún en este equipo. Lo comprobado es que arranca (`xil planAhead`, versión 14.7) y que, manejado por Tcl, lee y escribe el UCF como se describe arriba.

### 3.3 Estructura del UCF de cada ejemplo

Se haga a mano o con PlanAhead, el `.ucf` de un ejemplo sigue esta plantilla:

```
# <ejemplo>: qué usa (p. ej. "4 pulsadores y 5 LEDs"). Líneas copiadas de ../mimas.ucf (ahí están las fuentes).
# Banco 0 a 3.3 V (puente GS2 en 1-2): LVCMOS33.

# Reloj (solo si el diseño tiene clk)
NET "clk" LOC = P126 | IOSTANDARD = LVCMOS33;
NET "clk" TNM_NET = "clk";
TIMESPEC "TS_clk" = PERIOD "clk" 10 ns HIGH 50%;

# Entradas: pulsadores (activos a nivel bajo, PULLUP obligatorio)
NET "sw<0>" LOC = P124 | IOSTANDARD = LVCMOS33 | PULLUP;

# Salidas: LEDs (activos a nivel alto)
NET "led<0>" LOC = P119 | IOSTANDARD = LVCMOS33;
```

Reglas:

1. **Una línea por cada bit** de cada puerto del módulo *top*, ni más ni menos. Si sobra una, *Translate* falla (`NET ... not found`). Si falta una, el puerto sale `UNLOCATED`.
2. **Los nombres son los de los puertos del *top***: si el *top* llama `btn` a un pulsador, el UCF dice `NET "btn<0>"`, aunque `mimas.ucf` lo llame `sw<0>`. Se copia el pin y se cambia el nombre.
3. **Siempre `IOSTANDARD = LVCMOS33`** en esta placa (banco 0 a 3.3 V), y **`PULLUP` en todo pulsador**.
4. **El reloj lleva siempre su `PERIOD`**: sin él, ISE no comprueba la temporización.

## 4. Generar el archivo `.bin`

La herramienta de la placa solo acepta el bitstream en binario:

1. En la ventana *Processes*, clic derecho en **Generate Programming File → Process Properties**.
2. En **General Options**, marca **Create Binary Configuration File** (equivale a `bitgen -g Binary:yes`).
3. Ejecuta **Generate Programming File**. El archivo `<top>.bin` aparece en la carpeta del proyecto, junto al `.bit`.

La opción es **por proyecto** y viene desactivada: hay que marcarla en cada proyecto nuevo. Si solo aparece el `.bit`, abre `<top>.ut` en la carpeta del proyecto (las opciones con las que se ejecutó `bitgen`): si dice `-g Binary:no`, marca la opción y vuelve a ejecutar **Generate Programming File**. ISE solo repite ese paso, no la síntesis ni la implementación.

Sin UCF, ISE asigna los pines a su criterio: **no cargues en la placa un `.bin` generado sin las restricciones de pines.**

## 5. Programar la placa desde Linux: `mimasconfig.py`

La aplicación gráfica de Numato ("Mimas configuration application") es para Windows. En Linux se usa el script oficial de Numato **`mimasconfig.py`** (Python 3, GPL), publicado en el repositorio [numato/samplecode](https://github.com/numato/samplecode/blob/master/FPGA/Mimas/tools/configuration/python/mimasconfig.py) para esta misma placa.

### Descarga

Se fija al último commit que lo modificó (`64637fb`, enero de 2016), para que no cambie sin avisar:

```bash
mkdir -p ~/herramientas/mimas && cd ~/herramientas/mimas
curl -LO https://raw.githubusercontent.com/numato/samplecode/64637fb21bdbe5fc8d07061e84a23f1ed389cf16/FPGA/Mimas/tools/configuration/python/mimasconfig.py
```

### Requisitos

- **Python 3** y **pySerial**: `sudo apt install python3-serial`.
- **Permiso sobre el puerto**: tu usuario debe estar en el grupo `dialout`. Compruébalo con `groups`; si no aparece, ejecuta `sudo usermod -aG dialout $USER` y vuelve a iniciar sesión.

### Uso

```bash
python3 ~/herramientas/mimas/mimasconfig.py /dev/ttyACM0 build/ise/led_pattern/led_pattern.bin
```

Para saber en qué puerto ha aparecido la placa, ejecuta `ls /dev/ttyACM*` antes y después de conectarla.

> En la cabecera del script, los ejemplos de Windows y Ubuntu están intercambiados. El correcto para Linux es el de arriba, con `/dev/ttyACM0`.

### Qué hace

1. Mantiene la FPGA en reset (`PROG_B` a nivel bajo).
2. Lee el identificador de la flash y **aborta si no es una M25P16**.
3. Borra los sectores necesarios, escribe el `.bin` página a página y lo **verifica** leyéndolo de vuelta.
4. Suelta `PROG_B`: la FPGA arranca desde la flash con el diseño nuevo.

Como el diseño queda en la flash, **sigue en la placa al desconectarla y volverla a conectar**.

### Si falla

- **`Permission denied` en `/dev/ttyACM0`**: falta el grupo `dialout` (ver *Requisitos*).
- **`Unable to read SPI Flash ID`** o comunicación errática nada más conectar la placa: ModemManager sondea los dispositivos `ttyACM` como si fueran módems. Prueba a pararlo mientras programas, con `sudo systemctl stop ModemManager`.
- Numato lo probó en Ubuntu 14.04 con Python 3.4 y pySerial 2.7. Esta guía lo ha usado en Ubuntu 24.04 para cargar [01_led_pattern](01_led_pattern/) en la placa, sin cambios en el script.

## Referencias

- Numato Lab, [*Mimas – Spartan 6 FPGA Development Board*](https://docs.numato.com/docs/mimas-spartan-6-fpga-development-board/) (documentación, 2016).
- Numato Lab, [esquemático de la Mimas Spartan 6](https://blog.numato.com/wp-content/uploads/2016/08/MimasSpartan6ModuleSch.pdf) (KiCad, 2013, licencia CC BY-SA).
- Numato Lab, [`mimasconfig.py`](https://github.com/numato/samplecode/blob/master/FPGA/Mimas/tools/configuration/python/mimasconfig.py), repositorio `numato/samplecode` (GPL).
- AMD, [descargas de ISE (archivo)](https://www.xilinx.com/support/download/index.html/content/xilinx/en/downloadNav/vivado-design-tools/archive-ise.html).
- AMD Adaptive Support, [*VLM identifies the HostID as "000000000000"*](https://adaptivesupport.amd.com/s/question/0D52E00006hpLoqSAE/re-licensing-vlm-indentify-the-hostid-as-000000000000-and-lmutil-indentify-it-correctly?language=en_US) (problema de `eth0`).
