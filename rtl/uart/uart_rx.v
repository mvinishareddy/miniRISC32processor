`timescale 1ns / 1ps
// 8N1 UART receiver. One clock pulse on data_valid for every correctly framed byte.
// rx_pin is asynchronous: the input passes through a two-flop synchronizer.
module uart_rx #(
    parameter integer CLKS_PER_BIT = 868
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       rx_pin,
    output reg [7:0] data_out,
    output reg       data_valid
);
    localparam [1:0] IDLE = 2'd0, START = 2'd1,
                     DATA = 2'd2, STOP = 2'd3;
    reg [1:0] state;
    reg [15:0] clock_count;
    reg [2:0] bit_number;
    reg [7:0] shift_reg;
    reg rx_meta, rx_sync;

    always @(posedge clk) begin
        if (rst) begin
            rx_meta <= 1'b1;
            rx_sync <= 1'b1;
        end else begin
            rx_meta <= rx_pin;
            rx_sync <= rx_meta;
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            clock_count <= 16'd0;
            bit_number <= 3'd0;
            shift_reg <= 8'd0;
            data_out <= 8'd0;
            data_valid <= 1'b0;
        end else begin
            data_valid <= 1'b0;
            case (state)
                IDLE: begin
                    clock_count <= 16'd0;
                    if (!rx_sync) begin
                        clock_count <= (CLKS_PER_BIT / 2) - 1;
                        state <= START;
                    end
                end
                START: begin
                    if (clock_count == 0) begin
                        if (!rx_sync) begin
                            clock_count <= CLKS_PER_BIT - 1;
                            bit_number <= 3'd0;
                            state <= DATA;
                        end else begin
                            state <= IDLE; // reject a short glitch
                        end
                    end else clock_count <= clock_count - 1'b1;
                end
                DATA: begin
                    if (clock_count == 0) begin
                        shift_reg[bit_number] <= rx_sync;
                        clock_count <= CLKS_PER_BIT - 1;
                        if (bit_number == 3'd7)
                            state <= STOP;
                        else
                            bit_number <= bit_number + 1'b1;
                    end else clock_count <= clock_count - 1'b1;
                end
                STOP: begin
                    if (clock_count == 0) begin
                        if (rx_sync) begin
                            data_out <= shift_reg;
                            data_valid <= 1'b1;
                        end
                        state <= IDLE;
                    end else clock_count <= clock_count - 1'b1;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
