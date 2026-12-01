module ethernet_rx_top_tb;
timeunit 1ns; timeprecision 1ps;

import ethernet_pkg::*;

logic clk;

ethernet_top dut (.clk(i_clk),
                  .rstn(i_rst_n),
                  .)




initial begin
    clk              = '0;
    forever #3.2 clk = ~clk;
end

endmodule