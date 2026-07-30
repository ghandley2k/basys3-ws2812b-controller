# FPGA LED Display Controller (WS2812B)

A hardware display controller written in VHDL for the Digilent Basys3, driving an
8-LED WS2812B addressable strip. A single lit "ball" LED moves along the strip
under button control and wraps at either end, with independently selectable ball
and background colors.

Built as the final project for CpE 3020 (FPGA Design with VHDL), Kennesaw State
University, Spring 2026.

<!-- TODO: add a photo or short clip of the strip running. This is the single
     most valuable thing you can put in this README. -->

## What it does

| Input | Function |
|---|---|
| `btnL` / `btnR` | Move the ball left or right; wraps past either end |
| `btnC` | Reset |
| `sw[2:0]` | Background color (3-bit, 8 colors) |
| `sw[15:13]` | Ball color (3-bit, 8 colors) |
| `JA[3]` | Serial data out to the LED strip |
| 7-segment | Ball color value (left digit), background color value (right digit) |

## The interesting problem

WS2812B LEDs don't speak SPI or any standard serial protocol. Each bit is encoded
as a pulse *width* on a single data line: a short high pulse is a `0`, a long high
pulse is a `1`, with every bit occupying the same total period. Getting this wrong
by a few hundred nanoseconds means the strip either ignores the frame or displays
garbage.

The design bit-bangs the protocol directly from the Basys3's 100 MHz clock, which
gives a 10 ns timebase:

| Constant | Cycles | Time |
|---|---|---|
| `T0H_COUNT` | 40 | 400 ns high for a logic `0` |
| `T1H_COUNT` | 80 | 800 ns high for a logic `1` |
| `BIT_TOTAL` | 125 | 1.25 µs total bit period |
| `RESET_COUNT` | 30000 | 300 µs latch/reset gap between frames |

Transmission is driven by a five-state FSM:

```
IDLE ──▶ SEND_HIGH ──▶ SEND_LOW ──▶ NEXT_BIT ──▶ RESET_LED ──▶ IDLE
              ▲                          │
              └──────────────────────────┘
                    (more bits to send)
```

`SEND_HIGH` holds the line high for either 40 or 80 cycles depending on the
current bit, `SEND_LOW` fills the remainder of the 1.25 µs period, `NEXT_BIT`
decrements the bit index, and `RESET_LED` holds the line low long enough for the
strip to latch the frame.

## Frame buffer

The strip needs 24 bits of GRB color per LED, so the full frame is 192 bits. Any
change to the ball position or either color selection rebuilds the buffer and
starts a fresh transmission. `make_led_frame` walks the 8-bit ball position mask
and emits either the ball color or the background color for each LED.

Colors are stored at `0xAA` per active channel rather than full brightness — the
strip is uncomfortably bright at `0xFF`.

## Input conditioning

Two problems had to be solved before the buttons were usable.

**Metastability.** The buttons and switches are asynchronous to the 100 MHz clock.
Every external input passes through a two-flip-flop synchronizer chain before it
reaches any logic that cares about it.

**Bounce.** A mechanical button closure produces a burst of transitions that would
move the ball several positions per press. Rather than a simple timer, this uses a
history-based debouncer: each button is sampled every 5 ms into a 6-bit shift
register, and the input is only considered stable once all six samples agree —
roughly 30 ms of steady state. An edge detector on the debounced signal ensures
one press produces exactly one move.

## Files

| File | Contents |
|---|---|
| `pong_package.vhd` | `color_to_grb24` and `make_led_frame` helper functions |
| `Pong.vhd` | Top-level design: FSM, frame buffer, debouncers, synchronizers |
| `pong_BASYS3.vhd` | Board wrapper mapping switches, buttons, and PMOD pins |
| `Pong_TB.vhd` | Testbench |
| `sevenSegmentDriver.vhd` | Display multiplexing driver — **see attribution below** |
| `Basys-3-Master.xdc` | Digilent Basys3 master constraints (pins uncommented as needed). |

The design is split into independently testable entities. When the strip wasn't
lighting up, this made it possible to check the transmission FSM without the
button logic in the way.

## Building

Requires Vivado (tested on the Basys3, Artix-7 XC7A35T).

1. Create a new RTL project targeting the Basys3.
2. Add all `.vhd` sources and the `.xdc` constraints file.
3. Set `pong_BASYS3` as the top module.
4. Synthesize, implement, generate bitstream, and program the board.
5. Connect the WS2812B strip's data line to PMOD JA pin 3, with 5 V and ground
   supplied externally.

## Attribution

`SevenSegmentDriver.vhd` was **provided by the course instructor** and is included
here only so the project builds. It is not my work.

Everything else — the WS2812B transmission FSM, the frame buffer and color
packing, the synchronizer chains, the debouncer, the board wrapper, and the
testbench — I wrote. My project partner, Hristyan Tsonchev, produced the design
documentation and block diagrams.

## License

<!-- TODO: pick one, or delete this section. MIT is the usual default. -->
