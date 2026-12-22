`timescale 1ns / 1ps
// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047

module pc_select_logic (
    input [31:0] pc,
    input [31:0] imm_ext,
    input branch_taken,
    input pc_hold,
    output [31:0] pc_plus1,
    output [31:0] branch_target,
    output [31:0] next_pc
);
    assign pc_plus1 = pc + 32'd1;
    assign branch_target = pc_plus1 + imm_ext;
    assign next_pc = pc_hold ? pc : branch_taken ? branch_target : pc_plus1;
endmodule
