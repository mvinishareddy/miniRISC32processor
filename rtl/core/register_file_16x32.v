`timescale 1ns / 1ps
// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047
module register_file_16x32 (
    input clk,
    input rst,
    input we,
    input [3:0] raddr1,
    input [3:0] raddr2,
    input [3:0]  waddr,
    input [31:0] wdata,
    output [31:0] rdata1,
    output [31:0] rdata2
);
    reg [31:0] regs [0:15];
    integer i;
    initial for (i = 0; i < 16; i = i + 1) regs[i] = 32'd0;

    always @(posedge clk)
        if (rst) begin
            for (i = 0; i < 16; i = i + 1) regs[i] <= 32'd0;
        end else if (we && waddr != 4'd0) regs[waddr] <= wdata;

    assign rdata1 = (raddr1 == 4'd0) ? 32'd0 : regs[raddr1];
    assign rdata2 = (raddr2 == 4'd0) ? 32'd0 : regs[raddr2];
endmodule
