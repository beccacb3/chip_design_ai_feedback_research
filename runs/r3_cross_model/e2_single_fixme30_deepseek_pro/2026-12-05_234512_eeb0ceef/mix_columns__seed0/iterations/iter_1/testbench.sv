// Self-checking testbench for mix_columns module
// Tests all requirement groups from the specification

module tb_mix_columns;

    // DUT signals
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;

    // DUT instantiation
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Reference model functions for GF(2^8) multiplication
    function automatic logic [7:0] gf_mult_02(input logic [7:0] byte_in);
        logic [7:0] result;
        result = byte_in << 1;
        if (byte_in[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    function automatic logic [7:0] gf_mult_04(input logic [7:0] byte_in);
        logic [7:0] mult2;
        logic [7:0] result;
        mult2 = gf_mult_02(byte_in);
        result = mult2 << 1;
        if (mult2[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    // GF(2^8) multiplication by arbitrary constant using xtime
    function automatic logic [7:0] gf_mult(input logic [7:0] a, input logic [7:0] b);
        logic [7:0] result;
        logic [7:0] temp_a;
        logic [7:0] temp_b;
        integer i;
        result = 8'h00;
        temp_a = a;
        temp_b = b;
        for (i = 0; i < 8; i++) begin
            if (temp_b[0])
                result = result ^ temp_a;
            if (temp_a[7]) begin
                temp_a = temp_a << 1;
                temp_a = temp_a ^ 8'h1b;
            end else begin
                temp_a = temp_a << 1;
            end
            temp_b = temp_b >> 1;
        end
        return result;
    endfunction

    // Reference model for encryption MixColumns
    // DUT uses col[0]=MSB(31:24), col[1]=23:16, col[2]=15:8, col[3]=LSB(7:0)
    function automatic logic [31:0] ref_mix_enc(input logic [31:0] in_col);
        logic [7:0] col [0:3];
        logic [7:0] result_byte [0:3];
        logic [31:0] result;
        integer j;
        
        // Extract bytes: col[0] is MSB, col[3] is LSB
        col[0] = in_col[31:24];
        col[1] = in_col[23:16];
        col[2] = in_col[15:8];
        col[3] = in_col[7:0];
        
        // AES encryption MixColumns matrix:
        // [2 3 1 1]   [col[0]]
        // [1 2 3 1] * [col[1]]
        // [1 1 2 3]   [col[2]]
        // [3 1 1 2]   [col[3]]
        result_byte[0] = gf_mult_02(col[0]) ^ gf_mult(8'h03, col[1]) ^ col[2] ^ col[3];
        result_byte[1] = col[0] ^ gf_mult_02(col[1]) ^ gf_mult(8'h03, col[2]) ^ col[3];
        result_byte[2] = col[0] ^ col[1] ^ gf_mult_02(col[2]) ^ gf_mult(8'h03, col[3]);
        result_byte[3] = gf_mult(8'h03, col[0]) ^ col[1] ^ col[2] ^ gf_mult_02(col[3]);
        
        result = {result_byte[0], result_byte[1], result_byte[2], result_byte[3]};
        return result;
    endfunction

    // Reference model for decryption MixColumns (inverse)
    function automatic logic [31:0] ref_mix_dec(input logic [31:0] in_col);
        logic [7:0] col [0:3];
        logic [7:0] result_byte [0:3];
        logic [31:0] result;
        integer j;
        
        // Extract bytes: col[0] is MSB, col[3] is LSB
        col[0] = in_col[31:24];
        col[1] = in_col[23:16];
        col[2] = in_col[15:8];
        col[3] = in_col[7:0];
        
        // AES decryption Inverse MixColumns matrix:
        // [0e 0b 0d 09]   [col[0]]
        // [09 0e 0b 0d] * [col[1]]
        // [0d 09 0e 0b]   [col[2]]
        // [0b 0d 09 0e]   [col[3]]
        result_byte[0] = gf_mult(8'h0e, col[0]) ^ gf_mult(8'h0b, col[1]) ^ gf_mult(8'h0d, col[2]) ^ gf_mult(8'h09, col[3]);
        result_byte[1] = gf_mult(8'h09, col[0]) ^ gf_mult(8'h0e, col[1]) ^ gf_mult(8'h0b, col[2]) ^ gf_mult(8'h0d, col[3]);
        result_byte[2] = gf_mult(8'h0d, col[0]) ^ gf_mult(8'h09, col[1]) ^ gf_mult(8'h0e, col[2]) ^ gf_mult(8'h0b, col[3]);
        result_byte[3] = gf_mult(8'h0b, col[0]) ^ gf_mult(8'h0d, col[1]) ^ gf_mult(8'h09, col[2]) ^ gf_mult(8'h0e, col[3]);
        
        result = {result_byte[0], result_byte[1], result_byte[2], result_byte[3]};
        return result;
    endfunction

    // Test helper: check encryption output
    task automatic check_enc(input logic [31:0] input_val, input string test_name, input string req_id);
        logic [31:0] expected;
        #1; // Allow combinational logic to settle
        expected = ref_mix_enc(input_val);
        if (mix_out_enc !== expected) begin
            $fatal(1, "FAIL [%s] %s: mix_out_enc mismatch. Input=0x%08h, Expected=0x%08h, Got=0x%08h",
                   req_id, test_name, input_val, expected, mix_out_enc);
        end
    endtask

    // Test helper: check decryption output
    task automatic check_dec(input logic [31:0] input_val, input string test_name, input string req_id);
        logic [31:0] expected;
        #1; // Allow combinational logic to settle
        expected = ref_mix_dec(input_val);
        if (mix_out_dec !== expected) begin
            $fatal(1, "FAIL [%s] %s: mix_out_dec mismatch. Input=0x%08h, Expected=0x%08h, Got=0x%08h",
                   req_id, test_name, input_val, expected, mix_out_dec);
        end
    endtask

    // Test helper: check both outputs simultaneously
    task automatic check_both(input logic [31:0] input_val, input string test_name, input string req_id);
        check_enc(input_val, test_name, req_id);
        check_dec(input_val, test_name, req_id);
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================

    // [REQ_BYTE_EXTRACTION] - Test byte extraction from mix_in
    task automatic test_byte_extraction();
        logic [31:0] test_val;
        
        $display("[REQ_BYTE_EXTRACTION] Testing byte extraction...");
        
        // Scenario: byte0_distinct - col[0] is MSB (bits 31:24)
        test_val = 32'h12345678;
        mix_in = test_val;
        #1;
        check_enc(test_val, "byte0_distinct", "REQ_BYTE_EXTRACTION");
        
        // Scenario: byte3_distinct - col[3] is LSB (bits 7:0)
        test_val = 32'h000000AB;
        mix_in = test_val;
        #1;
        check_enc(test_val, "byte3_distinct", "REQ_BYTE_EXTRACTION");
        
        // Scenario: all_bytes_distinct
        test_val = 32'hDEADBEEF;
        mix_in = test_val;
        #1;
        check_enc(test_val, "all_bytes_distinct", "REQ_BYTE_EXTRACTION");
        
        $display("[REQ_BYTE_EXTRACTION] PASSED");
    endtask

    // [REQ_GF_MULT_02] - Test GF multiplication by 2
    task automatic test_gf_mult_02();
        logic [7:0] test_byte;
        logic [7:0] expected;
        logic [31:0] test_input;
        
        $display("[REQ_GF_MULT_02] Testing GF multiplication by 2...");
        
        // Scenario: operand_msb_set - MSB is 1, triggers XOR with 0x1b
        // Use input where col[0] (MSB) has MSB set, and other bytes zero to isolate effect
        test_byte = 8'h80; // MSB set
        test_input = {test_byte, 24'h000000};
        mix_in = test_input;
        #1;
        expected = gf_mult_02(test_byte);
        // In encryption, col[0] output = 2*col[0] ^ 3*col[1] ^ col[2] ^ col[3]
        // With col[1]=col[2]=col[3]=0: mix_out_enc[31:24] = gf_mult_02(0x80) = 0x1b
        if (mix_out_enc[31:24] !== expected) begin
            $fatal(1, "FAIL [REQ_GF_MULT_02] operand_msb_set: Expected 0x%02h, Got 0x%02h",
                   expected, mix_out_enc[31:24]);
        end
        
        // Scenario: operand_msb_clear - MSB is 0, no XOR with 0x1b
        test_byte = 8'h01; // MSB clear
        test_input = {test_byte, 24'h000000};
        mix_in = test_input;
        #1;
        expected = gf_mult_02(test_byte);
        if (mix_out_enc[31:24] !== expected) begin
            $fatal(1, "FAIL [REQ_GF_MULT_02] operand_msb_clear: Expected 0x%02h, Got 0x%02h",
                   expected, mix_out_enc[31:24]);
        end
        
        // Additional test: all MSB combinations for col[0]
        test_byte = 8'hFF; // All bits set
        test_input = {test_byte, 24'h000000};
        mix_in = test_input;
        #1;
        expected = gf_mult_02(test_byte);
        if (mix_out_enc[31:24] !== expected) begin
            $fatal(1, "FAIL [REQ_GF_MULT_02] all_bits_set: Expected 0x%02h, Got 0x%02h",
                   expected, mix_out_enc[31:24]);
        end
        
        $display("[REQ_GF_MULT_02] PASSED");
    endtask

    // [REQ_GF_MULT_04] - Test GF multiplication by 4
    task automatic test_gf_mult_04();
        logic [7:0] test_byte;
        logic [31:0] test_input;
        
        $display("[REQ_GF_MULT_04] Testing GF multiplication by 4...");
        
        // Test through decryption path: y[0] = gf_mult_04(col[2] ^ col[0])
        // col[0] is MSB(31:24), col[2] is bits 15:8
        
        // Scenario: y0_upper_bits_00 - bits 6,7 of (col[2]^col[0]) are 00
        test_byte = 8'h01; // bits 6,7 = 00
        test_input = {test_byte, 8'h00, test_byte, 8'h00}; // col[0]=0x01, col[1]=0, col[2]=0x01, col[3]=0
        mix_in = test_input;
        #1;
        check_dec(test_input, "y0_upper_bits_00", "REQ_GF_MULT_04");
        
        // Scenario: y0_upper_bits_01 - bit 6=1, bit 7=0
        test_byte = 8'h40; // bit 6=1, bit 7=0
        test_input = {8'h00, 8'h00, test_byte, 8'h00}; // col[0]=0, col[1]=0, col[2]=0x40, col[3]=0, XOR=0x40
        mix_in = test_input;
        #1;
        check_dec(test_input, "y0_upper_bits_01", "REQ_GF_MULT_04");
        
        // Scenario: y0_upper_bits_10 - bit 6=0, bit 7=1
        test_byte = 8'h80; // bit 6=0, bit 7=1
        test_input = {8'h00, 8'h00, test_byte, 8'h00}; // col[0]=0, col[1]=0, col[2]=0x80, col[3]=0, XOR=0x80
        mix_in = test_input;
        #1;
        check_dec(test_input, "y0_upper_bits_10", "REQ_GF_MULT_04");
        
        // Scenario: y0_upper_bits_11 - bits 6,7 both 1
        test_byte = 8'hC0; // bits 6,7 = 11
        test_input = {8'h00, 8'h00, test_byte, 8'h00}; // col[0]=0, col[1]=0, col[2]=0xC0, col[3]=0, XOR=0xC0
        mix_in = test_input;
        #1;
        check_dec(test_input, "y0_upper_bits_11", "REQ_GF_MULT_04");
        
        // y1 tests: y[1] = gf_mult_04(col[3] ^ col[1])
        // col[3] is LSB(7:0), col[1] is bits 23:16
        
        // Scenario: y1_upper_bits_00
        test_byte = 8'h01;
        test_input = {8'h00, test_byte, 8'h00, test_byte}; // col[0]=0, col[1]=0x01, col[2]=0, col[3]=0x01, XOR=0x00
        mix_in = test_input;
        #1;
        check_dec(test_input, "y1_upper_bits_00", "REQ_GF_MULT_04");
        
        // Scenario: y1_upper_bits_01
        test_byte = 8'h40;
        test_input = {8'h00, 8'h00, 8'h00, test_byte}; // col[0]=0, col[1]=0, col[2]=0, col[3]=0x40, XOR=0x40
        mix_in = test_input;
        #1;
        check_dec(test_input, "y1_upper_bits_01", "REQ_GF_MULT_04");
        
        // Scenario: y1_upper_bits_10
        test_byte = 8'h80;
        test_input = {8'h00, 8'h00, 8'h00, test_byte}; // col[0]=0, col[1]=0, col[2]=0, col[3]=0x80, XOR=0x80
        mix_in = test_input;
        #1;
        check_dec(test_input, "y1_upper_bits_10", "REQ_GF_MULT_04");
        
        // Scenario: y1_upper_bits_11
        test_byte = 8'hC0;
        test_input = {8'h00, 8'h00, 8'h00, test_byte}; // col[0]=0, col[1]=0, col[2]=0, col[3]=0xC0, XOR=0xC0
        mix_in = test_input;
        #1;
        check_dec(test_input, "y1_upper_bits_11", "REQ_GF_MULT_04");
        
        $display("[REQ_GF_MULT_04] PASSED");
    endtask

    // [REQ_ENC_SUM_PARTIAL] - Test sum_p computation
    task automatic test_enc_sum_partial();
        logic [31:0] test_val;
        
        $display("[REQ_ENC_SUM_PARTIAL] Testing sum_p computation...");
        
        // Scenario: sum_p0_nonzero - sum_p[0] = col[1]^col[2]^col[3] != 0
        test_val = 32'h00010203; // col[0]=0x00, col[1]=0x01, col[2]=0x02, col[3]=0x03
        mix_in = test_val;
        #1;
        check_enc(test_val, "sum_p0_nonzero", "REQ_ENC_SUM_PARTIAL");
        
        // Scenario: sum_p0_zero - sum_p[0] = 0
        test_val = 32'h01000000; // col[0]=0x01, col[1]=0x00, col[2]=0x00, col[3]=0x00
        mix_in = test_val;
        #1;
        check_enc(test_val, "sum_p0_zero", "REQ_ENC_SUM_PARTIAL");
        
        // Scenario: sum_p3_nonzero - sum_p[3] = col[0]^col[1]^col[2] != 0
        test_val = 32'h03020100; // col[0]=0x03, col[1]=0x02, col[2]=0x01, col[3]=0x00
        mix_in = test_val;
        #1;
        check_enc(test_val, "sum_p3_nonzero", "REQ_ENC_SUM_PARTIAL");
        
        // Scenario: sum_p3_zero - sum_p[3] = 0
        test_val = 32'h00000001; // col[0]=0x00, col[1]=0x00, col[2]=0x00, col[3]=0x01
        mix_in = test_val;
        #1;
        check_enc(test_val, "sum_p3_zero", "REQ_ENC_SUM_PARTIAL");
        
        $display("[REQ_ENC_SUM_PARTIAL] PASSED");
    endtask

    // [REQ_ENC_MIXCOLUMNS] - Test encryption MixColumns
    task automatic test_enc_mixcolumns();
        logic [31:0] test_val;
        
        $display("[REQ_ENC_MIXCOLUMNS] Testing encryption MixColumns...");
        
        // Scenario: byte0_input_nonzero - col[0] (MSB) non-zero
        test_val = 32'h01000000;
        mix_in = test_val;
        #1;
        check_enc(test_val, "byte0_input_nonzero", "REQ_ENC_MIXCOLUMNS");
        
        // Scenario: byte3_input_nonzero - col[3] (LSB) non-zero
        test_val = 32'h00000001;
        mix_in = test_val;
        #1;
        check_enc(test_val, "byte3_input_nonzero", "REQ_ENC_MIXCOLUMNS");
        
        // Scenario: all_bytes_distinct
        test_val = 32'h04030201;
        mix_in = test_val;
        #1;
        check_enc(test_val, "all_bytes_distinct", "REQ_ENC_MIXCOLUMNS");
        
        // Additional: zero input
        test_val = 32'h00000000;
        mix_in = test_val;
        #1;
        check_enc(test_val, "zero_input", "REQ_ENC_MIXCOLUMNS");
        
        // Additional: all ones
        test_val = 32'hFFFFFFFF;
        mix_in = test_val;
        #1;
        check_enc(test_val, "all_ones", "REQ_ENC_MIXCOLUMNS");
        
        $display("[REQ_ENC_MIXCOLUMNS] PASSED");
    endtask

    // [REQ_DEC_Y0_Y1] - Test y[0] and y[1] computation
    task automatic test_dec_y0_y1();
        logic [31:0] test_val;
        
        $display("[REQ_DEC_Y0_Y1] Testing y[0] and y[1] computation...");
        
        // Scenario: y0_input_nonzero - col[2]^col[0] != 0
        test_val = 32'h00010000; // col[0]=0x00, col[1]=0x00, col[2]=0x01, col[3]=0x00, XOR=0x01
        mix_in = test_val;
        #1;
        check_dec(test_val, "y0_input_nonzero", "REQ_DEC_Y0_Y1");
        
        // Scenario: y1_input_nonzero - col[3]^col[1] != 0
        test_val = 32'h00000001; // col[0]=0x00, col[1]=0x00, col[2]=0x00, col[3]=0x01, XOR=0x01
        mix_in = test_val;
        #1;
        check_dec(test_val, "y1_input_nonzero", "REQ_DEC_Y0_Y1");
        
        // Scenario: both_inputs_nonzero
        test_val = 32'h00010001; // col[0]=0x00, col[1]=0x00, col[2]=0x01, col[3]=0x01
        mix_in = test_val;
        #1;
        check_dec(test_val, "both_inputs_nonzero", "REQ_DEC_Y0_Y1");
        
        $display("[REQ_DEC_Y0_Y1] PASSED");
    endtask

    // [REQ_DEC_Y2] - Test y[2] computation
    task automatic test_dec_y2();
        logic [31:0] test_val;
        
        $display("[REQ_DEC_Y2] Testing y[2] computation...");
        
        // Scenario: y0_y1_distinct - y[0] != y[1]
        // y[0] = gf_mult_04(col[2]^col[0]), y[1] = gf_mult_04(col[3]^col[1])
        // Set col[0]=0x00, col[2]=0x01 => y[0] = gf_mult_04(0x01) = 0x04
        // Set col[1]=0x00, col[3]=0x02 => y[1] = gf_mult_04(0x02) = 0x08
        test_val = 32'h00010002; // col[0]=0x00, col[1]=0x00, col[2]=0x01, col[3]=0x02
        mix_in = test_val;
        #1;
        check_dec(test_val, "y0_y1_distinct", "REQ_DEC_Y2");
        
        // Scenario: y0_y1_same - y[0] == y[1]
        // Set col[0]=0x00, col[2]=0x01 => y[0] = gf_mult_04(0x01) = 0x04
        // Set col[1]=0x00, col[3]=0x01 => y[1] = gf_mult_04(0x01) = 0x04
        test_val = 32'h00010001; // col[0]=0x00, col[1]=0x00, col[2]=0x01, col[3]=0x01
        mix_in = test_val;
        #1;
        check_dec(test_val, "y0_y1_same", "REQ_DEC_Y2");
        
        $display("[REQ_DEC_Y2] PASSED");
    endtask

    // [REQ_DEC_MIXCOLUMNS] - Test decryption MixColumns
    task automatic test_dec_mixcolumns();
        logic [31:0] test_val;
        
        $display("[REQ_DEC_MIXCOLUMNS] Testing decryption MixColumns...");
        
        // Scenario: dec_input_nonzero
        test_val = 32'h01000000;
        mix_in = test_val;
        #1;
        check_dec(test_val, "dec_input_nonzero", "REQ_DEC_MIXCOLUMNS");
        
        // Scenario: dec_all_bytes_distinct
        test_val = 32'h04030201;
        mix_in = test_val;
        #1;
        check_dec(test_val, "dec_all_bytes_distinct", "REQ_DEC_MIXCOLUMNS");
        
        // Scenario: dec_y0_y1_distinct
        test_val = 32'h00010002;
        mix_in = test_val;
        #1;
        check_dec(test_val, "dec_y0_y1_distinct", "REQ_DEC_MIXCOLUMNS");
        
        // Scenario: dec_zero_input
        test_val = 32'h00000000;
        mix_in = test_val;
        #1;
        check_dec(test_val, "dec_zero_input", "REQ_DEC_MIXCOLUMNS");
        
        // Additional: all ones
        test_val = 32'hFFFFFFFF;
        mix_in = test_val;
        #1;
        check_dec(test_val, "all_ones", "REQ_DEC_MIXCOLUMNS");
        
        $display("[REQ_DEC_MIXCOLUMNS] PASSED");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        $display("========================================");
        $display("Starting mix_columns testbench");
        $display("========================================");
        
        // Initialize input
        mix_in = 32'h00000000;
        #10;
        
        // Run all tests
        test_byte_extraction();
        test_gf_mult_02();
        test_gf_mult_04();
        test_enc_sum_partial();
        test_enc_mixcolumns();
        test_dec_y0_y1();
        test_dec_y2();
        test_dec_mixcolumns();
        
        $display("========================================");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

endmodule
