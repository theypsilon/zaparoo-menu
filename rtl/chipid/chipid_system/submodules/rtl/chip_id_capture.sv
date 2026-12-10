`default_nettype none

module chip_id_capture #(
    parameter integer STARTUP_DELAY_CYCLES = 100000,
    parameter integer RESET_HOLD_CYCLES    = 16,
    parameter integer READY_TIMEOUT_CYCLES = 100000000
) (
    input  wire        clk,
    input  wire        reset_n,

    output wire        chip_id_ip_reset,
    input  wire        chip_id_ip_data_valid,
    input  wire [63:0] chip_id_ip_value,

    output wire        ready,
    output wire        error,
    output reg  [63:0] chip_id
);

    localparam [2:0] STATE_STARTUP_DELAY = 3'd0;
    localparam [2:0] STATE_RESET_IP      = 3'd1;
    localparam [2:0] STATE_WAIT_VALID    = 3'd2;
    localparam [2:0] STATE_READY         = 3'd3;
    localparam [2:0] STATE_ERROR         = 3'd4;

    localparam integer STARTUP_DELAY_LAST = (STARTUP_DELAY_CYCLES < 1) ? 0 : STARTUP_DELAY_CYCLES - 1;
    localparam integer RESET_HOLD_LAST    = (RESET_HOLD_CYCLES    < 1) ? 0 : RESET_HOLD_CYCLES    - 1;
    localparam integer READY_TIMEOUT_LAST = (READY_TIMEOUT_CYCLES < 1) ? 0 : READY_TIMEOUT_CYCLES - 1;

    reg [2:0] state;

    reg [31:0] startup_count;
    reg [31:0] reset_count;
    reg [31:0] timeout_count;

    wire invalid_chip_id =
        (chip_id_ip_value == 64'h0000_0000_0000_0000) ||
        (chip_id_ip_value == 64'hffff_ffff_ffff_ffff);

    assign chip_id_ip_reset = (state == STATE_RESET_IP);
    assign ready            = (state == STATE_READY);
    assign error            = (state == STATE_ERROR);

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state         <= STATE_STARTUP_DELAY;
            startup_count <= 32'd0;
            reset_count   <= 32'd0;
            timeout_count <= 32'd0;
            chip_id       <= 64'h0000_0000_0000_0000;
        end else begin
            case (state)
                STATE_STARTUP_DELAY: begin
                    reset_count   <= 32'd0;
                    timeout_count <= 32'd0;

                    if (startup_count >= STARTUP_DELAY_LAST) begin
                        startup_count <= 32'd0;
                        state         <= STATE_RESET_IP;
                    end else begin
                        startup_count <= startup_count + 32'd1;
                    end
                end

                STATE_RESET_IP: begin
                    startup_count <= 32'd0;
                    timeout_count <= 32'd0;

                    if (reset_count >= RESET_HOLD_LAST) begin
                        reset_count <= 32'd0;
                        state       <= STATE_WAIT_VALID;
                    end else begin
                        reset_count <= reset_count + 32'd1;
                    end
                end

                STATE_WAIT_VALID: begin
                    if (chip_id_ip_data_valid) begin
                        timeout_count <= 32'd0;

                        if (invalid_chip_id) begin
                            state <= STATE_ERROR;
                        end else begin
                            chip_id <= chip_id_ip_value;
                            state   <= STATE_READY;
                        end
                    end else if (timeout_count >= READY_TIMEOUT_LAST) begin
                        timeout_count <= 32'd0;
                        state         <= STATE_ERROR;
                    end else begin
                        timeout_count <= timeout_count + 32'd1;
                    end
                end

                STATE_READY: begin
                    state <= STATE_READY;
                end

                STATE_ERROR: begin
                    state <= STATE_ERROR;
                end

                default: begin
                    state         <= STATE_ERROR;
                    startup_count <= 32'd0;
                    reset_count   <= 32'd0;
                    timeout_count <= 32'd0;
                end
            endcase
        end
    end

endmodule

`default_nettype wire
