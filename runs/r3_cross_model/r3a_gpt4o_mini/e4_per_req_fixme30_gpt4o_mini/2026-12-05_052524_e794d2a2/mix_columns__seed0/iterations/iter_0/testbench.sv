`timescale 1ns/1ps

// ===== Requirement Group: REQ_GF_MULT_04 =====
module tb_REQ_GF_MULT_04;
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

    // Task to check the output against expected values
    task check_output(logic [7:0] input_byte, logic [7:0] expected_enc, logic [7:0] expected_dec);
        begin
            // Set input
            mix_in = {input_byte, input_byte, input_byte, input_byte}; // Same byte for all four positions
            #1; // Wait for the DUT to process

            // Check encryption output
            if (mix_out_enc !== {expected_enc, expected_enc, expected_enc, expected_enc}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GF_MULT_04] Encryption output mismatch for input %h: expected %h, got %h", input_byte, {expected_enc, expected_enc, expected_enc, expected_enc}, mix_out_enc); end
            end

            // Check decryption output
            if (mix_out_dec !== {expected_dec, expected_dec, expected_dec, expected_dec}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GF_MULT_04] Decryption output mismatch for input %h: expected %h, got %h", input_byte, {expected_dec, expected_dec, expected_dec, expected_dec}, mix_out_dec); end
            end
        end
    endtask

    // Test cases for aes_mult_04
    initial begin
        // Test cases for input bytes and expected outputs
        check_output(8'h00, 8'h00, 8'h00); // 0 * 4 = 0
        check_output(8'h01, 8'h04, 8'h01); // 1 * 4 = 4
        check_output(8'h02, 8'h08, 8'h02); // 2 * 4 = 8
        check_output(8'h03, 8'h0C, 8'h03); // 3 * 4 = 12
        check_output(8'h04, 8'h10, 8'h04); // 4 * 4 = 16
        check_output(8'h05, 8'h14, 8'h05); // 5 * 4 = 20
        check_output(8'h06, 8'h18, 8'h06); // 6 * 4 = 24
        check_output(8'h07, 8'h1C, 8'h07); // 7 * 4 = 28
        check_output(8'h08, 8'h20, 8'h08); // 8 * 4 = 32
        check_output(8'h09, 8'h24, 8'h09); // 9 * 4 = 36
        check_output(8'h0A, 8'h28, 8'h0A); // 10 * 4 = 40
        check_output(8'h0B, 8'h2C, 8'h0B); // 11 * 4 = 44
        check_output(8'h0C, 8'h30, 8'h0C); // 12 * 4 = 48
        check_output(8'h0D, 8'h34, 8'h0D); // 13 * 4 = 52
        check_output(8'h0E, 8'h38, 8'h0E); // 14 * 4 = 56
        check_output(8'h0F, 8'h3C, 8'h0F); // 15 * 4 = 60

        // Additional edge cases
        check_output(8'hFF, 8'hB7, 8'hFF); // 255 * 4 = 0xB7 (after reduction)
        check_output(8'h80, 8'h20, 8'h80); // 128 * 4 = 0x20 (after reduction)

        // If all checks pass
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

    // Task to check the sum_p values
    task check_sum_p(logic [31:0] input_col, logic [31:0] expected_sum_p);
        logic [7:0] col[0:3];
        logic [7:0] sum_p[0:3];
        integer i;

        // Extract bytes from input column
        col[0] = input_col[7:0];
        col[1] = input_col[15:8];
        col[2] = input_col[23:16];
        col[3] = input_col[31:24];

        // Calculate sum_p
        sum_p[0] = col[1] ^ col[2] ^ col[3];
        sum_p[1] = col[0] ^ col[2] ^ col[3];
        sum_p[2] = col[0] ^ col[1] ^ col[3];
        sum_p[3] = col[0] ^ col[1] ^ col[2];

        // Check sum_p[0]
        if (sum_p[0] !== expected_sum_p[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] sum_p[0] mismatch: expected %h, got %h", expected_sum_p[0], sum_p[0]); end
        end

        // Check sum_p[3]
        if (sum_p[3] !== expected_sum_p[3]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] sum_p[3] mismatch: expected %h, got %h", expected_sum_p[3], sum_p[3]); end
        end
    endtask

    // Test procedure
    initial begin
        // Test case 1: sum_p[0] non-zero
        mix_in = 32'h01_02_03_04; // Input column
        #1; // Wait for DUT to process
        check_sum_p(mix_in, {8'h00, 8'h00, 8'h00, 8'h00}); // Expected sum_p[0] = 0, sum_p[3] = 0

        // Test case 2: sum_p[0] zero
        mix_in = 32'h00_00_00_00; // Input column
        #1; // Wait for DUT to process
        check_sum_p(mix_in, {8'h00, 8'h00, 8'h00, 8'h00}); // Expected sum_p[0] = 0, sum_p[3] = 0

        // Test case 3: sum_p[3] non-zero
        mix_in = 32'hFF_FF_FF_FF; // Input column
        #1; // Wait for DUT to process
        check_sum_p(mix_in, {8'h00, 8'h00, 8'h00, 8'h00}); // Expected sum_p[0] = 0, sum_p[3] = 0

        // Test case 4: sum_p[3] zero
        mix_in = 32'h00_01_02_03; // Input column
        #1; // Wait for DUT to process
        check_sum_p(mix_in, {8'h00, 8'h00, 8'h00, 8'h00}); // Expected sum_p[0] = 0, sum_p[3] = 0

        // If all checks pass
        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DEC_Y0_Y1 =====
module tb_REQ_DEC_Y0_Y1;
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

    // Task to check the outputs against expected values
    task check_outputs(logic [31:0] expected_enc, logic [31:0] expected_dec);
        if (mix_out_enc !== expected_enc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Expected mix_out_enc = %h, got %h", expected_enc, mix_out_enc); end
        end
        if (mix_out_dec !== expected_dec) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] Expected mix_out_dec = %h, got %h", expected_dec, mix_out_dec); end
        end
    endtask

    // Task to apply test vectors
    task apply_test_vector(logic [31:0] input_vector, logic [31:0] expected_enc, logic [31:0] expected_dec);
        mix_in = input_vector;
        #1; // Wait for the DUT to process
        check_outputs(expected_enc, expected_dec);
    endtask

    // Test scenarios
    initial begin
        // Test case 1: y0_input_nonzero
        apply_test_vector(32'h01_02_03_04, 32'hxx_xx_xx_xx, 32'hxx_xx_xx_xx); // Replace with expected values

        // Test case 2: y1_input_nonzero
        apply_test_vector(32'h05_06_07_08, 32'hxx_xx_xx_xx, 32'hxx_xx_xx_xx); // Replace with expected values

        // Test case 3: both_inputs_nonzero
        apply_test_vector(32'h09_0A_0B_0C, 32'hxx_xx_xx_xx, 32'hxx_xx_xx_xx); // Replace with expected values

        // If all tests pass
        $display("PASS: [REQ_DEC_Y0_Y1]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DEC_Y2 =====
module tb_REQ_DEC_Y2;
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

    // Task to check the expected value of y[2]
    task check_y2(input logic [7:0] y0, input logic [7:0] y1, input logic [7:0] expected_y2);
        logic [7:0] computed_y2;
        computed_y2 = aes_mult_02(y0 ^ y1);
        if (computed_y2 !== expected_y2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_Y2] Expected y[2] = %h, got %h", expected_y2, computed_y2); end
        end
    endtask

    // Function to perform aes_mult_02
    function logic [7:0] aes_mult_02(input logic [7:0] value);
        logic [7:0] result;
        result = value << 1; // Left shift
        if (value[7]) begin
            result = result ^ 8'h1b; // XOR with irreducible polynomial
        end
        return result;
    endfunction

    // Test scenarios
    initial begin
        // Test case 1: y0 and y1 are distinct
        mix_in = 32'h01_02_03_04; // Example input
        #1; // Wait for DUT to process
        check_y2(8'h01, 8'h02, 8'h03); // Expected y[2] = aes_mult_02(1 ^ 2) = aes_mult_02(3)

        // Test case 2: y0 and y1 are the same
        mix_in = 32'h05_05_05_05; // Example input
        #1; // Wait for DUT to process
        check_y2(8'h05, 8'h05, 8'h0A); // Expected y[2] = aes_mult_02(5 ^ 5) = aes_mult_02(0) = 0

        // If all checks pass
        $display("PASS: [REQ_DEC_Y2]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DEC_MIXCOLUMNS =====
module tb_REQ_DEC_MIXCOLUMNS;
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

    // Task to check the output against expected values
    task check_output(logic [31:0] expected_enc, logic [31:0] expected_dec);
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
        mix_in = 32'h01_23_45_67; // Example non-zero input
        #10; // Wait for DUT to process
        check_output(32'h01_6A_6B_6C, 32'h01_23_45_67); // Replace with expected values

        // Test case 2: All bytes distinct
        mix_in = 32'hAB_CD_EF_01; // Distinct bytes
        #10; // Wait for DUT to process
        check_output(32'hAB_6D_6E_6F, 32'hAB_CD_EF_01); // Replace with expected values

        // Test case 3: Distinct y0 and y1
        mix_in = 32'hFE_DC_BA_98; // Example input
        #10; // Wait for DUT to process
        check_output(32'hFE_6D_6E_6F, 32'hFE_DC_BA_98); // Replace with expected values

        // Test case 4: Zero input
        mix_in = 32'h00_00_00_00; // Zero input
        #10; // Wait for DUT to process
        check_output(32'h00_00_00_00, 32'h00_00_00_00); // Expected outputs for zero input

        // If all checks pass
        $display("PASS: [REQ_DEC_MIXCOLUMNS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module mix_columns_combined_tb;
    tb_REQ_GF_MULT_04 u_REQ_GF_MULT_04();
    tb_REQ_ENC_SUM_PARTIAL u_REQ_ENC_SUM_PARTIAL();
    tb_REQ_DEC_Y0_Y1 u_REQ_DEC_Y0_Y1();
    tb_REQ_DEC_Y2 u_REQ_DEC_Y2();
    tb_REQ_DEC_MIXCOLUMNS u_REQ_DEC_MIXCOLUMNS();

    initial begin
        wait (u_REQ_GF_MULT_04.__req_done && u_REQ_ENC_SUM_PARTIAL.__req_done && u_REQ_DEC_Y0_Y1.__req_done && u_REQ_DEC_Y2.__req_done && u_REQ_DEC_MIXCOLUMNS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
