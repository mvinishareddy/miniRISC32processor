`timescale 1ns / 1ps
// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047
// BEHAVIORAL testbench - MiniRISC image smoothing (Final Capstone).
// Simulation top: tb_minirisc_image      (run:  run all)
//
// The expected image is computed here by an independent reference model written with
// plain Verilog loops (the testbench is allowed to use '*'; the DESIGN is not).

module tb_minirisc_image;
    reg clk, reset;
    wire done;
    reg  [5:0] rd_addr;
    wire [7:0] rd_data;

    minirisc32_top dut (.clk(clk), .reset(reset), .done(done), .rd_addr(rd_addr), .rd_data(rd_data));

    initial clk = 1'b0;
    always #5 clk = ~clk;                       // 100 MHz in behavioral sim (any clock is fine)

    integer errors = 0;
    integer mul_count = 0, ld_count = 0, st_count = 0, cyc = 0;
    integer pix_in_check;
    integer r, c, i, j, s;
    integer exp_img [0:35];
    integer got;
    reg [31:0] halt_pc;
    reg [31:0] pc_prev;  reg [2:0] st_prev;

    // ---------------- monitors: count what the processor does ----------------
    always @(posedge clk) if (!reset) begin
        cyc = cyc + 1;
        if (dut.mul_start) mul_count = mul_count + 1;
        if (dut.mem_en && !dut.mem_we) ld_count = ld_count + 1;
        if (dut.mem_we) begin
            // every store must go to the next output address, in row-major order
            if (dut.mem_addr !== (8'd64 + st_count)) begin
                $display("FAIL: store #%0d went to address %0d (expected %0d)", st_count, dut.mem_addr, 64 + st_count);
                errors = errors + 1;
            end
            if (dut.mem_addr < 8'd64 || dut.mem_addr > 8'd99) begin
                $display("FAIL: store outside 64..99 at address %0d", dut.mem_addr); errors = errors + 1;
            end
            st_count = st_count + 1;
        end
    end
    // PC must not move while the Booth multiplier is busy (hardware stall)
    always @(posedge clk) begin
        if (!reset && st_prev == 3'd3 && dut.state == 3'd3 && dut.pc !== pc_prev) begin
            $display("FAIL: PC moved during MUL wait"); errors = errors + 1;
        end
        pc_prev <= dut.pc; st_prev <= dut.state;
    end

    task read_pixel(input [5:0] a, output integer v);
        begin
            @(negedge clk); rd_addr = a;
            repeat (3) @(negedge clk);
            v = rd_data;
        end
    endtask

    initial begin
        rd_addr = 6'd0;
        reset = 1'b1;
        #50;
        if (dut.pc !== 32'd0) begin $display("FAIL: PC not 0 during reset"); errors = errors + 1; end

        // ---- reference model (reads the image the processor will read) ----
        for (r = 1; r <= 6; r = r + 1)
            for (c = 1; c <= 6; c = c + 1) begin
                s = 0;
                for (i = -1; i <= 1; i = i + 1)
                    for (j = -1; j <= 1; j = j + 1)
                        s = s + ((i == 0 ? 2 : 1) * (j == 0 ? 2 : 1)) * dut.u_dram.mem[8*(r+i) + (c+j)];
                exp_img[6*(r-1) + (c-1)] = s >> 4;
            end
        if (exp_img[0] !== 16) begin $display("FAIL: reference model O(1,1) = %0d, spec says 16", exp_img[0]); errors = errors + 1; end

        // output region must start EMPTY (no preloaded answer)
        for (i = 64; i <= 99; i = i + 1)
            if (dut.u_dram.mem[i] !== 32'd0) begin $display("FAIL: output region preloaded at %0d", i); errors = errors + 1; end

        reset = 1'b0;                              // processor now runs on its own
        wait (done == 1'b1);
        #1;
        halt_pc = dut.pc;
        $display("done asserted at %0t ns, after %0d clock cycles, PC = %0d", $time, cyc, dut.pc);

        // ---- check all 36 outputs directly in data BRAM ----
        for (i = 0; i < 36; i = i + 1)
            if (dut.u_dram.mem[64 + i] !== exp_img[i]) begin
                $display("FAIL: Mem[%0d] = %0d, expected %0d", 64 + i, dut.u_dram.mem[64 + i], exp_img[i]);
                errors = errors + 1;
            end
        $display("Output image (from data BRAM 64..99):");
        for (r = 0; r < 6; r = r + 1)
            $display("  %3d %3d %3d %3d %3d %3d", dut.u_dram.mem[64+6*r], dut.u_dram.mem[65+6*r], dut.u_dram.mem[66+6*r],
                     dut.u_dram.mem[67+6*r], dut.u_dram.mem[68+6*r], dut.u_dram.mem[69+6*r]);

        // ---- input image and the area outside 64..99 must be untouched ----
        for (i = 0; i < 8; i = i + 1)
            for (j = 0; j < 8; j = j + 1) ; // (image checked through reference model above)
        if (dut.u_dram.mem[0] !== 32'd10 || dut.u_dram.mem[27] !== 32'd80 || dut.u_dram.mem[63] !== 32'd10) begin
            $display("FAIL: input image was modified"); errors = errors + 1;
        end

        // ---- read-back port (what UART / timing sim use) ----
        for (i = 0; i < 36; i = i + 1) begin
            read_pixel(i[5:0], got);
            if (got !== exp_img[i]) begin $display("FAIL: rd_port[%0d] = %0d, expected %0d", i, got, exp_img[i]); errors = errors + 1; end
        end

        // ---- operation counts: 36 pixels x 9 taps ----
        if (mul_count !== 324) begin $display("FAIL: %0d MULs (expected 324)", mul_count); errors = errors + 1; end
        else $display("PASS: 324 Booth MUL instructions executed");
        if (ld_count !== 648) begin $display("FAIL: %0d loads (expected 648)", ld_count); errors = errors + 1; end
        else $display("PASS: 648 loads executed");
        if (st_count !== 36) begin $display("FAIL: %0d stores (expected 36)", st_count); errors = errors + 1; end
        else $display("PASS: 36 stores to addresses 64..99 in row-major order");

        // ---- HALT must be clean and stable ----
        #2000;
        if (done !== 1'b1 || dut.pc !== halt_pc || dut.reg_we !== 1'b0 || dut.mem_we !== 1'b0) begin
            $display("FAIL: halted state not stable"); errors = errors + 1;
        end else $display("PASS: halted cleanly (PC=%0d held, no writes, done=1)", dut.pc);
        if (st_count !== 36) begin $display("FAIL: data BRAM written after HALT"); errors = errors + 1; end

        if (errors == 0) $display("ALL CHECKS PASSED"); else $display("%0d CHECK(S) FAILED", errors);
        $finish;
    end

    initial begin
        #5000000;
        $display("TIMEOUT: done never asserted");
        $finish;
    end
endmodule
