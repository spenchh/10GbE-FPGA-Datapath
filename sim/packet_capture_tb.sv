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

// — Functions & Tasks —
task automatic stim_beat(
    input logic [DATA_WIDTH-1:0] data,
    input logic [BYTE      -1:0] keep,
    input logic                  last,
    input logic                  user
);
    @(negedge clk);
    tdata = data;
    tkeep = keep;
    tlast = last;
    tuser = user;
endtask

// — Signals —
logic [DATA_WIDTH+BYTE-1:0] expected_beats [0:ENTRIES-1];
                    
// — CLock: 156.25 MHz || period: 6.4ns —                     
initial begin
    clk              = '0;
    forever #3.2 clk = ~clk;
end


// — Stimulus —
initial begin
    // Initialize reset
    rstn   = '0;
    tdata  = '0;
    tkeep  = '0;
    tvalid = '0;
    tuser  = '0;
    tlast  = '0;

    repeat (2)
        @(posedge clk);
        
    // Release reset
    @(negedge clk);
    rstn = '1;

    // — Initialize expected words & provide stimulus —

    //===========================
    // 1: basic capture and read
    //===========================
    expected_words[0][0] = {64'h0F0E_0D0C_0B0A_0908, 8'hFF};
    expected_words[0][1] = {64'hDEAD_BEEF_AA12_1110, 8'hFF};
    expected_words[0][2] = {64'hDEAD_BEEF_AA1A_1918, 8'h07};

    // Edge 3
    // Beat 1 w/out tvalid
    stim_beat(64'h0706_0504_0302_0100, 8'hFF, 1'b0, 1'b0);
    
    // Edge 4. DUT see's on Edge 5 & updates in NBA of edge 5
    // Beat 2, assert tvalid
    stim_beat(64'h0F0E_0D0C_0B0A_0908, 8'hFF, 1'b0, 1'b0);
    tvalid = '1;
    
    // Edge 5
    // Beat 3
    stim_beat(64'hDEAD_BEEF_AA12_1110, 8'hFF, 1'b0, 1'b0);
    
    // Edge 6
    // Beat 4
    stim_beat(64'hDEAD_BEEF_AA1A_1918, 8'h07, 1'b1, 1'b0);
    
    // Edge 7
    // Switch to inspect
    stim_beat(64'd0, 8'd0, 1'b0, 1'b0);
    tvalid = 1'b0;

    //===============================
    // 2: reset after capturing data
    //===============================
    
    
    // 3: bad frame followed by good frame
    
    // 4: gaps w/tvalid = 0 between beats

    // 5: several frames, waiting for inspection between them

    // 6: Different lengths and final masks (final masks from 01 to FF)







    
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

*/
end

// — Custom Checks —
initial begin
    @(posedge clk);
    repeat (4) begin
        @(posedge clk);
        assert (dut.WRADDR  === '0 && dut.RDADDR === '0) else $error ("BRAM pointers should be 0 %0b %0b", dut.WRADDR, dut.RDADDR);
        assert (dut.control === CAPTURE)                 else $error ("Control should be capture");
    end

    // Edge 6
    // — Beat 2 Check (tvalid high) — 
    @(posedge clk);
    assert (dut.BRAM[0] === expected_words[0][0]) else $error ("Bram should contain %h %h", 64'h0F0E_0D0C_0B0A_0908, 8'hFF);

    // Edge 7
    // — Beat 3 Check —
    @(posedge clk);
    assert (dut.BRAM[1] === expected_words[0][1]) else $error ("Bram should contain %h %h", 64'hDEAD_BEEF_AA12_1110, 8'h07);
    assert (tvalid === 1'b1 && tlast === 1'b1)                else $error ("Should be last frame %0b %0b", tvalid, tlast);

    // Edge 8
    // — Beat 3 Check —
    @(posedge clk);
    assert (dut.BRAM[2] === expected_words[0][2]) else $error ("Bram should contain %h %h", 64'hDEAD_BEEF_AA1A_1918, 8'h07);

    // Edge 9
    // Checks for first INSPECT read
    @(posedge clk);
    assert (pvalid === 1'b1 && dout === expected_words[0][0]) else $error ("DOUT is reading the wrong value %h", dout);
        
    // Edge 10
    // Checks for second INSPECT read
    @(posedge clk);
    assert (pvalid === 1'b1 && dout === expected_words[0][1]) else $error ("DOUT is reading the wrong value %h", dout);
        
    // Edge 11
    // Checks for last INSPECT read
    @(posedge clk);
    assert (pvalid === 1'b1 && dout === expected_words[0][2]) else $error ("DOUT is reading the wrong value %h", dout);

end

// — Foundational Checks —
always @(posedge clk) begin
    // — Reset Checks —
    if (!rstn && $past(!rstn)) begin // Check reset values after a previous rising edge with reset asserted
        assert (dut.WRADDR  === '0)      else $error ("WRADDR reset mismatch %0d", dut.WRADDR);
        assert (dut.counter === '0)      else $error ("counter reset mismatch %0d", dut.counter);
        assert (dut.RDADDR  === '0)      else $error ("RDADDR reset mismatch %0d", dut.RDADDR);
        assert (dut.WREN    === '0)      else $error ("WREN reset mismatch %0b", dut.WREN);
        assert (dut.RDEN    === '0)      else $error ("RDEN reset mismatch %0b", dut.RDEN);
        assert (dut.control === CAPTURE) else $error ("control reset mismatch: got %s (%0d)", dut.control.name(), dut.control);
        assert (dout        === '0)      else $error ("DOUT reset mismatch %0d", dout);
        assert (pvalid      === '0)      else $error ("parse valid signal reset mismatch %0d", pvalid);
        assert (fend        === '0)      else $error ("frame end signal reset mismatch %0d", fend);
    end else if (rstn) begin
        // — Checks for valid signals during CAPTURE —
        if (dut.control === CAPTURE || $past(dut.control === CAPTURE && tvalid && tlast && tuser)) begin
            assert (dut.control === CAPTURE) else $error ("Bad frame caused control to leave CAPTURE");
            assert (dut.WREN    === '1)      else $error ("write enable capture mismatch %0b", dut.WREN);
            assert (dut.RDEN    === '0)      else $error ("read enable capture mismatch %0b", dut.RDEN);
            if ($past(dut.control === CAPTURE))
                assert (fend    === '0)      else $error ("Frame end signal shouldn't activate during capture %0d", fend);
        end
        
        if ($past(dut.control === INSPECT && dut.RDADDR === dut.counter - 1)) begin
            assert (dut.control === CAPTURE) else $error ("Control didn't switch to CAPTURE after reading frames");
            assert (dut.WREN    === '1)      else $error ("write enable capture mismatch %0b", dut.WREN);
            assert (dut.RDEN    === '0)      else $error ("read enable capture mismatch %0b", dut.RDEN);
            assert (fend        === '1)      else $error ("Frame end signal didn't activate after reading frames %0d", fend);
        end
        
        // — Checks for valid signals during INSPECT —
        if (dut.control === INSPECT || $past(dut.control === CAPTURE && tvalid && tlast && !tuser)) begin
            assert (dut.control === INSPECT) else $error ("Control didn't switch to INSPECT after capturing frames");
            assert (dut.WREN    === '0)      else $error ("write enable inspect mismatch %0b", dut.WREN);
            assert (dut.RDEN    === '1)      else $error ("read enable inspect mismatch %0b", dut.RDEN);
            assert (fend        === '0)      else $error ("Frame end signal shouldn't activate while reading frames %0d", fend);
        end

        // — BRAM Read Logic —
        if ($past(dut.RDEN && dut.control === INSPECT)) begin
            assert (dut.parse_valid === '1)                          else $error ("Parse valid should be high while reading %0d", dut.parse_valid);
            assert (dut.DOUT        === $past(dut.BRAM[dut.RDADDR])) else $error ("DOUT is reading from the wrong address %h %0d", dut.DOUT, dut.RDADDR);
            
            if ($past(dut.RDADDR === dut.counter - 1)) 
                assert (dut.RDADDR === '0)                       else $error ("Read pointer should reset after finished reading from BRAM %0d", dut.RDADDR);
            else 
                assert (dut.RDADDR === $past(dut.RDADDR + 1'b1)) else $error ("Read point should be incrementing after every successfull read %0d", dut.RDADDR);
        end else 
            assert (dut.parse_valid === '0)                      else $error ("Parse valid should be low while not reading %0d", dut.parse_valid);
                     
        // — BRAM Write Logic —
        if ($past(tvalid)) begin
            if ($past(dut.control === CAPTURE && tlast && tuser)) begin
                assert (dut.counter === '0) else $error ("Counter should reset after last valid frame");
                assert (dut.WRADDR  === '0) else $error ("Write pointer should reset after last valid frame");
            end else begin
                if ($past(dut.WREN && dut.control == CAPTURE)) begin
                    assert (dut.BRAM[$past(dut.WRADDR)] === $past({dut.DIN, dut.DINP})) else $error ("Wrong data stored in BRAM %h %h %0d", dut.DIN, dut.DINP, dut.WRADDR);
                    assert (dut.counter                 === $past(dut.counter + 1'b1))  else $error ("Counter didn't update %0d", dut.counter);
                    assert (dut.WRADDR                  === $past(dut.WRADDR  + 1'b1))  else $error ("Write pointer didn't increment %0d", dut.WRADDR);
                end
            end
        end
        if ($past(dut.control == INSPECT && dut.RDADDR == dut.counter - 1)) begin
            assert (dut.counter === '0) else $error ("Counter should reset after Read has finished %0d", dut.counter);
            assert (dut.WRADDR  === '0) else $error ("Write pointer should reset after read is finished %0d", dut.WRADDR);
        end
    end
end
endmodule
