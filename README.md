# Verilog

Repositorio educativo de diseño digital con Verilog. Cada módulo vive en `modules/NN_<nombre>/` junto a su testbench (`<modulo>_tb.v`) y se simula con Icarus Verilog; las formas de onda se visualizan con GTKWave.

## Simulación local

### Requisitos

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
```

### Comandos

Desde la raíz del repositorio:

| Comando | Qué hace |
|---------|----------|
| `make test` | Compila y ejecuta todos los testbenches de `modules/`. Muestra `PASS` o `FAIL` por cada uno y termina con error si alguno falla. |
| `make test VCD=1` | Igual que `make test`, pero además genera un `.vcd` por testbench en `build/`. |
| `make sim M=<modulo>` | Compila y simula un solo testbench con VCD. Ejemplo: `make sim M=nand_gate`. |
| `make clean` | Borra `build/`. |

El valor de `M` es el nombre del módulo sin el sufijo `_tb`, por ejemplo `full_adder` o `program_counter`.

Flujo habitual:

```sh
make test                       # comprobación rápida de todo
make sim M=nand_gate            # genera build/nand_gate_tb.vcd
gtkwave build/nand_gate_tb.vcd  # abre las formas de onda
```

En GTKWave, abre la rama `nand_gate_tb` y arrastra las señales que quieras inspeccionar al panel de forma de onda. Los VCD se generan solo cuando se pasa `+vcd` al simulador: `make sim` lo hace siempre y `make test` lo hace con `VCD=1`. Los archivos `.vvp`, `.vcd` y `build/` son regenerables y están ignorados por git.

### Simulación manual (sin Makefile)

Si se prefiere llamar directamente a Icarus, las dependencias se resuelven con `-y` sobre la carpeta del módulo:

```sh
iverilog -o build/nand_gate_tb.vvp -y modules/01_nand_gate modules/01_nand_gate/nand_gate_tb.v
vvp build/nand_gate_tb.vvp +vcd
gtkwave build/nand_gate_tb.vcd
```

Un testbench correcto imprime exactamente `PASS`; si imprime `FAIL: <n> errores` (o no termina), la simulación se considera fallida.
