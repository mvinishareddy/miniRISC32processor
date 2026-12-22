`timescale 1ns / 1ps
// 8N1 UART transmitter; start is accepted while busy==0.
// tx_done is a one-clock pulse at the end of the stop bit.
module uart_tx #(
    parameter integer CLKS_PER_BIT = 868
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [7:0] data_in,
    output reg        tx_pin,
    output reg        busy,
    output reg        tx_done
);
    localparam [1:0] IDLE = 2'd0, START = 2'd1,
                     DATA = 2'd2, STOP = 2'd3;
    reg [1:0] state;
    reg [15:0] clock_count;
    reg [2:0] bit_number;
    reg [7:0] buffer;

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            tx_pin <= 1'b1;
            busy <= 1'b0;
            tx_done <= 1'b0;
            clock_count <= 16'd0;
            bit_number <= 3'd0;
            buffer <= 8'd0;
        end else begin
            tx_done <= 1'b0;
            case (state)
                IDLE: begin
                    tx_pin <= 1'b1;
                    busy <= 1'b0;
                    if (start) begin
                        buffer <= data_in;
                        bit_number <= 3'd0;
                        clock_count <= CLKS_PER_BIT - 1;
                        tx_pin <= 1'b0;
                        busy <= 1'b1;
                        state <= START;
                    end
                end
                START: begin
                    if (clock_count == 0) begin
                        tx_pin <= buffer[0];
                        clock_count <= CLKS_PER_BIT - 1;
                        state <= DATA;
                    end else clock_count <= clock_count - 1'b1;
                end
                DATA: begin
                    if (clock_count == 0) begin
                        clock_count <= CLKS_PER_BIT - 1;
                        if (bit_number == 3'd7) begin
                            tx_pin <= 1'b1;
                            state <= STOP;
                        end else begin
                            bit_number <= bit_number + 1'b1;
                            tx_pin <= buffer[bit_number + 1'b1];
                        end
                    end else clock_count <= clock_count - 1'b1;
                end
                STOP: begin
                    if (clock_count == 0) begin
                        tx_pin <= 1'b1;
                        busy <= 1'b0;
                        tx_done <= 1'b1;
                        state <= IDLE;
                    end else clock_count <= clock_count - 1'b1;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
