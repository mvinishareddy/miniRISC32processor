`timescale 1ns / 1ps

// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047
// MiniRISC-32 processor - Final Capstone (autonomous 3x3 image smoothing).
//
// The processor runs the program stored in instruction BRAM by itself after reset.
// When the program executes HALT, 'done' goes high and stays high.
// The filtered 6x6 image lives in data BRAM words 64..99. To look at it without touching
// the processor, use the read-back port:  rd_addr = 0..35  ->  rd_data = Mem[64 + rd_addr][7:0]
// (rd_data is valid 2 clocks after rd_addr is applied).

module minirisc32_top #(
    parameter IMEM_FILE = "program_final.mem",
    parameter DMEM_FILE = "data_mem_final.mem"
)(
    input  wire       clk,
    input  wire       reset,
    output wire       done,
    input  wire [5:0] rd_addr,
    output wire [7:0] rd_data
);
    wire [31:0] pc, next_pc, pc_plus1, branch_target, instr;
    wire [3:0] rd, rs1, rs2, alu_op;
    wire [1:0] imm_sel, wb_sel;
    wire [2:0] br_type, state;
    wire alu_src_b, reg_write, mem_read, mem_write, halt, is_mul;
    wire [31:0] rdata_a, rdata_b, imm_ext, alu_b, alu_y, mem_read_data, wb_data;
    wire alu_zero, pc_hold, reg_we, ld_phase, branch_taken, mem_en, mem_we, halted_w;
    wire mul_start, mul_busy, mul_done, mul_wb;
    wire [31:0] mul_result;
    wire [63:0] mul_product;
    wire [3:0] mul_dest, rf_waddr;
    wire [7:0] mem_addr = alu_y[7:0];
    wire [31:0] rb_dout;

    control_unit u_ctl (.clk(clk), .rst(reset), .halt(halt), .mem_read(mem_read),
        .mem_write(mem_write), .reg_write(reg_write), .is_mul(is_mul),
        .mul_busy(mul_busy), .mul_done(mul_done), .pc_hold(pc_hold), .reg_we(reg_we),
        .mem_en(mem_en), .mem_we(mem_we), .ld_phase(ld_phase), .mul_start(mul_start),
        .mul_wb(mul_wb), .state(state), .halted(halted_w));

    pc_select_logic u_pcsel (.pc(pc), .imm_ext(imm_ext), .branch_taken(branch_taken),
        .pc_hold(pc_hold), .pc_plus1(pc_plus1), .branch_target(branch_target), .next_pc(next_pc));

    pc_unit u_pc (.clk(clk), .rst(reset), .next_pc(next_pc), .pc(pc));

    instruction_bram_rom #(.INIT_FILE(IMEM_FILE)) u_irom
        (.clk(clk), .addr(reset ? 10'd0 : next_pc[9:0]), .instr(instr));

    instruction_decoder u_dec (.instr(instr), .rd(rd), .rs1(rs1), .rs2(rs2),
        .imm_sel(imm_sel), .alu_src_b(alu_src_b), .alu_op(alu_op), .reg_write(reg_write),
        .mem_read(mem_read), .mem_write(mem_write), .wb_sel(wb_sel), .br_type(br_type),
        .halt(halt), .is_mul(is_mul));

    assign rf_waddr = mul_wb ? mul_dest : rd;

    register_file_16x32 u_rf (.clk(clk), .rst(reset), .we(reg_we), .raddr1(rs1), .raddr2(rs2),
        .waddr(rf_waddr), .wdata(wb_data), .rdata1(rdata_a), .rdata2(rdata_b));

    immediate_extension_logic u_imm (.instr(instr), .imm_sel(imm_sel), .imm_ext(imm_ext));
    alu_input_mux u_mux (.reg_b(rdata_b), .imm_ext(imm_ext), .alu_src_b(alu_src_b), .alu_b(alu_b));
    alu32 u_alu (.a(rdata_a), .b(alu_b), .alu_op(alu_op), .y(alu_y), .zero(alu_zero));
    branch_unit u_br (.a(rdata_a), .b(rdata_b), .br_type(br_type), .branch_taken(branch_taken));

    mul_unit u_mul (.clk(clk), .rst(reset), .start(mul_start), .dest_in(rd),
        .op_a(rdata_a), .op_b(rdata_b), .busy(mul_busy), .done(mul_done),
        .result(mul_result), .dest(mul_dest), .product(mul_product));

    data_bram_ram #(.INIT_FILE(DMEM_FILE)) u_dram
        (.clk(clk), .en(mem_en), .we(mem_we), .addr(mem_addr), .din(rdata_b), .dout(mem_read_data),
         .b_addr(8'd64 + {2'b00, rd_addr}), .b_dout(rb_dout));

    writeback_mux u_wb (.alu_result(alu_y), .mem_read_data(mem_read_data), .mul_result(mul_result),
        .wb_sel(wb_sel), .wb_data(wb_data));

    // done follows HALT by two clocks (all stores are long finished by then).
    reg done_q1, done_q2;
    always @(posedge clk)
        if (reset) begin done_q1 <= 1'b0; done_q2 <= 1'b0; end
        else begin done_q1 <= halted_w; done_q2 <= done_q1; end

    assign done    = done_q2;
    assign rd_data = rb_dout[7:0];
endmodule
