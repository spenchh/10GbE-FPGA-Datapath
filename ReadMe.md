# FPGA Market Data Pipeline

**Nasdaq ITCH feed → Message decode → Order book update → Price prediction (OBI) → Buy/sell decision → Simulated order**

## Specs

- Board: VCU118 Xilinx Virtex Ultrascale+ 
- Languages: SystemVerilog, C++, Python, Tcl
- Verif: Python-based Cocotb co-simulated with Verilator


## Completed

- [Frame capture](rtl/packet_capture.sv) — 64-bit AXI4-Stream RX. [packet capture testbench](sim/packet_capture_tb.sv) checks readback, partial beats, and rearming.
- [Quote decoder](rtl/market_data_decoder.sv) — synthetic quote payloads. [cocotb test](sim/market_data_decoder_tb.py) checks field extraction, reset, and idle behavior.

## To do

1. Write C++ reference model for one symbol and one factor
2. Replay quotes through SV. Update quote state, compute factor, and encode simulated order using a simple buy/sell rule
3. Match C++ outputs. Measure latency from the accepted quote to simulated order and reduce while meeting post-route timing
4. Add and combine more short-term factors once the first replay works
