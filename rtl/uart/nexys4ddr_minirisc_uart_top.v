`timescale 1ns / 1ps
// Board top for the Final Capstone: MiniRISC + TA UART wrapper on the Nexys4 DDR.
//   CLK100MHZ  : 100 MHz oscillator (E3)            -> MMCM -> 25 MHz for the whole design
//   CPU_RESETN : active-low push button (C12)
//   UART_TXD_IN (C4): PC -> FPGA     UART_RXD_OUT (D4): FPGA -> PC     (115200 8N1)
//   LED[0] = MiniRISC finished (HALT reached)   LED[1] = MMCM locked   LED[2] = UART TX busy
//
// Flow: reset released -> MiniRISC runs image program by itself -> HALT -> done=1.
//       PC sends 'Q' -> controller waits for done, then returns 'R' + 36 pixels.
module nexys4ddr_minirisc_uart_top(
    input  wire       CLK100MHZ,
    input  wire       CPU_RESETN,
    input  wire       UART_TXD_IN,
    output wire       UART_RXD_OUT,
    output wire [7:0] LED
);
    localparam integer CLKS_PER_BIT = 217;     // 25 MHz / 115200 = 217.01

    wire clk, locked;
    clk_gen_25mhz clkgen (.clk_in(CLK100MHZ), .clk_out(clk), .locked(locked));

    // reset: asserted by button OR while MMCM is not locked; released synchronously
    (* ASYNC_REG = "TRUE" *) reg [2:0] reset_pipe = 3'b000;
    wire rst_req = !CPU_RESETN | !locked;
    always @(posedge clk or posedge rst_req) begin
        if (rst_req) reset_pipe <= 3'b000;
        else         reset_pipe <= {reset_pipe[1:0], 1'b1};
    end
    wire rst = !reset_pipe[2];

    wire [7:0] rx_data, tx_data, rd_data;
    wire       rx_valid, tx_start, tx_busy, tx_done, core_done;
    wire [5:0] rd_addr;

    uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) receiver (
        .clk(clk), .rst(rst), .rx_pin(UART_TXD_IN), .data_out(rx_data), .data_valid(rx_valid));
    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) transmitter (
        .clk(clk), .rst(rst), .start(tx_start), .data_in(tx_data),
        .tx_pin(UART_RXD_OUT), .busy(tx_busy), .tx_done(tx_done));

    uart_image_controller protocol (
        .clk(clk), .rst(rst), .rx_data(rx_data), .rx_valid(rx_valid),
        .tx_busy(tx_busy), .tx_done(tx_done), .core_done(core_done),
        .rd_addr(rd_addr), .rd_data(rd_data), .tx_data(tx_data), .tx_start(tx_start));

    minirisc32_top #(.IMEM_FILE("program_final.mem"), .DMEM_FILE("data_mem_final.mem")) cpu (
        .clk(clk), .reset(rst), .done(core_done), .rd_addr(rd_addr), .rd_data(rd_data));

    assign LED = {5'b00000, tx_busy, locked, core_done};
endmodule
