`timescale 1ns / 1ps
// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047
module immediate_extension_logic (
    input [31:0] instr,
    input [1:0] imm_sel,
    output reg [31:0] imm_ext
);
    always @(*) begin
        case (imm_sel)
            2'b00: imm_ext = {{18{instr[13]}}, instr[13:0]};
            2'b01: imm_ext = {18'b0, instr[13:0]};
            2'b10: imm_ext = {instr[17:0], 14'b0};
            2'b11: imm_ext = {{6{instr[25]}}, instr[25:0]};
        endcase
    end
endmodule
