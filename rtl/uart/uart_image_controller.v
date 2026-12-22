`timescale 1ns / 1ps
// UART protocol controller for the MiniRISC image result (adapted from the TA's
// uart_accumulator_controller; uart_rx.v / uart_tx.v are the TA's files, unchanged).
//
// Host sends  'Q' (0x51).
// FPGA waits until MiniRISC has executed HALT (core_done = 1), then replies with
//     'R' (0x52)  followed by 36 bytes = filtered pixels O00 O01 ... O55 (row-major).
// Pixel k is read from data BRAM word 64+k through the core's read-back port.
// One command at a time; unknown bytes are ignored.
module uart_image_controller(
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] rx_data,
    input  wire       rx_valid,
    input  wire       tx_busy,
    input  wire       tx_done,
    input  wire       core_done,
    output wire [5:0] rd_addr,
    input  wire [7:0] rd_data,
    output wire [7:0] tx_data,
    output wire       tx_start
);
    localparam [2:0] S_IDLE = 3'd0, S_WAIT_DONE = 3'd1, S_ADDR = 3'd2,
                     S_READ = 3'd3, S_SEND = 3'd4, S_WAIT_TX = 3'd5;
    reg [2:0] st;
    reg [5:0] idx;
    reg [1:0] wcnt;
    reg [7:0] txb;
    reg       is_hdr;

    assign rd_addr  = idx;
    assign tx_data  = txb;
    assign tx_start = (st == S_SEND) && !tx_busy;

    always @(posedge clk) begin
        if (rst) begin
            st <= S_IDLE; idx <= 6'd0; wcnt <= 2'd0; txb <= 8'd0; is_hdr <= 1'b0;
        end else begin
            case (st)
                S_IDLE:      if (rx_valid && rx_data == 8'h51) st <= S_WAIT_DONE;
                S_WAIT_DONE: if (core_done) begin
                                 is_hdr <= 1'b1; txb <= 8'h52; idx <= 6'd0; st <= S_SEND;
                             end
                S_ADDR:      begin wcnt <= 2'd0; st <= S_READ; end       // rd_addr = idx is now stable
                S_READ:      begin                                        // wait for BRAM read latency
                                 wcnt <= wcnt + 1'b1;
                                 if (wcnt == 2'd2) begin txb <= rd_data; st <= S_SEND; end
                             end
                S_SEND:      if (!tx_busy) st <= S_WAIT_TX;               // tx_start fires on this edge
                S_WAIT_TX:   if (tx_done) begin
                                 if (is_hdr) begin is_hdr <= 1'b0; st <= S_ADDR; end
                                 else if (idx == 6'd35) st <= S_IDLE;
                                 else begin idx <= idx + 1'b1; st <= S_ADDR; end
                             end
                default:     st <= S_IDLE;
            endcase
        end
    end
endmodule
