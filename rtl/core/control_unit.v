`timescale 1ns / 1ps

// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047

module control_unit (
    input clk,
    input rst,
    input halt,
    input mem_read,
    input mem_write,
    input reg_write,
    input is_mul,
    input mul_busy,
    input mul_done,
    output pc_hold,
    output reg_we,
    output mem_en,
    output mem_we,
    output ld_phase,
    output mul_start,
    output mul_wb,
    output [2:0] state,
    output halted
);
    localparam [2:0] S_EXEC = 3'd0, S_LD_WB = 3'd1, S_HALT = 3'd2, S_MUL_WAIT = 3'd3;
    (* fsm_encoding = "none" *) reg [2:0] st;   // keep plain binary encoding

    always @(posedge clk)
        if (rst) st <= S_EXEC;
        else case (st)
            S_EXEC: st <= halt ? S_HALT : (mem_read ? S_LD_WB : (is_mul ? S_MUL_WAIT : S_EXEC));
            S_LD_WB: st <= S_EXEC;
            S_MUL_WAIT: st <= mul_done ? S_EXEC : S_MUL_WAIT;
            S_HALT: st <= S_HALT;
            default: st <= S_EXEC;
        endcase

    reg halted_r;
    always @(posedge clk)
        if (rst) halted_r <= 1'b0;
        else if (st == S_EXEC && halt) halted_r <= 1'b1;

    wire run = ~rst;
    wire exec = run & (st == S_EXEC);
    wire ldwb = run & (st == S_LD_WB);
    wire mwait = run & (st == S_MUL_WAIT);
    wire hlt = halted_r;

    assign mul_start = exec & is_mul & ~mul_busy;      
    assign mul_wb = mwait & mul_done;              

    assign mem_en = exec & (mem_read | mem_write);
    assign mem_we = exec & mem_write;
    assign reg_we = (exec & reg_write & ~mem_read & ~is_mul) | (ldwb & reg_write) | mul_wb;
    assign pc_hold = hlt | (exec & (halt | mem_read | is_mul)) | (mwait & ~mul_done);
    assign ld_phase = ldwb;
    assign state = st;
    assign halted = hlt;
endmodule