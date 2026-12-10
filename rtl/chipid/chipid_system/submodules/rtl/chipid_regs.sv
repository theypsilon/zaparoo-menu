`default_nettype none

module chipid_regs #(
    parameter [31:0] MAGIC    = 32'h4348_4944,
    parameter [31:0] VERSION  = 32'h0001_0000,
    parameter [31:0] BUILD_ID = 32'h0000_0000
) (
    input  wire [2:0]  avs_address,
    input  wire        avs_write,
    input  wire [31:0] avs_writedata,
    output reg  [31:0] avs_readdata,
    output wire        avs_waitrequest,

    input  wire        ready,
    input  wire        error,
    input  wire [63:0] chip_id
);

    localparam [2:0] ADDR_MAGIC    = 3'h0;
    localparam [2:0] ADDR_VERSION  = 3'h1;
    localparam [2:0] ADDR_STATUS   = 3'h2;
    localparam [2:0] ADDR_ID_LO    = 3'h3;
    localparam [2:0] ADDR_ID_HI    = 3'h4;
    localparam [2:0] ADDR_ID_XOR   = 3'h5;
    localparam [2:0] ADDR_BUILD_ID = 3'h6;

    wire [31:0] status_word = {30'd0, error, ready};
    wire [31:0] id_lo       = chip_id[31:0];
    wire [31:0] id_hi       = chip_id[63:32];
    wire [31:0] id_xor      = id_lo ^ id_hi ^ MAGIC;

    assign avs_waitrequest = 1'b0;

    always @* begin
        case (avs_address)
            ADDR_MAGIC:    avs_readdata = MAGIC;
            ADDR_VERSION:  avs_readdata = VERSION;
            ADDR_STATUS:   avs_readdata = status_word;
            ADDR_ID_LO:    avs_readdata = ready ? id_lo : 32'h0000_0000;
            ADDR_ID_HI:    avs_readdata = ready ? id_hi : 32'h0000_0000;
            ADDR_ID_XOR:   avs_readdata = ready ? id_xor : 32'h0000_0000;
            ADDR_BUILD_ID: avs_readdata = BUILD_ID;
            default:       avs_readdata = 32'h0000_0000;
        endcase
    end

endmodule

`default_nettype wire
