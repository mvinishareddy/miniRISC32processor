`timescale 1ns/1ps

// Name: Madireddy Vinisha Reddy
// Roll no.: 24CS10105
// Name: Pedavalli Vyshnavi
// Roll no.: 24CS10047
// Group Number: 16
// Assignment: Fast 32-bit Booth Multiplier
// Date of Submission: 9 September 2026

module booth_encoder_radix4(
    input wire [2:0] booth_bits,
    output reg zero,
    output reg is_neg,
    output reg is_double
);
    always @(*) begin
        zero = 0; is_neg = 0; is_double = 0;
        case (booth_bits)
            3'b000, 3'b111: zero = 1;
            3'b001, 3'b010: begin /* default +M */ end
            3'b011: is_double = 1;
            3'b100: begin is_neg = 1; is_double = 1; end
            3'b101, 3'b110: begin is_neg = 1; end
        endcase
    end
endmodule

module partial_product_generator(
    input wire signed [31:0] multiplicand,
    input wire signed [31:0] multiplier,
    output wire [63:0] pp0, pp1, pp2, pp3, pp4, pp5, pp6, pp7,
    output wire [63:0] pp8, pp9, pp10, pp11, pp12, pp13, pp14, pp15
);
    wire [32:0] q_padded = {multiplier, 1'b0};
    wire signed [63:0] m64 = { {32{multiplicand[31]}}, multiplicand };
    wire signed [63:0] neg_m64 = -m64;

    wire [63:0] pp_array [0:15];

    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : pp_gen
            wire zero, is_neg, is_double;
            booth_encoder_radix4 enc(
                .booth_bits(q_padded[i*2+2 : i*2]),
                .zero(zero),
                .is_neg(is_neg),
                .is_double(is_double) 
            );

            wire signed [63:0] base_val = zero ? 64'd0 :
                                          is_neg ? neg_m64 : m64;
            wire signed [63:0] shifted_val = is_double ? (base_val << 1) : base_val;
            
            assign pp_array[i] = shifted_val << (i * 2);
        end
    endgenerate

    assign pp0 = pp_array[0];   assign pp1 = pp_array[1];
    assign pp2 = pp_array[2];   assign pp3 = pp_array[3];
    assign pp4 = pp_array[4];   assign pp5 = pp_array[5];
    assign pp6 = pp_array[6];   assign pp7 = pp_array[7];
    assign pp8 = pp_array[8];   assign pp9 = pp_array[9];
    assign pp10 = pp_array[10]; assign pp11 = pp_array[11];
    assign pp12 = pp_array[12]; assign pp13 = pp_array[13];
    assign pp14 = pp_array[14]; assign pp15 = pp_array[15];
endmodule

module carry_save_adder_64(
    input wire [63:0] X, Y, Z,
    output wire [63:0] S, C
);
    assign S = X ^ Y ^ Z;

    assign C = ((X & Y) | (Y & Z) | (X & Z)) << 1;
endmodule

module csa_reduction_tree(
    input wire [63:0] pp0, pp1, pp2, pp3, pp4, pp5, pp6, pp7,
    input wire [63:0] pp8, pp9, pp10, pp11, pp12, pp13, pp14, pp15,
    output wire [63:0] row0, row1
);

    wire [63:0] s1_1, c1_1, s1_2, c1_2, s1_3, c1_3, s1_4, c1_4, s1_5, c1_5;
    carry_save_adder_64 csa1_1(.X(pp0), .Y(pp1), .Z(pp2), .S(s1_1), .C(c1_1));
    carry_save_adder_64 csa1_2(.X(pp3), .Y(pp4), .Z(pp5), .S(s1_2), .C(c1_2));
    carry_save_adder_64 csa1_3(.X(pp6), .Y(pp7), .Z(pp8), .S(s1_3), .C(c1_3));
    carry_save_adder_64 csa1_4(.X(pp9), .Y(pp10), .Z(pp11), .S(s1_4), .C(c1_4));
    carry_save_adder_64 csa1_5(.X(pp12), .Y(pp13), .Z(pp14), .S(s1_5), .C(c1_5));

    wire [63:0] s2_1, c2_1, s2_2, c2_2, s2_3, c2_3;
    carry_save_adder_64 csa2_1(.X(s1_1), .Y(c1_1), .Z(s1_2), .S(s2_1), .C(c2_1));
    carry_save_adder_64 csa2_2(.X(c1_2), .Y(s1_3), .Z(c1_3), .S(s2_2), .C(c2_2));
    carry_save_adder_64 csa2_3(.X(s1_4), .Y(c1_4), .Z(s1_5), .S(s2_3), .C(c2_3));

    wire [63:0] s3_1, c3_1, s3_2, c3_2;
    carry_save_adder_64 csa3_1(.X(s2_1), .Y(c2_1), .Z(s2_2), .S(s3_1), .C(c3_1));
    carry_save_adder_64 csa3_2(.X(c2_2), .Y(s2_3), .Z(c2_3), .S(s3_2), .C(c3_2));

    wire [63:0] s4_1, c4_1, s4_2, c4_2;
    carry_save_adder_64 csa4_1(.X(s3_1), .Y(c3_1), .Z(s3_2), .S(s4_1), .C(c4_1));
    carry_save_adder_64 csa4_2(.X(c3_2), .Y(c1_5), .Z(pp15), .S(s4_2), .C(c4_2));
 
    wire [63:0] s5_1, c5_1;
    carry_save_adder_64 csa5_1(.X(s4_1), .Y(c4_1), .Z(s4_2), .S(s5_1), .C(c5_1));

    carry_save_adder_64 csa6_1(.X(s5_1), .Y(c5_1), .Z(c4_2), .S(row0), .C(row1));

endmodule

module final_adder_64(
    input wire [63:0] A, B,
    output wire [63:0] S
);
    assign S = A + B;
endmodule

module booth_multiplier_datapath(
    input wire clk,
    input wire load_inputs,
    input wire load_product,
    input wire signed [31:0] multiplicand,
    input wire signed [31:0] multiplier,
    output reg signed [63:0] product
);
    reg signed [31:0] m_reg, q_reg;
    always @(posedge clk) begin
        if (load_inputs) begin
            m_reg <= multiplicand;
            q_reg <= multiplier;
        end
    end

    wire [63:0] pp0, pp1, pp2, pp3, pp4, pp5, pp6, pp7;
    wire [63:0] pp8, pp9, pp10, pp11, pp12, pp13, pp14, pp15;
    partial_product_generator ppg(
        .multiplicand(m_reg),
        .multiplier(q_reg),
        .pp0(pp0), .pp1(pp1), .pp2(pp2), .pp3(pp3),
        .pp4(pp4), .pp5(pp5), .pp6(pp6), .pp7(pp7),
        .pp8(pp8), .pp9(pp9), .pp10(pp10), .pp11(pp11),
        .pp12(pp12), .pp13(pp13), .pp14(pp14), .pp15(pp15)
    );

    wire [63:0] row0, row1;
    csa_reduction_tree tree(
        .pp0(pp0), .pp1(pp1), .pp2(pp2), .pp3(pp3),
        .pp4(pp4), .pp5(pp5), .pp6(pp6), .pp7(pp7),
        .pp8(pp8), .pp9(pp9), .pp10(pp10), .pp11(pp11),
        .pp12(pp12), .pp13(pp13), .pp14(pp14), .pp15(pp15),
        .row0(row0), .row1(row1)
    );

    wire [63:0] final_product;
    final_adder_64 fa(.A(row0), .B(row1), .S(final_product));

    always @(posedge clk) begin
        if (load_product) begin
            product <= final_product;
        end
    end
endmodule

module multiplier_control( //m_reg
    input wire clk,
    input wire reset,
    input wire start,
    output reg load_inputs,
    output reg load_product,
    output reg busy,
    output reg done
);
    reg [1:0] state, next_state;
    localparam IDLE=0, COMPUTE=1, DONE=2;

    always @(posedge clk) begin
        if (reset) state <= IDLE;
        else state <= next_state;
    end

    always @(*) begin
        next_state = state;
        load_inputs = 0; load_product = 0; busy = 0; done = 0;

        case (state)
            IDLE: begin
                if (start) begin
                    load_inputs = 1;
                    next_state = COMPUTE;
                end
            end
            COMPUTE: begin
                busy = 1;
                load_product = 1;
                next_state = DONE;
            end
            DONE: begin
                done = 1;
                if (start) begin
                    load_inputs = 1;
                    next_state = COMPUTE;
                end else if (reset) begin
                    next_state = IDLE;
                end
            end
        endcase
    end
endmodule

module fast_booth_multiplier_32(
    input wire clk,
    input wire reset,
    input wire start,
    input wire signed [31:0] multiplicand,
    input wire signed [31:0] multiplier,
    output wire signed [63:0] product,
    output wire busy,
    output wire done
);

    wire load_inputs, load_product;

    multiplier_control ctrl(
        .clk(clk),
        .reset(reset),
        .start(start),
        .load_inputs(load_inputs),
        .load_product(load_product),
        .busy(busy),
        .done(done)
    );

    booth_multiplier_datapath dp(
        .clk(clk),
        .load_inputs(load_inputs),
        .load_product(load_product),
        .multiplicand(multiplicand),
        .multiplier(multiplier),
        .product(product)
    );

endmodule
