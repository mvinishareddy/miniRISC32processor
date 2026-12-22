`timescale 1ns / 1ps
// Board-level testbench: MiniRISC + UART wrapper (100 MHz clock, 115200 8N1).
// Simulation top: tb_nexys4ddr_minirisc_uart  (run all; needs ~4 ms of simulated time)
// Acts like the PC: sends 'Q', independently decodes the serial reply 'R' + 36 bytes.
module tb_nexys4ddr_minirisc_uart;
    reg CLK100MHZ = 1'b0;
    always #5 CLK100MHZ = ~CLK100MHZ;
    reg CPU_RESETN = 1'b0;
    reg UART_TXD_IN = 1'b1;
    wire UART_RXD_OUT;
    wire [7:0] LED;
    localparam integer BIT_NS = 8680;           // 115200 baud

    nexys4ddr_minirisc_uart_top dut (.CLK100MHZ(CLK100MHZ), .CPU_RESETN(CPU_RESETN),
        .UART_TXD_IN(UART_TXD_IN), .UART_RXD_OUT(UART_RXD_OUT), .LED(LED));

    reg [7:0] captured [0:63];
    integer rx_count = 0, k, bi, errors = 0;
    reg [7:0] mb;
    reg [7:0] exp [0:35];

    // independent serial monitor on the FPGA -> PC wire
    initial begin
        wait (CPU_RESETN == 1'b1);
        #300;
        forever begin
            @(negedge UART_RXD_OUT);
            #(BIT_NS + BIT_NS/2);
            for (bi = 0; bi < 8; bi = bi + 1) begin mb[bi] = UART_RXD_OUT; #(BIT_NS); end
            if (UART_RXD_OUT !== 1'b1) begin $display("FAIL: stop bit"); errors = errors + 1; end
            captured[rx_count] = mb; rx_count = rx_count + 1;
        end
    end

    task send_byte(input [7:0] b);
        integer i;
        begin
            @(negedge CLK100MHZ);
            UART_TXD_IN = 1'b0; #(BIT_NS);
            for (i = 0; i < 8; i = i + 1) begin UART_TXD_IN = b[i]; #(BIT_NS); end
            UART_TXD_IN = 1'b1; #(BIT_NS);
        end
    endtask

    initial begin
        {exp[0],  exp[1],  exp[2],  exp[3],  exp[4],  exp[5]}  = {8'd16,8'd21,8'd22,8'd22,8'd21,8'd16};
        {exp[6],  exp[7],  exp[8],  exp[9],  exp[10], exp[11]} = {8'd21,8'd33,8'd42,8'd42,8'd33,8'd21};
        {exp[12], exp[13], exp[14], exp[15], exp[16], exp[17]} = {8'd22,8'd42,8'd62,8'd62,8'd42,8'd22};
        {exp[18], exp[19], exp[20], exp[21], exp[22], exp[23]} = {8'd22,8'd42,8'd62,8'd62,8'd42,8'd22};
        {exp[24], exp[25], exp[26], exp[27], exp[28], exp[29]} = {8'd21,8'd33,8'd42,8'd42,8'd33,8'd21};
        {exp[30], exp[31], exp[32], exp[33], exp[34], exp[35]} = {8'd16,8'd21,8'd22,8'd22,8'd21,8'd16};

        #200; CPU_RESETN = 1'b1;                // release the reset button
        #100000;                                // let MMCM lock and reset release
        send_byte(8'h51);                       // 'Q'
        wait (rx_count == 37);
        #(2*BIT_NS);
        if (captured[0] !== 8'h52) begin $display("FAIL: header = %h (expected 52)", captured[0]); errors = errors + 1; end
        for (k = 0; k < 36; k = k + 1)
            if (captured[k+1] !== exp[k]) begin
                $display("FAIL: pixel %0d = %0d, expected %0d", k, captured[k+1], exp[k]); errors = errors + 1;
            end
        $display("UART received 6x6 image:");
        for (k = 0; k < 6; k = k + 1)
            $display("  %3d %3d %3d %3d %3d %3d", captured[1+6*k], captured[2+6*k], captured[3+6*k],
                     captured[4+6*k], captured[5+6*k], captured[6+6*k]);
        if (rx_count !== 37) begin $display("FAIL: %0d bytes received (expected 37)", rx_count); errors = errors + 1; end
        if (LED[0] !== 1'b1) begin $display("FAIL: LED[0] (done) not lit"); errors = errors + 1; end
        if (errors == 0) $display("ALL PASS: MiniRISC image filter result received over UART (37 bytes)");
        else $display("%0d CHECK(S) FAILED", errors);
        $finish;
    end
    initial begin #20000000; $display("TIMEOUT"); $finish; end
endmodule
