# UART-to-Morse Code Converter with VGA Display

An end-to-end real-time Morse code communication system implemented on an FPGA. Developed as the final project for **ENGS 31: Digital Electronics** at Dartmouth College. 

The system accepts ASCII text from a serial terminal at 9600 baud, buffers it via a hardware FIFO, translates it into International Morse Code, drives both an audio speaker and an LED indicator in real time, and simultaneously renders the text and graphical Morse symbols on a VGA monitor.

---

## 🚀 System Architecture & High-Level Data Flow

```
 [ PC Terminal ] --(9600 Baud UART Rx)---> [ UART Receiver ] 
                                                  │
                                                  ▼
 [ VGA Monitor ] <--- [ VGA Status Display ] <--- [ 16-Entry FIFO Queue ]
                                                  │
                                                  ▼
 [ Pushbuttons ] ---> [ Button Synchronizer ] --> [ Top-Level Control FSM ]
                                                  │
                                                  ▼
 [ LED (LD0)   ] <--- [ Morse Player ] <------- [ Combinational Morse ROM ]
                                                  │
 [ Speaker (JA)] <--- [ PWM & Tone Gen ] <--------┘
```

The system is composed of six primary hardware modules written in **VHDL** and synthesized using **Xilinx Vivado 2021.2** for the Digilent Basys 3 development board:

1. **UART Receiver (`uart_receiver.vhd`)**: Implements 8N1 framing with mid-bit oversampling (`CLKS_PER_BIT = 10,417` at 100 MHz) and frame-error detection.
2. **FIFO Queue (`fifo_queue.vhd`)**: A synchronous 16-entry, 8-bit deep circular buffer with full/empty flags and overflow protection.
3. **Morse Code ROM (`morse_rom.vhd`)**: A combinational lookup table mapping ASCII characters (A–Z, 0–9, space) to 12-bit symbol encodings (packed MSB-first: `01` = dot, `10` = dash, `11` = word-space, `00` = end).
4. **Morse Player (`morse_player.vhd`)**: A 5-state FSM that enforces strict International Morse Code timing ratios ($1:3$ dot-to-dash ratio; default $T = 500	ext{ ms}$, $T_{	ext{TICKS}} = 50,000,000$).
5. **Top-Level Control Logic**: Coordinates data flow between the FIFO, ROM, and player, alongside a double-flop synchronizer and rising-edge detector for debounced pushbuttons (playback enable/pause and queue clear).
6. **VGA Status Display (`vga_status_display.vhd`)**: A structural subsystem implementing $640	imes480	ext{ @ }60	ext{ Hz}$ timing, a word accumulation buffer, and an $8	imes8$ pixel bitmap font renderer that outputs real-time RGB graphics.

---

## 📊 Key Technical Specifications

* **FPGA Target:** Xilinx Artix-7 XC7A35T-1CPG236C (Digilent Basys 3 Board).
* **Clock Domain:** Single 100 MHz system clock source.
* **Baud Rate:** 9600 baud (8N1 serial configuration).
* **Timing Protocol:** 
  * Dot ($1T$): $500	ext{ ms}$ ($50,000,000	ext{ clock cycles}$).
  * Dash ($3T$): $1500	ext{ ms}$.
  * Inter-symbol Gap: $1T$.
  * Word Space ($7T$): $3500	ext{ ms}$.
* **Audio Output:** 1 kHz square-wave tone modulated with a 1% duty-cycle PWM volume control, routed through a PmodAMP2 amplifier module on PMOD JA.
* **Visual Output:** Unmodulated direct signal on LED0 (`ld0`) alongside a complete VGA graphical representation.

---

## 🛠️ Resource Utilization & Synthesis Results

Implemented and routed in Xilinx Vivado 2021.2, achieving comfortable headroom on the Artix-7 device:

| Resource | Used | Available | Utilization (%) |
| :--- | :--- | :--- | :--- |
| **Slice LUTs** | 3,427 | 20,800 | 16.48% |
| **Slice Registers (FFs)** | 308 | 41,600 | 0.74% |

*Note: The VGA display subsystem accounts for $pprox 75\%$ of total LUT usage ($2,553$ LUTs) due to character bitmap lookups and active rendering logic.*

---

## 🔬 Validation & Testing Strategy

The project followed a rigorous bottom-up verification methodology:
* **Unit Testing:** Individual components (`uart_receiver`, `fifo_queue`, `morse_rom`, `morse_player`) were simulated and validated using EDA Playground and testbenches covering edge cases (overflow attempts, bad stop bits, back-to-back frames).
* **Integration Simulation:** Full system behavior verified via Vivado behavioral simulations (`morse_top_tb.vhd`).
* **Hardware Lab Validation:** Captured live waveforms using a **Keysight DSO-X 2014A Oscilloscope** via a PmodTPH2 test-point header inserted into the PMOD JA stack. Cursor measurements confirmed precise timing constants (e.g., measured dot duration $\Delta X = +520	ext{ ms}$, aligning with the $500	ext{ ms}$ design target within sampling limits).

---

## 📂 Repository Structure

```text
├── src/
│   ├── morse_top.vhd          # Top-level integration entity
│   ├── uart_receiver.vhd      # 9600-baud serial receiver FSM
│   ├── fifo_queue.vhd         # 16-entry circular FIFO buffer
│   ├── morse_rom.vhd          # Combinational ASCII-to-Morse lookup table
│   ├── morse_player.vhd       # Dot/dash/gap timing FSM player
│   └── vga_display.vhd        # VGA timing, word buffer, and font renderer
├── constraints/
│   └── morse_top.xdc          # Basys 3 pin mappings and timing constraints
└── sim/
    ├── morse_top_tb.vhd       # Top-level functional simulation testbench
    └── *_tb.vhd               # Individual component testbenches
```

---

## 💡 Engineering Lessons & Future Improvements

* **Clock Domain Management:** The design utilizes a clock-enable divider to derive the 25 MHz pixel clock from the 100 MHz master clock, resulting in a minor post-route setup timing violation ($WNS = -0.127	ext{ ns}$). Future iterations will integrate an MMCM Clocking Wizard IP core for proper multi-clock domain constraint handling.
* **FSM Optimization:** Identified and documented a dead inter-letter gap state in the control FSM, noting that correcting the state transition restores the full 7T inter-letter pause specified by international standards.
* **Future Roadmap:** Implementation of bidirectional UART transmission, a scrolling VGA history buffer, runtime speed configuration via slide switches, and a complete CW decoder using a microphone ADC.

---

## 👥 Authors & Acknowledgements

* **Ahmed Rafique** (UART Receiver, FIFO Queue, Top-Level Integration)
* **Arhum Nadeem** (Morse ROM, Morse Player FSM, Hardware Validation)
* **Aikins Acheampong** (VGA Display Subsystem, Constraints Management)

Developed under the guidance of Professor Geoffrey Luke, Tad, and teaching assistants Khaidar and Isabel for ENGS 31 at Dartmouth College.
