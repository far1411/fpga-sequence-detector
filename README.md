# FPGA Sequence Detector

VHDL project developed for a Brunel University London engineering module. Project grade: **A+**. The design uses the buttons and LEDs on a Digilent Nexys Video Artix-7 FPGA board.

## What it does

Press the centre button to initialise or reset the detector. Enter **Left, Right, Right, Down, Up**. The LEDs show progress through the sequence and flash on a match. The FSM tracks a ten-input window and shows an alternating LED pattern on lockout. Press the centre button to reset.

## Design files

| File | Function |
| --- | --- |
| `rtl/top_g.vhd` | Top level. Connects the other modules, encodes button presses and drives the LEDs. |
| `rtl/clock_divider.vhd` | Derives the sampling and LED blink clocks from the board clock. |
| `rtl/debouncer.vhd` | Debounces the five push buttons. |
| `rtl/fsm_main.vhd` | Tracks progress, match and lockout. |
| `extras/led_controller.vhd` | Standalone LED module. The uploaded top level implements the LED outputs directly. |
| `constraints/NexysVideoGeneral.xdc` | Nexys Video clock, button and LED pin constraints. |

## Build in Vivado

1. Create an RTL project targeting the Nexys Video board or its matching FPGA part.
2. Add the four files in `rtl/` as design sources and set `TOP_G` as the top entity.
3. Add `constraints/NexysVideoGeneral.xdc` as a constraints source.
4. Run synthesis and implementation, then generate the bitstream to program the board.

The uploaded sources and constraints are preserved as provided. The repository contains the RTL and board constraints. Simulation and implementation have not been rerun for this package.
