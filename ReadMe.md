# FPGA Market Data Pipeline

NASDAQ ITCH market data, price estimate, and emit a simulated order

## Specs

- Board: VCU118 Xilinx Virtex Ultrascale+ 
- Languages: SystemVerilog, C++, Python, Tcl
- Verif: Python-based Cocotb co-simulated with Verilator


## Completed

- [Frame capture](rtl/packet_capture.sv) — 64-bit AXI4-Stream RX. [SystemVerilog testbench](sim/packet_capture_tb.sv) checks readback, partial beats, and rearming.
- [Quote decoder](rtl/market_data_decoder.sv) — synthetic quote payloads. [cocotb test](sim/market_data_decoder_tb.py) checks field extraction, reset, and idle behavior.
- [Synchronous FIFO](rtl/sync_fifo.sv) — [cocotb test](sim/fifo/sync_fifo_tb.py) checks ordering, wraparound, and full/empty boundaries.

Run `make test` for the decoder and FIFO suites. The capture testbench runs separately.

## To do

1. Write a C++ reference model for one symbol and one factor, such as weighted midprice.
2. Replay quotes through SystemVerilog. Update quote state, compute the factor, and encode a simulated order using a simple buy/sell rule.
3. Match the C++ outputs. Measure latency from the accepted quote to the simulated order, then reduce it while meeting post-route timing.
4. Add and combine more short-term factors once the first replay works.



[FPGA field guide](https://github.com/spenchh/hft-guide)
