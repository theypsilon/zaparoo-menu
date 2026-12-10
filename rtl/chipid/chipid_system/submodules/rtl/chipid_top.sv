`default_nettype none

module chipid_top #(
    parameter integer STARTUP_DELAY_CYCLES = 100000,
    parameter integer RESET_HOLD_CYCLES    = 16,
    parameter integer READY_TIMEOUT_CYCLES = 100000000,
    parameter [31:0]  BUILD_ID             = 32'h0000_0000
) (
    input  wire        clk_100,
    input  wire        reset_n,

    input  wire [2:0]  avs_address,
    input  wire        avs_read,
    input  wire        avs_write,
    input  wire [31:0] avs_writedata,
    output wire [31:0] avs_readdata,
    output wire        avs_waitrequest
);

    wire        ip_reset;
    wire        ip_data_valid;
    wire [63:0] ip_chip_id;

    wire        capture_ready;
    wire        capture_error;
    wire [63:0] captured_chip_id;

`ifdef CHIPID_USE_DUMMY_ID
    assign ip_data_valid = 1'b1;
    assign ip_chip_id    = 64'h0123_4567_89ab_cdef;
`else
    unique_chip_id unique_chip_id_inst (
        .clkin      (clk_100),
        .reset      (ip_reset),
        .data_valid (ip_data_valid),
        .chip_id    (ip_chip_id)
    );
`endif

    chip_id_capture #(
        .STARTUP_DELAY_CYCLES (STARTUP_DELAY_CYCLES),
        .RESET_HOLD_CYCLES    (RESET_HOLD_CYCLES),
        .READY_TIMEOUT_CYCLES (READY_TIMEOUT_CYCLES)
    ) capture_inst (
        .clk                   (clk_100),
        .reset_n               (reset_n),
        .chip_id_ip_reset      (ip_reset),
        .chip_id_ip_data_valid (ip_data_valid),
        .chip_id_ip_value      (ip_chip_id),
        .ready                 (capture_ready),
        .error                 (capture_error),
        .chip_id               (captured_chip_id)
    );

    chipid_regs #(
        .BUILD_ID (BUILD_ID)
    ) regs_inst (
        .avs_address     (avs_address),
        .avs_write       (avs_write),
        .avs_writedata   (avs_writedata),
        .avs_readdata    (avs_readdata),
        .avs_waitrequest (avs_waitrequest),
        .ready           (capture_ready),
        .error           (capture_error),
        .chip_id         (captured_chip_id)
    );

endmodule

`default_nettype wire
