# FPGA Market Data Pipeline

Replay market data, estimate the next price, and emit a simulated order. The target is the AMD VCU118. The first milestone uses synthetic quotes. Live 10GbE can come later.

## In the repo

- [Frame capture](rtl/packet_capture.sv) for a 64-bit AXI4-Stream RX interface.
- [Quote decoder](rtl/market_data_decoder.sv) for synthetic bid and ask updates.
- [Synchronous FIFO](rtl/sync_fifo.sv) with directed cocotb tests.

## Next milestone

1. Write a C++ reference model for one symbol and one factor, such as weighted midprice.
2. Replay quotes through SystemVerilog. Update quote state, compute the factor, and encode a simulated order using a simple buy/sell rule.
3. Match the C++ outputs. Measure latency from the accepted quote to the simulated order, then reduce it while meeting post-route timing.
4. Add and combine more short-term factors once the first replay works.

## Tests

`make test` runs the decoder and FIFO suites with cocotb and Verilator.

[FPGA field guide](https://github.com/spenchh/hft-guide)
