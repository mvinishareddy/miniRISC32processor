`timescale 1ns / 1ps
// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047
module branch_unit (
    input [31:0] a,
    input [31:0] b,
    input [2:0] br_type,
    output reg branch_taken
);
    always @(*) begin
        case (br_type)
            3'd1: branch_taken = (a == 32'd0);
            3'd2: branch_taken = (a != 32'd0);
            3'd3: branch_taken = a[31];
            3'd4: branch_taken = ~a[31];
            3'd5: branch_taken = (a == b);
            3'd6: branch_taken = (a != b);
            3'd7: branch_taken = 1'b1;
            default: branch_taken = 1'b0;
        endcase
    end
endmodule
