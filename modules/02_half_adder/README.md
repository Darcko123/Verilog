# Semisumador (half adder)

## Concepto

El **semisumador** suma dos bits y produce dos resultados: la **suma** `s` (el bit de peso 2⁰) y el **acarreo** `c` (el bit de peso 2¹, que "se lleva" a la columna siguiente). Es la suma binaria de una sola columna:

```
  0 + 0 = 00      0 + 1 = 01      1 + 0 = 01      1 + 1 = 10
          cs              cs              cs              cs
```

Se llama "semi" porque **no tiene entrada de acarreo**: sirve para la columna de menor peso de una suma, pero no para las demás, que también deben sumar el acarreo que llega de la columna anterior. Esa es la tarea del sumador completo del paso siguiente ([03_full_adder](../03_full_adder/)), que se construye con la misma idea.

| Puerto | Dirección | Ancho | Descripción |
|--------|-----------|-------|-------------|
| `a`    | `input`   | 1 bit | Primer sumando |
| `b`    | `input`   | 1 bit | Segundo sumando |
| `s`    | `output`  | 1 bit | Suma (bit de peso 2⁰) |
| `c`    | `output`  | 1 bit | Acarreo de salida (bit de peso 2¹) |

## Tabla de verdad

| a | b | c | s | a + b (decimal) |
|---|---|---|---|-----------------|
| 0 | 0 | 0 | 0 | 0 |
| 0 | 1 | 0 | 1 | 1 |
| 1 | 0 | 0 | 1 | 1 |
| 1 | 1 | 1 | 0 | 2 |

## Ecuaciones booleanas

```
s = a ⊕ b        (XOR: vale 1 si las entradas son distintas)
c = a · b        (AND: vale 1 solo si las dos son 1)
```

En [half_adder.v](half_adder.v):

```verilog
assign s = (a ^ b);
assign c = (a & b);
```

## Diagrama de bloques

![Semisumador: una XOR para s y una AND para c](../../docs/img/half_adder.drawio.svg)

Las dos puertas comparten las entradas `a` y `b` (los puntos marcan dónde se reparte la señal). El archivo `.drawio.svg` se puede abrir y editar en [draw.io](https://app.diagrams.net/).

## Teoría de Verilog

Lo básico se explica en [00_hello](../00_hello/README.md#teoría-de-verilog), y los puertos ANSI, los operadores y los bucles `for`, en [01_nand_gate](../01_nand_gate/README.md#teoría-de-verilog). Este módulo añade lo siguiente.

### Varias salidas y asignaciones concurrentes

`half_adder` tiene dos salidas, y cada una tiene su propio `assign`:

```verilog
assign s = (a ^ b);
assign c = (a & b);
```

Los dos `assign` son **concurrentes**: no se ejecutan uno detrás de otro, sino que describen dos circuitos que funcionan a la vez, una XOR y una AND conectadas a las mismas entradas. Si se intercambian las dos líneas, el hardware es idéntico. Esta es la diferencia fundamental con un lenguaje de programación: en Verilog, el código fuera de los bloques `initial`/`always` **describe estructura**, no una secuencia de pasos.

La consecuencia práctica es que cada `wire` solo puede tener **un conductor**. Dos `assign` a la misma señal equivalen a soldar dos salidas al mismo cable; el simulador mostraría `x` cuando no coincidieran.

### Concatenación: `{ }`

Las llaves unen varias señales en un vector, de izquierda (bits más significativos) a derecha:

```verilog
{c, s}            // vector de 2 bits: c es el bit 1 y s el bit 0
{4{1'b0}}         // replicación: 4'b0000
```

Con la concatenación, el semisumador se puede escribir en una sola línea:

```verilog
assign {c, s} = a + b;
```

El operador `+` hace la suma y el resultado de 2 bits se reparte entre `c` y `s`. Funciona porque Verilog calcula el ancho de una expresión **según el contexto**: como el lado izquierdo mide 2 bits, la suma se hace en 2 bits y el acarreo no se pierde. Si el destino midiera 1 bit (`assign s = a + b;`), el acarreo se descartaría sin ningún aviso. Esta es una fuente habitual de errores en Verilog.

Los testbenches de los sumadores siguientes usan este truco para calcular el resultado esperado: comparan `{cout, s}` con `a + b + cin`.

### Literales con tamaño

`1'b0` es un **literal con tamaño**: `<ancho>'<base><valor>`.

| Literal | Significado |
|---------|-------------|
| `1'b1`  | 1 bit, binario, valor 1 |
| `4'b1010` | 4 bits, binario |
| `8'hff` | 8 bits, hexadecimal (255) |
| `5'd17` | 5 bits, decimal |
| `8'b0000_1111` | El `_` solo sirve para leer mejor; se ignora |

Un número sin tamaño (`1`, `17`) se trata como un entero de al menos 32 bits. Por eso, en el bucle del TB, `a1 = i` trunca el `integer` a 1 bit, como se vio en `01_nand_gate`.

### Niveles de abstracción

El mismo semisumador se puede describir de tres formas, de más concreta a más abstracta:

| Nivel | Código | Qué describe |
|-------|--------|--------------|
| **Puerta** (estructural) | `xor g1(s, a, b); and g2(c, a, b);` | Qué puertas hay y cómo se conectan |
| **Flujo de datos** | `assign s = a ^ b; assign c = a & b;` | Las ecuaciones booleanas (lo que usa [half_adder.v](half_adder.v)) |
| **Comportamiento** | `assign {c, s} = a + b;` | Qué calcula, sin decir cómo |

Un sintetizador produce el mismo circuito con las tres. El repositorio usa flujo de datos para que el código coincida con las ecuaciones de la teoría.

### Varias comprobaciones por estímulo

[half_adder_tb.v](half_adder_tb.v) comprueba las dos salidas **por separado** en cada combinación, cada una con su propio `if` y su propio mensaje de error. Así, cuando algo falla, el mensaje indica qué salida está mal. Un solo `if ({c1, s1} !== a1 + b1)` también detectaría el fallo, pero no diría cuál de las dos salidas falla.

## Simulación

Desde la raíz del repositorio:

```bash
make sim M=half_adder              # compila, simula y genera build/half_adder_tb.vcd
gtkwave build/half_adder_tb.vcd    # abre las ondas
```

El testbench recorre las 4 combinaciones de `a1` y `b1`, espera 10 ns en cada una y compara `s1` con `a1 ^ b1` y `c1` con `a1 & b1`. Imprime `PASS` si las 8 comprobaciones coinciden.

## Qué observar en el VCD

![Captura de GTKWave de half_adder](../../docs/gtkwave/half_adder_gtkwave.png)

La captura muestra la simulación completa (0–40 ns) con el marcador a los 30 ns, donde `s1` baja y `c1` sube a la vez.

Añade `half_adder_tb.a1`, `b1`, `s1` y `c1` en GTKWave:

| Instante | a1 | b1 | c1 | s1 |
|----------|----|----|----|----|
| 0 ns     | 0  | 0  | 0  | 0  |
| 10 ns    | 0  | 1  | 0  | 1  |
| 20 ns    | 1  | 0  | 0  | 1  |
| 30 ns    | 1  | 1  | **1** | **0** |
| 40 ns    | —  | —  | —  | — (`$finish`) |

- A los 20 ns cambian **las dos** entradas (`a1` sube y `b1` baja), pero `s1` no tiene ningún flanco: sigue a `1` porque las entradas siguen siendo distintas. Es la propiedad de la XOR.
- A los 30 ns, `1 + 1 = 10`: `s1` baja y `c1` sube en el mismo instante, porque los dos `assign` son concurrentes.
- `c1` y `s1` nunca valen `1` a la vez: el resultado máximo de un semisumador es 2 (`10`).
