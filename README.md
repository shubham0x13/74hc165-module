# 74HC165 Daisy-Chainable Shift Register Module

[![Release](https://img.shields.io/github/v/release/shubham0x13/74hc165-module)](https://github.com/shubham0x13/74hc165-module/releases)
[![License](https://img.shields.io/github/license/shubham0x13/74hc165-module)](LICENSE)
[![KiCad](https://img.shields.io/badge/KiCad-10.0-314CB0?logo=kicad&logoColor=white)](https://www.kicad.org/)

A simple, compact, daisy-chainable breakout module based on the **74HC165 8-bit parallel-in/serial-out shift register**. It allows you to add digital inputs to any microcontroller in multiples of 8, using only 3 GPIO pins.

<!-- markdownlint-disable MD033 -->
<div align="center">
  <img src="assets/images/board-front.png" width="35%" alt="74HC165 Module Top 3D View">
  &emsp;&emsp;&emsp;&emsp;&emsp;
  <img src="assets/images/board-back.png" width="35%" alt="74HC165 Module Bottom 3D View">
</div>
<!-- markdownlint-enable MD033 -->

## Features & Specs

* **Inputs:** 8 digital inputs via two 5-pin JST-XH headers (4 inputs + shared GND per header).
* **Daisy-Chain:** Connect modules in series to expand inputs in multiples of 8, sharing the same `CLK`, `LOAD`, `VCC`, and `GND` lines.
* **Pull-ups:** 10 kΩ on every input, so no external resistors are needed, and 100 kΩ on `DIN` (extra bits read past the end of the chain return `1`, matching an unpressed input).
* **Power:** 2.0 V – 6.0 V. **Use a VCC compatible with your microcontroller's logic levels** (e.g., 3.3 V for RP2040/ESP32, 5 V for standard Arduino).
* **Dimensions:** 35 × 35 mm. Four M3 mounting holes at 27 × 27 mm.
* **Compatibility:** Standard 74HC165 logic — works with firmware such as **FreeJoy** and 74HC165 libraries for **Arduino**, **CircuitPython**, and other platforms.

## Pinout

<!-- markdownlint-disable MD033 -->
<div align="center">
  <img src="assets/images/board-top.png" width="35%" alt="74HC165 Module Top View">
  &emsp;&emsp;&emsp;&emsp;&emsp;
  <img src="assets/images/board-bottom.png" width="35%" alt="74HC165 Module Bottom View">
</div>
<!-- markdownlint-enable MD033 -->

### Chaining Headers (J1 IN & J2 OUT)

| Pin | J1 (IN, to next module) | J2 (OUT, to MCU or previous module) |
| :-: | :---------------------- | :---------------------------------- |
|  1  | VCC                     | VCC                                 |
|  2  | DIN (serial in)         | DOUT (serial out)                   |
|  3  | LOAD                    | LOAD                                |
|  4  | CLK                     | CLK                                 |
|  5  | GND                     | GND                                 |

`LOAD` is active-low: `LOW` loads the inputs, `HIGH` shifts them out on `CLK`. Clock inhibit (`CE`) is tied to `GND` on the board, so every `CLK` pulse shifts.

**Wiring Guide:**

```text
MCU --- [J2 OUT | Module 1 | J1 IN] --- [J2 OUT | Module 2 | J1 IN] --- ...
```

* **Single Module:** Connect **J2 (OUT)** to your microcontroller. Leave **J1 (IN)** empty.
* **Daisy-Chaining:** Connect MCU ➔ **J2 (OUT)** (Module 1). Plug Module 1's **J1 (IN)** ➔ **J2 (OUT)** (Module 2). Repeat for additional modules.

> [!IMPORTANT]
> Use a **1:1 (pin 1 ↔ pin 1)** 5-pin JST-XH cable between modules: laid flat, its plug latches face opposite ways (one up, one down). A cable with both latches facing the same way is reversed and swaps `VCC` and `GND`.
>
> If you solder wires instead, match by pin number (pin 1 is the rectangular pad). J1 is rotated 180° on the board, so its pins are mirrored compared with J2. With modules in the same orientation, the wires cross over; straight wires would swap `VCC` and `GND`.

### Input Headers (J3 & J4)

| Pin | J3  | J4  |
| :-: | :-- | :-- |
|  1  | GND | GND |
|  2  | D3  | D7  |
|  3  | D2  | D6  |
|  4  | D1  | D5  |
|  5  | D0  | D4  |

After `LOAD`, the first bit out is `D7`, then `D6` down to `D0`. In a chain, the module nearest the MCU is read first, followed by the next module's `D7`.

> [!NOTE]
> Inputs have hardware pull-ups (active-low). Wire your switches directly between `Dx` and `GND`. The MCU will read `1` (HIGH) when open, and `0` (LOW) when pressed.

## Building

### Manufacturing & Downloads

<!-- markdownlint-disable MD033 -->
<div align="center">
  <img src="assets/images/panel-front.png" width="45%" alt="Panel Top View">
  &emsp;
  <img src="assets/images/panel-back.png" width="45%" alt="Panel Bottom View">
</div>
<!-- markdownlint-enable MD033 -->

Ready-to-order fabrication files are available in the [Releases](https://github.com/shubham0x13/74hc165-module/releases) tab. Each release includes:

* **Gerber `.zip` files** (single board and 4-board panel)
* **Assembly files** (Interactive HTML BOM for easy hand-soldering and standard CSV BOM)
* **Schematic PDF** & **STEP 3D Model**

**PCB specs:** 2 layers, 1.6 mm recommended.

> [!IMPORTANT]
> The 4-board panel (75 × 91 mm) is generated via KiKit and outputs V-score/cut lines on the `User.Comments` layer by default. When ordering the panel, ensure this layer is included in your Gerbers and explicitly request **V-scoring** in your order notes.

## Generating Files

All files can be regenerated with the included [justfile](justfile). It runs ERC and DRC first, then exports the Gerbers and drill files (single board and panel), BOMs, schematic PDF, STEP model, and 3D renders.

**Requirements:**

* [KiCad 10.0+](https://www.kicad.org/) (`kicad-cli` must be available in `PATH`)
* [just](https://just.systems/) command runner
* Python 3.10+ (Linux/macOS; Windows uses KiCad's bundled Python)
* [KiKit](https://github.com/yaqwsx/KiKit) (v1.8.1+)
* [InteractiveHtmlBom](https://github.com/openscopeproject/InteractiveHtmlBom) (v2.13.0+)
* **Windows:** Git for Windows (must be in `PATH` to provide `sh.exe` for commands like `rm` and `mkdir`)

**Usage** (from the repository root):

```bash
just        # list commands
just all    # generate all files (fab files and Gerber zips, schematic PDF, renders, BOMs, STEP)
```

## Revision History

### Rev 2.0 (2026-12-22)

First published release. Changes from the unpublished Rev 1.0:

* **Chaining header pinout:** changed from `VCC, LOAD, CLK, DATA, GND` (Rev 1.0) to `VCC, DATA, LOAD, CLK, GND`. This places `CLK` next to `GND` and moves `DATA` away from `CLK`, reducing the chance of clock glitches. Rev 1.0 and Rev 2.0 modules are **not** compatible and must not be mixed in the same chain.
* **`DIN` termination:** Rev 1.0 used a pull-down, so unused bits read as `0`, which looks like a pressed button with active-low inputs. Rev 2.0 uses a pull-up, so unused bits read as `1`, matching the unpressed state.

## License

This project is open-source hardware licensed under the **CERN-OHL-S v2**. See [LICENSE](LICENSE) for details.
