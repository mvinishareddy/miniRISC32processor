`timescale 1ns / 1ps

// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047

module mul_unit (
    input clk,
    input rst,
    input start,        
    input [3:0] dest_in,      
    input [31:0] op_a,         
    input [31:0] op_b,         
    output busy,
    output done,
    output [31:0] result,       
    output [3:0] dest,         
    output [63:0] product
);
    reg [3:0] mul_dest_reg;
    always @(posedge clk)
        if (rst) mul_dest_reg <= 4'd0;
        else if (start) mul_dest_reg <= dest_in;

    fast_booth_multiplier_32 u_booth (.clk(clk), .reset(rst), .start(start),
        .multiplicand(op_a), .multiplier(op_b),
        .product(product), .busy(busy), .done(done));

    assign result = product[31:0];
    assign dest = mul_dest_reg;
endmodule
