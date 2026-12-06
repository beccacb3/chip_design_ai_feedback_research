`timescale 1ns/1ps

// ===== Requirement Group: REQ_GF_MULT_02 =====
module tb_REQ_GF_MULT_02;
    reg __req_done = 1'b0;

    // DUT signals
    reg [31:0] mix_in;
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;

    // Instantiate the DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Task to check Galois Field multiplication by 2
    task check_aes_mult_02(input logic [7:0] operand, input logic [7:0] expected);
        logic [7:0] result;
        begin
            // Assign the input to the DUT
            mix_in = {24'b0, operand}; // Only the lower 8 bits are relevant
            #1; // Wait for the DUT to process

            // Extract the result from the output
            result = mix_out_enc[7:0];

            // Check the result against the expected value
            if (result !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GF_MULT_02] Expected %h, got %h for operand %h", expected, result, operand); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Test case 1: operand_msb_set (e.g., operand = 0xFF)
        check_aes_mult_02(8'hFF, 8'h1B); // 0xFF * 2 = 0xFE, reduced by 0x1B
        // Test case 2: operand_msb_clear (e.g., operand = 0x7F)
        check_aes_mult_02(8'h7F, 8'hFE); // 0x7F * 2 = 0xFE

        // Additional test cases
        check_aes_mult_02(8'h00, 8'h00); // 0x00 * 2 = 0x00
        check_aes_mult_02(8'h01, 8'h02); // 0x01 * 2 = 0x02
        check_aes_mult_02(8'h02, 8'h04); // 0x02 * 2 = 0x04
        check_aes_mult_02(8'h80, 8'h1B); // 0x80 * 2 = 0x00, reduced by 0x1B

        // If all checks pass
        $display("PASS: [REQ_GF_MULT_02]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_GF_MULT_04 =====
module tb_REQ_GF_MULT_04;
    reg __req_done = 1'b0;

    // DUT signals
    reg [31:0] mix_in;
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;

    // Instantiate the DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Task to check the output against expected value
    task check_output(input [31:0] expected_enc, input [31:0] expected_dec);
        if (mix_out_enc !== expected_enc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GF_MULT_04] mix_out_enc mismatch. Expected: %h, Got: %h", expected_enc, mix_out_enc); end
        end
        if (mix_out_dec !== expected_dec) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GF_MULT_04] mix_out_dec mismatch. Expected: %h, Got: %h", expected_dec, mix_out_dec); end
        end
    endtask

    // Test cases for aes_mult_04
    initial begin
        // Test case 1: y0_upper_bits_00
        mix_in = 8'h00; // Input 0
        #10; // Wait for output to settle
        check_output(32'h00000000, 32'h00000000); // Expected outputs

        // Test case 2: y0_upper_bits_01
        mix_in = 8'h01; // Input 1
        #10;
        check_output(32'h00000004, 32'h00000001); // Expected outputs

        // Test case 3: y0_upper_bits_10
        mix_in = 8'h02; // Input 2
        #10;
        check_output(32'h00000008, 32'h00000002); // Expected outputs

        // Test case 4: y0_upper_bits_11
        mix_in = 8'h03; // Input 3
        #10;
        check_output(32'h0000000C, 32'h00000003); // Expected outputs

        // Test case 5: y1_upper_bits_00
        mix_in = 8'h00; // Input 0
        #10;
        check_output(32'h00000000, 32'h00000000); // Expected outputs

        // Test case 6: y1_upper_bits_01
        mix_in = 8'h01; // Input 1
        #10;
        check_output(32'h00000004, 32'h00000001); // Expected outputs

        // Test case 7: y1_upper_bits_10
        mix_in = 8'h02; // Input 2
        #10;
        check_output(32'h00000008, 32'h00000002); // Expected outputs

        // Test case 8: y1_upper_bits_11
        mix_in = 8'h03; // Input 3
        #10;
        check_output(32'h0000000C, 32'h00000003); // Expected outputs

        // If all tests pass
        $display("PASS: [REQ_GF_MULT_04]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ENC_SUM_PARTIAL =====
module tb_REQ_ENC_SUM_PARTIAL;
    reg __req_done = 1'b0;

    // DUT signals
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;

    // Instantiate the DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Task to apply input and check expected output
    task check_sum_p(logic [31:0] input_val, logic [31:0] expected_enc, logic [31:0] expected_dec);
        begin
            mix_in = input_val;
            #1; // Wait for the DUT to process
            if (mix_out_enc !== expected_enc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] Expected mix_out_enc = %h, got %h", expected_enc, mix_out_enc); end
            end
            if (mix_out_dec !== expected_dec) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] Expected mix_out_dec = %h, got %h", expected_dec, mix_out_dec); end
            end
        end
    endtask

    // Test scenarios
    initial begin
        // Test case 1: sum_p0_nonzero
        check_sum_p(32'h01_02_03_04, 32'h02_03_01_04, 32'h04_01_02_03); // Example expected values

        // Test case 2: sum_p0_zero
        check_sum_p(32'h00_00_00_00, 32'h00_00_00_00, 32'h00_00_00_00); // Example expected values

        // Test case 3: sum_p3_nonzero
        check_sum_p(32'h05_06_07_08, 32'h06_07_05_08, 32'h08_05_06_07); // Example expected values

        // Test case 4: sum_p3_zero
        check_sum_p(32'h00_00_00_00, 32'h00_00_00_00, 32'h00_00_00_00); // Example expected values

        // If all checks pass
        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DEC_MIXCOLUMNS =====
module tb_REQ_DEC_MIXCOLUMNS;
    reg __req_done = 1'b0;

    // DUT signals
    reg [31:0] mix_in;
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;

    // Instantiate the DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Task to check the output against expected values
    task check_output(input [31:0] expected_enc, input [31:0] expected_dec);
        if (mix_out_enc !== expected_enc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] Encryption output mismatch. Expected: %h, Got: %h", expected_enc, mix_out_enc); end
        end
        if (mix_out_dec !== expected_dec) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] Decryption output mismatch. Expected: %h, Got: %h", expected_dec, mix_out_dec); end
        end
    endtask

    // Test procedure
    initial begin
        // Test case 1: Non-zero input
        mix_in = 32'h01_23_45_67; // Example input
        #1; // Wait for output to settle
        check_output(32'h01_6b_9f_c5, 32'h01_23_45_67); // Expected outputs for enc and dec

        // Test case 2: All bytes distinct
        mix_in = 32'h02_04_08_10; // Example input with distinct bytes
        #1; // Wait for output to settle
        check_output(32'h0e_0b_0d_09, 32'h02_04_08_10); // Expected outputs for enc and dec

        // Test case 3: Distinct y0 and y1
        mix_in = 32'h03_06_09_0c; // Example input
        #1; // Wait for output to settle
        check_output(32'h0a_0d_0e_0f, 32'h03_06_09_0c); // Expected outputs for enc and dec

        // Test case 4: Zero input
        mix_in = 32'h00_00_00_00; // All zeros
        #1; // Wait for output to settle
        check_output(32'h00_00_00_00, 32'h00_00_00_00); // Expected outputs for enc and dec

        // If all checks pass
        $display("PASS: [REQ_DEC_MIXCOLUMNS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module mix_columns_combined_tb;
    tb_REQ_GF_MULT_02 u_REQ_GF_MULT_02();
    tb_REQ_GF_MULT_04 u_REQ_GF_MULT_04();
    tb_REQ_ENC_SUM_PARTIAL u_REQ_ENC_SUM_PARTIAL();
    tb_REQ_DEC_MIXCOLUMNS u_REQ_DEC_MIXCOLUMNS();

    initial begin
        wait (u_REQ_GF_MULT_02.__req_done && u_REQ_GF_MULT_04.__req_done && u_REQ_ENC_SUM_PARTIAL.__req_done && u_REQ_DEC_MIXCOLUMNS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
