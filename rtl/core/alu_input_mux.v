`timescale 1ns/1ps
// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047
module alu_input_mux (
input [31:0] reg_b,
input [31:0] imm_ext,
input alu_src_b,
output [31:0] alu_b
);
assign alu_b = alu_src_b ? imm_ext : reg_b;
endmodule
