package ethernet_pkg;

localparam int BYTE      = 8;
localparam int DATA_WIDTH = 64;
localparam int ENTRIES   = 256;

typedef enum logic {CAPTURE, INSPECT} packet_control_t;
typedef enum logic {LENGTH, TYPE} parse_control_t;    // controls wither LEN_TYPE is length or type
typedef enum logic [2:0] {DST_ADDR, SRC_ADDR, LEN_TYPE, DATA, PAD, FCS} state_control_t;

endpackage