import ethernet_pkg::*;
module ethernet_parser(
    input i_clk,
    input i_rst_n,
    input [DATA_WIDTH+BYTE-1:0] i_packet,
    input                       i_parse_valid,
    input                       i_frame_end
);

typedef struct packed {
    logic [(BYTE*6)-1:0] dst_addr;
    logic [(BYTE*6)-1:0] src_addr;
    logic [(BYTE*2)-1:0] len_type;
    logic [(BYTE*1500)-1:0] data;
    logic [(BYTE*46)  -1:0] pad; // ensures frame length is at least 64 bytes
    logic [(BYTE*4)   -1:0] fcs;
} frame_t;

parse_control_t control;
state_control_t state;
frame_t frame;

localparam int FRAME_BYTES = $bits(frame) / BYTE;

logic [$clog2(1522)-1:0] counter;


always_ff @(posedge i_clk) begin
    if (!i_rst_n) begin
        counter <= 0;
        state   <= DST_ADDR;
    end else begin
        
    end
end



endmodule