# Verilog: diseño digital paso a paso

[![Simulate](https://github.com/Darcko123/Verilog/actions/workflows/simulate.yml/badge.svg)](https://github.com/Darcko123/Verilog/actions/workflows/simulate.yml)

Repositorio educativo de diseño digital con Verilog. Recorre, en nueve pasos, el camino que va de **una puerta NAND** a **un sumador de prefijos Brent-Kung**, **una ALU** y **un contador de programa**: los bloques básicos de la ruta de datos de un procesador.

Está pensado para quien empieza con Verilog o con el diseño digital y quiere aprender las dos cosas a la vez. Cada módulo viene con:

- el diseño (`<modulo>.v`) y un **testbench que se autoverifica** (`<modulo>_tb.v`): imprime `PASS` o `FAIL: <n> errores`, y la CI lo ejecuta en cada push;
- un `README.md` con el **concepto**, la **tabla de verdad**, las **ecuaciones** sacadas del código real, un **diagrama de bloques**, una sección de **teoría de Verilog** que presenta la sintaxis nueva de ese paso y una guía de **qué observar en las formas de onda**, con su captura de GTKWave.

Al terminar sabrás leer y escribir módulos combinacionales y secuenciales, escribir testbenches exhaustivos, simular con Icarus Verilog e interpretar un VCD en GTKWave, y entenderás por qué un sumador de prefijos es más rápido que uno de propagación de acarreo.

## Orden sugerido de estudio

NAND → halfAdder → fullAdder → PG_Logic/Blackcell/Graycell → BrentKung4 → BrentKung8 → ALU → Comparador → ProgramCounter

| Paso | Carpeta | Qué se aprende del diseño | Qué se aprende de Verilog |
|------|---------|---------------------------|---------------------------|
| 0 | [00_hello](modules/00_hello/) | Comprobar que el entorno funciona | Estructura de un módulo y de un testbench, `assign`, `$display`, VCD |
| 1 | [01_nand_gate](modules/01_nand_gate/) | Puerta NAND | Puertos ANSI, operadores bit a bit, bucles `for` en el testbench |
| 2 | [02_half_adder](modules/02_half_adder/) | Semisumador | Asignaciones concurrentes, concatenación `{ }`, ancho de las expresiones |
| 3 | [03_full_adder](modules/03_full_adder/) | Sumador completo y sumador de propagación de acarreo | Vectores, señales internas, instanciación de módulos propios |
| 4 | [04_prefix_cells](modules/04_prefix_cells/) | Generar/propagar y celdas de prefijo (PG, negra, gris, buffers) | Conexión de puertos por nombre |
| 5 | [05_brent_kung_4bit](modules/05_brent_kung_4bit/) | Árbol de prefijos Brent-Kung de 4 bits | Buses internos, valor `z`, inspección de señales internas |
| 6 | [06_brent_kung_8bit](modules/06_brent_kung_8bit/) | Brent-Kung de 8 bits | `generate`, pruebas exhaustivas grandes, tamaño del VCD |
| 7 | [07_alu](modules/07_alu/) | ALU de 8 bits: suma, resta en complemento a dos, XOR y AND | `always @(*)`, `? :`, `case`, latches, `task` |
| 8 | [08_magnitude_comparator_4bit](modules/08_magnitude_comparator_4bit/) | Comparador de magnitud | Operadores relacionales y de reducción |
| 9 | [09_program_counter](modules/09_program_counter/) | Contador de programa (primer circuito secuencial) | `always @(posedge clk)`, `<=`, reset, reloj en el testbench |

El paso 0 no forma parte del orden de estudio: sirve para comprobar la instalación antes de empezar.

## Dependencias entre módulos

Cada flecha es una **instanciación real** del código (`A --> B`: `A` instancia a `B`), obtenida con `iverilog -M` sobre cada testbench:

```mermaid
graph TD
    subgraph s00["00_hello"]
        hello
    end
    subgraph s01["01_nand_gate"]
        nand_gate
    end
    subgraph s02["02_half_adder"]
        half_adder
    end
    subgraph s03["03_full_adder"]
        ripple_carry_adder --> full_adder
    end
    subgraph s04["04_prefix_cells"]
        pg_logic
        black_cell
        gray_cell
        buffer_1in
        buffer_2in
    end
    subgraph s05["05_brent_kung_4bit"]
        brent_kung_4bit
    end
    subgraph s06["06_brent_kung_8bit"]
        brent_kung_8bit
    end
    subgraph s07["07_alu"]
        alu
    end
    subgraph s08["08_magnitude_comparator_4bit"]
        magnitude_comparator_4bit
    end
    subgraph s09["09_program_counter"]
        program_counter
    end
    brent_kung_4bit --> pg_logic
    brent_kung_4bit --> black_cell
    brent_kung_4bit --> gray_cell
    brent_kung_4bit --> buffer_1in
    brent_kung_4bit --> buffer_2in
    brent_kung_8bit --> pg_logic
    brent_kung_8bit --> black_cell
    brent_kung_8bit --> gray_cell
    brent_kung_8bit --> buffer_1in
    brent_kung_8bit --> buffer_2in
    alu --> brent_kung_8bit
```

Los módulos sin flechas no instancian a ningún otro. `full_adder` escribe sus ecuaciones directamente, sin instanciar `half_adder`, y `brent_kung_8bit` construye su propio árbol, sin instanciar `brent_kung_4bit`.

## Módulos

| Módulo | Concepto teórico | Comando para simular |
|--------|------------------|----------------------|
| [hello](modules/00_hello/) | Un cable: la salida copia la entrada | `make sim M=hello` |
| [nand_gate](modules/01_nand_gate/) | Puerta NAND, `z = ~(a & b)` | `make sim M=nand_gate` |
| [half_adder](modules/02_half_adder/) | Semisumador: `s = a ⊕ b`, `c = a · b` | `make sim M=half_adder` |
| [full_adder](modules/03_full_adder/) | Sumador completo de 1 bit con acarreo de entrada | `make sim M=full_adder` |
| [ripple_carry_adder](modules/03_full_adder/) | Sumador de 4 bits con propagación de acarreo | `make sim M=ripple_carry_adder` |
| [pg_logic](modules/04_prefix_cells/) | Señales de generar (`G = A·B`) y propagar (`P = A ⊕ B`) | `make sim M=pg_logic` |
| [black_cell](modules/04_prefix_cells/) | Celda de prefijo negra: `G` y `P` del grupo unido | `make sim M=black_cell` |
| [gray_cell](modules/04_prefix_cells/) | Celda de prefijo gris: solo `G` (grupo que llega al bit 0) | `make sim M=gray_cell` |
| [buffer_1in](modules/04_prefix_cells/) | Buffer de una señal del árbol de prefijos | `make sim M=buffer_1in` |
| [buffer_2in](modules/04_prefix_cells/) | Buffer de dos señales (`G` y `P`) | `make sim M=buffer_2in` |
| [brent_kung_4bit](modules/05_brent_kung_4bit/) | Sumador de prefijos Brent-Kung de 4 bits | `make sim M=brent_kung_4bit` |
| [brent_kung_8bit](modules/06_brent_kung_8bit/) | Sumador de prefijos Brent-Kung de 8 bits | `make sim M=brent_kung_8bit` |
| [alu](modules/07_alu/) | ALU de 8 bits: suma, resta (complemento a dos), XOR y AND | `make sim M=alu` |
| [magnitude_comparator_4bit](modules/08_magnitude_comparator_4bit/) | Comparación de magnitud: `A < B`, `A = B`, `A > B` | `make sim M=magnitude_comparator_4bit` |
| [program_counter](modules/09_program_counter/) | Registro de 8 bits con carga, incremento y retención | `make sim M=program_counter` |

Cada comando compila el testbench con sus dependencias, lo ejecuta, imprime `PASS` y genera `build/<modulo>_tb.vcd`. Para verlo: `gtkwave build/<modulo>_tb.vcd`.

## En la placa: FPGA

La carpeta [fpga/](fpga/) lleva estos módulos a una placa real, la **Numato Lab Mimas Spartan 6** (Xilinx XC6SLX9): instalación de ISE, flujo de síntesis e implementación, restricciones de pines (UCF) y ejemplos tema a tema, desde un patrón fijo en los LEDs hasta un contador con pulsadores y antirrebote y un display de 7 segmentos. Sus testbenches pasan por el mismo `make test`. Empieza por la [guía FPGA](fpga/README.md).

## Requisitos

- [Icarus Verilog](https://steveicarus.github.io/iverilog/): proporciona `iverilog` (compilador) y `vvp` (simulador).
- [GTKWave](https://gtkwave.sourceforge.net/): visor de archivos `.vcd`.
- `make`.

Instalación:

```sh
# Linux (Debian/Ubuntu)
sudo apt update
sudo apt install iverilog gtkwave make

# macOS (Homebrew)
brew install icarus-verilog gtkwave

# Windows: usar WSL2 con Ubuntu e instalar como en Linux (GTKWave necesita WSLg),
# o instalar los ejecutables nativos desde los sitios oficiales.
```

Para comprobar la instalación:

```sh
iverilog -V
make sim M=hello    # debe imprimir PASS
```

## Uso rápido

Desde la raíz del repositorio:

| Comando | Qué hace |
|---------|----------|
| `make test` | Compila y ejecuta todos los testbenches de `modules/`. Muestra `PASS` o `FAIL` por cada uno y termina con error si alguno falla. |
| `make test VCD=1` | Igual que `make test`, pero además genera un `.vcd` por testbench en `build/`. |
| `make sim M=<modulo>` | Compila y simula un solo testbench con VCD. Ejemplo: `make sim M=nand_gate`. |
| `make clean` | Borra `build/`. |

El valor de `M` es el nombre del módulo sin el sufijo `_tb` (primera columna de la tabla de [Módulos](#módulos)).

Flujo habitual:

```sh
make test                       # comprobación rápida de todo
make sim M=nand_gate            # genera build/nand_gate_tb.vcd
gtkwave build/nand_gate_tb.vcd  # abre las formas de onda
```

En GTKWave, abre la rama `nand_gate_tb` y arrastra las señales que quieras inspeccionar al panel de ondas. Los VCD se generan solo cuando se pasa `+vcd` al simulador: `make sim` lo hace siempre y `make test`, con `VCD=1`. Los archivos `.vvp`, `.vcd` y `build/` se regeneran y git los ignora.

Hay dos VCD de demostración versionados en [docs/vcd/](docs/vcd/), uno combinacional y otro secuencial, que se pueden abrir sin simular:

```sh
gtkwave docs/vcd/full_adder_tb.vcd
gtkwave docs/vcd/program_counter_tb.vcd
```

### Simulación manual (sin Makefile)

Si se prefiere llamar directamente a Icarus, las dependencias se resuelven con `-y`, una opción por carpeta. Para un módulo sin dependencias basta con su carpeta:

```sh
mkdir -p build
iverilog -o build/nand_gate_tb.vvp -y modules/01_nand_gate modules/01_nand_gate/nand_gate_tb.v
vvp build/nand_gate_tb.vvp +vcd     # el VCD se escribe en el directorio actual
```

Para uno con dependencias, como la ALU, hay que pasar todas las carpetas, que es lo que hace el `Makefile`:

```sh
iverilog -o build/alu_tb.vvp $(for d in modules/*/; do echo -y $d; done) modules/07_alu/alu_tb.v
vvp build/alu_tb.vvp
```

Un testbench correcto imprime exactamente `PASS`. Si imprime `FAIL: <n> errores`, o no termina, la simulación se considera fallida.

## Estructura del repositorio

```
.
├── .github/workflows/simulate.yml    # CI: make test en cada push
├── docs/
│   ├── img/        # diagramas de bloques (.drawio.svg, editables en draw.io)
│   ├── gtkwave/    # capturas de GTKWave (.png)
│   └── vcd/        # VCD de demostración versionados
├── fpga/                             # guía y ejemplos para la Mimas Spartan 6
│   ├── mimas.ucf                     # todos los pines de la placa
│   └── 01_led_pattern/ … 06_seg7_digits/
├── modules/
│   ├── 00_hello/
│   ├── 01_nand_gate/
│   ├── 02_half_adder/
│   ├── 03_full_adder/                # full_adder + ripple_carry_adder
│   ├── 04_prefix_cells/              # pg_logic, black_cell, gray_cell, buffer_1in, buffer_2in
│   ├── 05_brent_kung_4bit/
│   ├── 06_brent_kung_8bit/
│   ├── 07_alu/
│   ├── 08_magnitude_comparator_4bit/
│   └── 09_program_counter/
│       ├── program_counter.v         # diseño
│       ├── program_counter_tb.v      # testbench autoverificado
│       └── README.md                 # teoría, ecuaciones, diagrama y guía del VCD
├── .gitignore
├── LICENSE
├── Makefile
└── README.md
```

Convenciones: un módulo por archivo, con el mismo nombre que el archivo (`full_adder.v` → `module full_adder`); testbench `<modulo>_tb.v`; identificadores en inglés y documentación en español. No se usa `` `include ``: el compilador encuentra los módulos por su nombre con `-y`.

## Licencia

[MIT](LICENSE).
