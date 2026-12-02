//==========================================
//       Testbench for frame capture
//==========================================
module packet_capture_tb;
timeunit 1ns; timeprecision 1ps;

// wildcard import package
import ethernet_pkg::*; // don't import in $unit scope so it doesn't leak in other packages

// — Module instantiation — 
logic                       clk;
logic                       rstn;
logic [DATA_WIDTH-1:0]      tdata;
logic [BYTE      -1:0]      tkeep;
logic                       tvalid;
logic                       tuser;
logic                       tlast;
logic [DATA_WIDTH+BYTE-1:0] dout;
logic                       pvalid;
logic                       fend;

packet_capture dut (.rx_core_clk(clk),
                    .rx_rst_n(rstn),
                    .rx_axis_tdata(tdata),
                    .rx_axis_tkeep(tkeep),
                    .rx_axis_tvalid(tvalid),
                    .rx_axis_tuser(tuser),
                    .rx_axis_tlast(tlast),
                    .DOUT(dout),
                    .parse_valid(pvalid),
                    .frame_end(fend));

// — CLock: 156.25 MHz || period: 6.4ns —                     
initial begin
    clk              = '0;
    forever #3.2 clk = ~clk;
end

// — Stimulus —
initial begin
    rstn   = '0;
    tdata  = '0;
    tkeep  = '0;
    tvalid = '0;
    tuser  = '0;
    tlast  = '0;

    repeat (2) begin
        @(posedge clk); 
    end

    rstn   <= 1'b1;
    tvalid <= '1;
    tdata  <= '1;

    @(posedge clk);

    

end

// — Checks —
always @(posedge clk) begin
    // — Reset Checks —
    if (!rstn && $past(!rstn)) begin // Check reset values after a previous rising edge with reset asserted
        assert (dut.WRADDR  === '0)      else $error("WRADDR reset mismatch %0d", dut.WRADDR);
        assert (dut.counter === '0)      else $error("counter reset mismatch %0d", dut.counter);
        assert (dut.RDADDR  === '0)      else $error("RDADDR reset mismatch %0d", dut.RDADDR);
        assert (dut.WREN    === '0)      else $error("WREN reset mismatch %0b", dut.WREN);
        assert (dut.RDEN    === '0)      else $error("RDEN reset mismatch %0b", dut.RDEN);
        assert (dut.control === CAPTURE) else $error("control reset mismatch: got %s (%0d)", dut.control.name(), dut.control);
        assert (dout        === '0)      else $error("DOUT reset mismatch %0d", dout);
        assert (pvalid      === '0)      else $error ("parse valid signal reset mismatch %0d", pvalid);
        assert (fend        === '0)      else $error ("frame end signal reset mismatch %0d", fend);
    end else if (rstn) begin
        // — Checks for valid signals during CAPTURE —
        if (dut.control === CAPTURE || $past(dut.control === CAPTURE && tvalid && tlast && tuser)) begin
            assert (dut.WREN === '1) else $error ("write enable capture mismatch %0b", WREN);
            assert (dut.RDEN === '0) else $error ("read enable capture mismatch %0b", RDEN);
        end 
        // — Checks for valid signals during INSPECT —
        if (dut.control === INSPECT) begin
            assert (dut.WREN === '0) else $error ("write enable inspect mismatch %0b", WREN);
            assert (dut.RDEN === '1) else $error ("read enable inspect mismatch %0b", RDEN);
        end
    end
end

/*
What to check
• Reset checks (done)
• Check if data writes to BRAM
• control != INSPECT when control == CAPTURE
• Check if INSPECT reads from BRAM
• Check if it overrides packet if frame is invalid
• Doesn't write while tvalid is low 
• counter and WRADDR reset properly when frame has been read
• parse_valid goes high when all of BRAM is read
• 
*/
endmodule
