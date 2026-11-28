<!---
This file is used to generate your project datasheet. Please fill in the information below and delete any unused sections.
-->

## How it works

A small music sequencer with a VGA display.

After the title screen, the screen shows a grid of 32 columns x 4 rows. Each cell can hold one of 24 notes
(two octaves, Do to Si). The note is shown as a colour, following the colour wheel, plus a small "1" or "2"
for the octave. Empty cells are white.

When playback runs, a red frame moves across the columns at 4 steps per second. The notes of the current
column are played as an arpeggio (one note per video frame) as a square wave on `uio[7]`.

The grid is stored on-chip (128 x 5 bits). The VGA timing is 640x480 @ 60 Hz with a 25.175 MHz clock.

## How to test

1. Connect a VGA monitor through the TinyVGA Pmod on the output pins, and the Audio Pmod on the bidirectional pins.
2. Set the clock to 25.175 MHz and reset the design.
3. Press START (`ui[6]`) to leave the title screen.
4. Move the cursor with up / down / left / right (`ui[0..3]`). Press select (`ui[4]`) to cycle the cell through the 24 notes.
5. Press START again to play, STOP (`ui[7]`) to stop. `ui[5]` clears the grid.

## External hardware

- TinyVGA Pmod (VGA output on `uo[7:0]`)
- Tiny Tapeout Audio Pmod (or a speaker with an RC filter) on `uio[7]`
- 8 push buttons on `ui[7:0]`
