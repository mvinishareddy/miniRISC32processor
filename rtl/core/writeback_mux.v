`timescale 1ns / 1ps
// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047

module writeback_mux (
    input [31:0] alu_result,
    input [31:0] mem_read_data,
    input [31:0] mul_result,
    input [1:0] wb_sel,
    output reg [31:0] wb_data
);
    always @(*) begin
        case (wb_sel)
            2'b00: wb_data = alu_result;
            2'b01: wb_data = mem_read_data;
            2'b10: wb_data = mul_result;
            default: wb_data = alu_result;
        endcase
    end
endmodule
