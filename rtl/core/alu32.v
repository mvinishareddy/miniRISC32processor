`timescale 1ns / 1ps
// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047

module alu32 (
    input [31:0] a,
    input [31:0] b,
    input [3:0] alu_op,
    output reg [31:0] y,
    output zero
);
localparam ALU_ADD=4'd0, ALU_SUB=4'd1, ALU_AND=4'd2, ALU_OR=4'd3, ALU_XOR=4'd4, ALU_NOR=4'd5, ALU_NOT=4'd6, ALU_SLL=4'd7, ALU_SRL=4'd8, ALU_SRA=4'd9, ALU_SLT=4'd10, ALU_SGT=4'd11, ALU_PASSB=4'd12, ALU_PASSA=4'd13;
wire [4:0] shamt = b[4:0];
always @(*) begin
    case (alu_op)
        ALU_ADD: y = a + b;
        ALU_SUB: y = a - b;
        ALU_AND: y = a & b;
        ALU_OR: y = a | b;
        ALU_XOR: y = a ^ b;
        ALU_NOR: y = ~(a | b);
        ALU_NOT: y = ~a;
        ALU_SLL: y = a << shamt;
        ALU_SRL: y = a >> shamt;
        ALU_SRA: y = $signed(a) >>> shamt;
        ALU_SLT: y = ($signed(a) <  $signed(b)) ? 32'd1 : 32'd0;
        ALU_SGT: y = ($signed(a) >  $signed(b)) ? 32'd1 : 32'd0;
        ALU_PASSB: y = b;
        ALU_PASSA: y = a;
        default: y = 32'd0;
  endcase
end
assign zero = (y == 32'd0);
endmodule

