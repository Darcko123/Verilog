# Puerta NAND

## Concepto

La puerta **NAND** ("NOT AND") da `0` solo cuando todas sus entradas valen `1`; en cualquier otro caso da `1`. Equivale a una AND seguida de un inversor.

Es el primer paso del recorrido porque la NAND es una **puerta universal**: cualquier circuito combinacional, incluidos los sumadores y la ALU de los pasos siguientes, se puede construir solo con NAND:

| Puerta | Construcción con NAND |
|--------|-----------------------|
| NOT a  | `NAND(a, a)` |
| a AND b | `NAND(NAND(a, b), NAND(a, b))` |
| a OR b | `NAND(NAND(a, a), NAND(b, b))` |

En tecnología CMOS, además, la NAND es más barata que la AND: necesita 4 transistores, y la AND, 6 (una NAND y un inversor).

| Puerto | Dirección | Ancho | Descripción |
|--------|-----------|-------|-------------|
| `a`    | `input`   | 1 bit | Entrada 1 |
| `b`    | `input`   | 1 bit | Entrada 2 |
| `z`    | `output`  | 1 bit | `NOT (a AND b)` |

## Tabla de verdad

| a | b | z |
|---|---|---|
| 0 | 0 | 1 |
| 0 | 1 | 1 |
| 1 | 0 | 1 |
| 1 | 1 | 0 |

## Ecuaciones booleanas

```
z = ¬(a · b) = ¬a + ¬b        (ley de De Morgan)
```

En [nand_gate.v](nand_gate.v): `assign z = ~(a & b);`

## Diagrama de bloques

![Puerta NAND: una AND seguida de una negación](../../docs/img/nand_gate.drawio.svg)

La burbuja a la salida de la AND es la negación `~`. El archivo `.drawio.svg` se puede abrir y editar en [draw.io](https://app.diagrams.net/).

## Teoría de Verilog

La estructura básica (módulo, `assign`, testbench, `$display`…) se explica en [00_hello](../00_hello/README.md#teoría-de-verilog). Aquí aparecen cuatro cosas nuevas.

### Puertos en estilo ANSI

`hello.v` declaraba los puertos en dos pasos (no-ANSI). `nand_gate.v` usa el estilo **ANSI** de Verilog-2001, que declara la dirección y el tipo dentro de la propia cabecera:

```verilog
module nand_gate(
    input wire a, b,     // dos entradas de 1 bit en una sola declaración
    output wire z
);
```

- Una declaración puede agrupar varios puertos del mismo tipo separados por comas (`a, b`).
- `wire` es opcional (los puertos son `wire` por defecto), pero escribirlo deja claro el tipo.

### Operadores bit a bit y operadores lógicos

Verilog tiene dos familias de operadores que se parecen mucho y no hacen lo mismo:

| Bit a bit | Lógico | Diferencia |
|-----------|--------|------------|
| `~` NOT   | `!`    | `~` invierte cada bit; `!` devuelve un único bit: `1` si el operando entero vale 0 |
| `&` AND   | `&&`   | `&` opera bit a bit y devuelve un vector del mismo ancho; `&&` devuelve 1 bit (verdadero/falso) |
| `\|` OR   | `\|\|` | Igual que el anterior |
| `^` XOR   | —      | No hay XOR lógico |

Con señales de 1 bit, como aquí, las dos familias dan el mismo resultado. La diferencia aparece con buses: si `a = 4'b0101` y `b = 4'b1010`, `a & b` vale `4'b0000` y `a && b` vale `1`, porque ninguno de los dos es cero. Para describir puertas lógicas se usan los operadores **bit a bit**; los lógicos se reservan para condiciones (`if`).

Los paréntesis de `~(a & b)` son necesarios. `~` tiene más prioridad que `&`, así que `~a & b` calcularía `(¬a)·b`.

### Primitivas de puerta: por qué el módulo no se llama `nand`

Verilog incluye **primitivas** predefinidas para las puertas básicas: `and`, `or`, `nand`, `nor`, `xor`, `xnor`, `not` y `buf`. Se instancian como un módulo, con la salida en primer lugar:

```verilog
nand g1(z, a, b);    // z = ~(a & b), descrito a nivel de puerta
```

Como `nand` es una **palabra reservada**, no puede usarse como nombre de módulo; por eso este se llama `nand_gate`. Las primitivas y `assign z = ~(a & b);` describen el mismo circuito. El repositorio usa `assign` (descripción de **flujo de datos**) porque se lee como la ecuación booleana.

### Bucles `for` en el testbench

[nand_gate_tb.v](nand_gate_tb.v) no escribe los cuatro estímulos a mano, sino que los recorre con dos bucles anidados:

```verilog
integer i, j;

for (i = 0; i < 2; i = i + 1) begin
    for (j = 0; j < 2; j = j + 1) begin
        a1 = i;          // el entero se trunca a 1 bit
        b1 = j;
        #10;
        if (z1 !== ~(a1 & b1)) ...
    end
end
```

- El `for` de Verilog se escribe como el de C, pero **no existe `i++`** en Verilog-2001: se escribe `i = i + 1`.
- La variable del bucle debe ser un `integer` (o un `reg`) declarado fuera, a nivel de módulo.
- Al asignar `a1 = i`, el entero de 32 bits se **trunca** a 1 bit, que es lo que mide `a1`.
- `begin … end` agrupa varias sentencias en un bloque, igual que las llaves `{ }` en C.
- Este patrón, comparar la salida con la **ecuación de referencia** para todas las combinaciones de entrada, es una **prueba exhaustiva**. Es viable mientras haya pocas entradas: 2ⁿ casos para n bits.

Dentro de un `initial`, el `for` se ejecuta en el simulador como un bucle normal. Dentro de un bloque `generate`, en cambio, el `for` replica hardware: crea varias copias de un módulo. Este repositorio no lo usa; los sumadores instancian cada celda a mano para que la estructura se vea en el código.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=nand_gate              # compila, simula y genera build/nand_gate_tb.vcd
gtkwave build/nand_gate_tb.vcd    # abre las ondas
```

El testbench recorre las 4 combinaciones de `a1` y `b1`, espera 10 ns en cada una y compara `z1` con `~(a1 & b1)`. Imprime `PASS` si todas coinciden.

## Qué observar en el VCD

![Captura de GTKWave de nand_gate](../../docs/gtkwave/nand_gate_gtkwave.png)

La captura muestra la simulación completa (0–40 ns) con el marcador (línea roja) a los 30 ns, el único intervalo en que `z1 = 0`.

Añade `nand_gate_tb.a1`, `nand_gate_tb.b1` y `nand_gate_tb.z1` en GTKWave:

| Instante | a1 | b1 | z1 |
|----------|----|----|----|
| 0 ns     | 0  | 0  | 1  |
| 10 ns    | 0  | 1  | 1  |
| 20 ns    | 1  | 0  | 1  |
| 30 ns    | 1  | 1  | **0** |
| 40 ns    | —  | —  | — (`$finish`) |

- `z1` solo baja a `0` en el intervalo 30–40 ns, cuando las dos entradas valen `1`.
- En el árbol de señales de GTKWave también aparece `uut`, con `a`, `b` y `z`. Son las mismas señales vistas desde dentro del módulo instanciado: `nand_gate_tb.uut.a` es el mismo cable que `nand_gate_tb.a1`. Esta **jerarquía** permite inspeccionar cualquier señal interna de un diseño.
