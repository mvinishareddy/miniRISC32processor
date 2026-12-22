`timescale 1ns / 1ps

// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047

module instruction_decoder (
    input [31:0] instr,
    output [3:0] rd, rs1, rs2,
    output reg [1:0] imm_sel,
    output reg alu_src_b,
    output reg [3:0] alu_op,
    output reg reg_write,
    output reg mem_read,
    output reg mem_write,
    output reg [1:0] wb_sel,
    output reg [2:0] br_type,
    output reg halt,
    output reg is_mul
);
    assign rd = instr[25:22];
    assign rs1 = instr[21:18];
    assign rs2 = instr[17:14];
    wire [5:0] opcode = instr[31:26];

    always @(*) begin
        imm_sel=2'b00; alu_src_b=1'b0; alu_op=4'd0; reg_write=1'b0;
        mem_read=1'b0; mem_write=1'b0; wb_sel=2'b00; br_type=3'd0; halt=1'b0; is_mul=1'b0;
        case (opcode)
            6'b000000: ; 
            6'b000001: halt = 1'b1; 
            // R-type
            6'b000010: begin alu_op=4'd0; reg_write=1; end 
            6'b000011: begin alu_op=4'd1; reg_write=1; end 
            6'b000100: begin alu_op=4'd2; reg_write=1; end 
            6'b000101: begin alu_op=4'd3; reg_write=1; end 
            6'b000110: begin alu_op=4'd4; reg_write=1; end 
            6'b000111: begin alu_op=4'd5; reg_write=1; end 
            6'b001000: begin alu_op=4'd6; reg_write=1; end 
            6'b001001: begin alu_op=4'd7; reg_write=1; end 
            6'b001010: begin alu_op=4'd8; reg_write=1; end 
            6'b001011: begin alu_op=4'd9; reg_write=1; end 
            6'b001100: begin alu_op=4'd10; reg_write=1; end 
            6'b001101: begin alu_op=4'd11; reg_write=1; end 
            6'b001110: begin alu_op=4'd13; reg_write=1; end 
            6'b001111: begin reg_write=1; wb_sel=2'b10; is_mul=1; end 
            // I-type
            6'b010000: begin alu_op=4'd0; alu_src_b=1; imm_sel=2'b00; reg_write=1; end 
            6'b010001: begin alu_op=4'd1; alu_src_b=1; imm_sel=2'b00; reg_write=1; end 
            6'b010010: begin alu_op=4'd2; alu_src_b=1; imm_sel=2'b01; reg_write=1; end 
            6'b010011: begin alu_op=4'd3; alu_src_b=1; imm_sel=2'b01; reg_write=1; end 
            6'b010100: begin alu_op=4'd4; alu_src_b=1; imm_sel=2'b01; reg_write=1; end 
            6'b010101: begin alu_op=4'd7; alu_src_b=1; imm_sel=2'b01; reg_write=1; end 
            6'b010110: begin alu_op=4'd8; alu_src_b=1; imm_sel=2'b01; reg_write=1; end 
            6'b011000: begin alu_op=4'd10; alu_src_b=1; imm_sel=2'b00; reg_write=1; end 
            6'b011001: begin alu_op=4'd12; alu_src_b=1; imm_sel=2'b10; reg_write=1; end 
            
            6'b100000: begin alu_op=4'd0; alu_src_b=1; imm_sel=2'b00; mem_read=1;  wb_sel=2'b01; reg_write=1; end 
            6'b100001: begin alu_op=4'd0; alu_src_b=1; imm_sel=2'b00; mem_write=1; end // ST
           
            6'b101000: br_type = 3'd1; 
            6'b101001: br_type = 3'd2; 
            6'b101010: br_type = 3'd3; 
            6'b101011: br_type = 3'd4; 
            6'b101100: br_type = 3'd5; 
            6'b101101: br_type = 3'd6; 
            6'b101110: begin br_type = 3'd7; imm_sel = 2'b11; end 
            default: ; 
        endcase
    end
endmodule
