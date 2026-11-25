// =====================================================
//  Captures packets from Rx MAC outputs into SDP BRAM
// =====================================================
import ethernet_pkg::*;     // wildcard import ethernet_pkg

module packet_capture(
    // 156.25 MHz for 64-bit 10G
    input logic                        rx_core_clk,    // Clock controls RXAXI, bram - RDCLK, bram - WRCLK
    input logic                        rx_rst_n,
//  input logic                        RDCLK,          // Port A
//  input logic                        WRCLK,          // Port B

    input logic [DATA_WIDTH-1:0]       rx_axis_tdata,  // AXI4-Stream Data
    input logic [BYTE     -1:0]        rx_axis_tkeep,  // AXI4-Stream Data control
    input logic                        rx_axis_tvalid, // AXI4-Stream Data valid
    input logic                        rx_axis_tuser,  // AXI4-Stream Sideband interface
    input logic                        rx_axis_tlast,  // AXI4-Stream End of packet signal

    output logic [DATA_WIDTH+BYTE-1:0] DOUT,
    output logic                       parse_valid,    // for ethernet parse module
    output logic                       frame_end
);

// ====================================
// untethical to make these all caps
// ====================================


// —— SDP BRAM (RAMB36E2)  256 • 72 ——
logic [DATA_WIDTH+BYTE-1 :0] BRAM [ENTRIES-1:0]; // 64 Data bits + 8 validity bids
logic                       RDEN;               // Port A Enable (active-High)
logic                       WREN;               // Port B Enable (active-High)
//logic                     REGCEA;             // Register enable (active-High) - optional
logic                       RSTRAM;             // Forces data output latches to contain value SRVAL
//logic                     DO_REG;             // Optional output register
//logic [35               :0] SRVAL_A; 
//logic [35               :0] SRVAL_B;
logic [$clog2(ENTRIES)-1:0] WRADDR;             // Write pointer
logic [$clog2(ENTRIES)-1:0] RDADDR;             // Read  pointer
logic [DATA_WIDTH-1      :0] DIN;        
logic [BYTE-1           :0] DINP;               // DIN Parity
//logic [BYTE-1           :0] DOUTP;              // DOUT Parity
//logic                       RDADDREN;           // Low = Hold, High = set
//logic                       WRADDREN;           // Low = Hold, High = set   
//logic                       SLEEP;              // Takes two clock cycles to wakeup. 

assign DIN    = rx_axis_tdata;
assign DINP   = rx_axis_tkeep;
assign RSTRAM = !rx_rst_n;

// NOTE: Capture, then Insepct. (Write to mem first, then Inspect from mem)
packet_control_t control;

logic [$clog2(ENTRIES + 1) - 1:0] counter; // Need extra bit for 256

// —— Write Procedural Block ——
always_ff @(posedge rx_core_clk) begin
    if (!rx_rst_n) begin
        WRADDR   <= '0;
        counter  <= '0;
    end else begin
        // —— Write logic for BRAM ——
        if (rx_axis_tvalid) begin
            if (WREN && (control == CAPTURE)) begin
                BRAM[WRADDR] <= {DIN, DINP};
                counter <= counter + 1'b1;
                WRADDR  <= WRADDR  + 1;
            end

            if (control == CAPTURE && rx_axis_tlast && rx_axis_tuser) begin
                counter <= '0;
                WRADDR  <= '0;
            end 
        end 
        if (control == INSPECT && RDADDR == counter - 1) begin
            counter <= '0;
            WRADDR  <= '0;
        end
    end
end

// - Check validity of data before reading from BRAM
// - DOUTP not necessary for output??? remove remove
// - output a 8 byte DOUT that has 0's for the invalid bytes based on DINP

// —— Read Procedural Block ——

/* Send to parsing module
logic [DATA_WIDTH     -1:0] dout_comb;    // dout of comb
logic                      read_valid;


logic [DATA_WIDTH+BYTE-1:0] read_word;    // BRAM word we're currently iterating through
int i;                                   // 2 state, 32 bit
int rx_index;                            // index through DIN bits

// Checks parity bits against bytes in parallel
always_comb begin
    dout_comb = '0;
    rx_index  = '0;
    
    for (i = 0; i < BYTE; i++) begin
        rx_index = rx_index + 32'd8;

        // If parity is high, insert first byte, if not, insert a byte of zero
        dout_comb[i*8 +: 8] = read_word[i] ? read_word[rx_index +: 8] : 8'h0; 
    end
ends
*/

always_ff @(posedge rx_core_clk) begin
    if (!rx_rst_n) begin
        RDADDR      <= '0;
        DOUT        <= '0;
        parse_valid <=  0;
    end else begin
        // —— Read logic for BRAM ——
        parse_valid <= 1'b0;
        if (RDEN && (control == INSPECT)) begin
            if (RDADDR == counter - 1)  // If read everything in BRAM, reset
                RDADDR     <= '0;
            else             
                RDADDR     <= RDADDR + 1'b1;

            DOUT        <= BRAM[RDADDR];
            parse_valid <= 1'b1;
            

        end
    end
end

// —— Control: Capture | Inspect Procedural Block ——
always_comb begin
    if (!rx_rst_n) begin
        WREN = 0;
        RDEN = 0;
    end else begin
        case (control)
            CAPTURE : begin // Only Write when Frame Capture
                WREN = 1;
                RDEN = 0;
            end
      
            INSPECT : begin // Only Read when Inspecting Frame
                WREN = 0;
                RDEN = 1;
            end
        endcase;
    end
end

always_ff @(posedge rx_core_clk) begin
    if (!rx_rst_n) begin
        control   <= CAPTURE; // Default Capture to overwrite into bram
        frame_end <= 0;
    end else begin
        frame_end <= 0;
        if (control == CAPTURE && 
            rx_axis_tvalid     && 
            rx_axis_tlast      && 
            rx_axis_tuser) begin // checks if bad frame

            control <= CAPTURE;
        end else begin
            // after last packet comes and user is deasserted, switch to read
            if (control == CAPTURE && rx_axis_tlast && 
                !rx_axis_tuser && rx_axis_tvalid) 

                control <= INSPECT;

            // if inspect has read all the memory, switch to capture
            if (control == INSPECT && RDADDR == counter - 1) begin
                control   <= CAPTURE;
                frame_end <= 1'b1;
            end
        end
    end
end

endmodule


// TODO
// Read and write simultaneously at the same time
