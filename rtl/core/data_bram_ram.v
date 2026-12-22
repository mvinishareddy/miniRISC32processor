`timescale 1ns / 1ps
// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047
// Data BRAM: 256 x 32.
//   Port A : processor port (LD / ST), read-first, enable controlled by the control unit.
//   Port B : read-only read-back port (used by the UART wrapper / testbench to read the
//            filtered image). It never writes, so the processor program is untouched.

module data_bram_ram #(
    parameter ADDR_W = 8,
    parameter INIT_FILE = "data_mem_final.mem"
)(
    input clk,
    // port A (processor)
    input en,
    input we,
    input [ADDR_W-1:0] addr,
    input [31:0] din,
    output reg [31:0] dout,
    // port B (read-back, read only)
    input [ADDR_W-1:0] b_addr,
    output reg [31:0] b_dout
);
    (* ram_style = "block" *) reg [31:0] mem [0:(1<<ADDR_W)-1];
    integer i;
    initial begin
        dout = 32'd0;
        b_dout = 32'd0;
        for (i = 0; i < (1<<ADDR_W); i = i + 1) mem[i] = 32'd0;
        $readmemh(INIT_FILE, mem);
    end
    always @(posedge clk)
        if (en) begin
            if (we) mem[addr] <= din;
            dout <= mem[addr];
        end
    always @(posedge clk)
        b_dout <= mem[b_addr];
endmodule
