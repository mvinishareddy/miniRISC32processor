`timescale 1ns / 1ps
// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047
module instruction_bram_rom #(
    parameter ADDR_W = 10,
    parameter INIT_FILE = "program_2a.mem"
)(
    input clk,
    input [ADDR_W-1:0] addr,
    output reg [31:0] instr
);
    (* rom_style = "block" *) reg [31:0] mem [0:(1<<ADDR_W)-1];
    initial begin
        instr = 32'd0;
        $readmemh(INIT_FILE, mem);
    end
    always @(posedge clk)
        instr <= mem[addr];
endmodule
