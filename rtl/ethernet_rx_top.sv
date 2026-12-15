import ethernet_pkg::*;
module ethernet_top(
    input logic i_clk,
    input logic i_rst_n,

    input logic [DATA_WIDTH-1:0]      rx_axis_tdata,  // AXI4-Stream Data
    input logic [BYTE     -1:0]       rx_axis_tkeep,  // AXI4-Stream Data control
    input logic                       rx_axis_tvalid, // AXI4-Stream Data valid
    input logic                       rx_axis_tuser,  // AXI4-Stream Sideband interface
    input logic                       rx_axis_tlast  // AXI4-Stream End of packet signal
);
wire [DATA_WIDTH+BYTE-1:0] w_packet;
wire                       w_pvalid;
wire                       w_frame_end;

packet_capture i1(.*,
                  .rx_core_clk(i_clk), 
                  .rx_rst_n(i_rst_n),
                  .DOUT(w_packet),
                  .parse_valid(w_pvalid),
                  .frame_end(w_frame_end)
                  );
ethernet_parser i2(.*, 
                   .i_packet(w_packet), 
                   .i_parse_valid(w_pvalid),
                   .i_frame_end(w_frame_end));
                
endmodule
 