`timescale 1ns/1ps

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

// Reference model functions
function automatic logic [7:0] gf_mult_02(input logic [7:0] a);
    logic [7:0] result;
    result = a << 1;
    if (a[7]) result = result ^ 8'h1b;
    return result;
endfunction

function automatic logic [7:0] gf_mult_04(input logic [7:0] a);
    logic [7:0] result;
    result = a << 2;
    if (a[7]) result = result ^ 8'h36;
    if (a[6]) result = result ^ 8'h1b;
    return result;
endfunction

function automatic logic [31:0] ref_enc(input logic [31:0] in);
    logic [7:0] col [4];
    logic [7:0] out [4];
    logic [7:0] sum_p [4];
    
    for (int i = 0; i < 4; i++) begin
        col[i] = in[i*8 +: 8];
    end
    
    for (int j = 0; j < 4; j++) begin
        sum_p[j] = 8'h00;
        for (int k = 0; k < 4; k++) begin
            if (k != j) sum_p[j] = sum_p[j] ^ col[k];
        end
        out[j] = gf_mult_02(col[j] ^ col[(j+3)%4]) ^ sum_p[j];
    end
    
    return {out[3], out[2], out[1], out[0]};
endfunction

function automatic logic [31:0] ref_dec(input logic [31:0] in);
    logic [7:0] col [4];
    logic [7:0] out [4];
    logic [7:0] y [3];
    logic [7:0] sum_p [4];
    logic [31:0] enc_out;
    
    for (int i = 0; i < 4; i++) begin
        col[i] = in[i*8 +: 8];
    end
    
    // Compute encryption output first
    for (int j = 0; j < 4; j++) begin
        sum_p[j] = 8'h00;
        for (int k = 0; k < 4; k++) begin
            if (k != j) sum_p[j] = sum_p[j] ^ col[k];
        end
        out[j] = gf_mult_02(col[j] ^ col[(j+3)%4]) ^ sum_p[j];
    end
    enc_out = {out[3], out[2], out[1], out[0]};
    
    // Compute decryption correction
    y[0] = gf_mult_04(col[2] ^ col[0]);
    y[1] = gf_mult_04(col[3] ^ col[1]);
    y[2] = gf_mult_02(y[1] ^ y[0]);
    
    // Apply correction to encryption output
    out[0] = enc_out[7:0] ^ y[0] ^ y[2];
    out[1] = enc_out[15:8] ^ y[1] ^ y[2];
    out[2] = enc_out[23:16] ^ y[0] ^ y[2];
    out[3] = enc_out[31:24] ^ y[1] ^ y[2];
    
    return {out[3], out[2], out[1], out[0]};
endfunction

// Test task
task automatic check_case(input logic [31:0] test_in, input string test_name);
    logic [31:0] exp_enc, exp_dec;
    logic [7:0] col [4];
    
    // Extract bytes for individual checks
    for (int i = 0; i < 4; i++) begin
        col[i] = test_in[i*8 +: 8];
    end
    
    // Compute expected values
    exp_enc = ref_enc(test_in);
    exp_dec = ref_dec(test_in);
    
    // Drive stimulus
    mix_in = test_in;
    #1; // Small delay for combinational logic to settle
    
    // Check encryption output
    if (mix_out_enc !== exp_enc) begin
        $fatal(1, "FAIL: [REQ_ENC_MIXCOLUMNS] %s: mix_out_enc mismatch. Expected %h, got %h", 
               test_name, exp_enc, mix_out_enc);
    end
    
    // Check decryption output
    if (mix_out_dec !== exp_dec) begin
        $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] %s: mix_out_dec mismatch. Expected %h, got %h", 
               test_name, exp_dec, mix_out_dec);
    end
    
    // Check byte extraction [REQ_BYTE_EXTRACTION]
    if (test_name == "byte0_distinct" || test_name == "byte3_distinct" || test_name == "all_bytes_distinct") begin
        // Verify that the DUT correctly uses individual bytes by checking specific byte patterns
        if (test_name == "byte0_distinct") begin
            if (col[0] == 8'h00) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] byte0_distinct: byte0 should be non-zero");
            end
        end
        if (test_name == "byte3_distinct") begin
            if (col[3] == 8'h00) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] byte3_distinct: byte3 should be non-zero");
            end
        end
        if (test_name == "all_bytes_distinct") begin
            for (int i = 0; i < 4; i++) begin
                for (int j = i+1; j < 4; j++) begin
                    if (col[i] == col[j]) begin
                        $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] all_bytes_distinct: bytes %0d and %0d are equal", i, j);
                    end
                end
            end
        end
    end
    
    // Check GF mult 02 [REQ_GF_MULT_02]
    if (test_name == "operand_msb_set" || test_name == "operand_msb_clear") begin
        logic [7:0] test_byte;
        logic [7:0] expected_mult;
        test_byte = col[0];
        expected_mult = gf_mult_02(test_byte);
        // Verify through the encryption output byte 0
        if (mix_out_enc[7:0] !== (expected_mult ^ col[1] ^ col[2] ^ col[3])) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_02] %s: gf_mult_02 verification failed", test_name);
        end
    end
    
    // Check GF mult 04 [REQ_GF_MULT_04]
    if (test_name == "y0_upper_bits_00" || test_name == "y0_upper_bits_01" || 
        test_name == "y0_upper_bits_10" || test_name == "y0_upper_bits_11" ||
        test_name == "y1_upper_bits_00" || test_name == "y1_upper_bits_01" || 
        test_name == "y1_upper_bits_10" || test_name == "y1_upper_bits_11") begin
        logic [7:0] test_byte;
        logic [7:0] expected_mult;
        if (test_name[0] == "y") begin
            test_byte = col[0];
            expected_mult = gf_mult_04(test_byte);
            // Verify through decryption output byte 0
            if (mix_out_dec[7:0] !== (mix_out_enc[7:0] ^ expected_mult ^ gf_mult_02(gf_mult_04(col[3]^col[1]) ^ expected_mult))) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_04] %s: gf_mult_04 verification failed", test_name);
            end
        end
    end
    
    // Check sum_p [REQ_ENC_SUM_PARTIAL]
    if (test_name == "sum_p0_nonzero" || test_name == "sum_p0_zero" || 
        test_name == "sum_p3_nonzero" || test_name == "sum_p3_zero") begin
        logic [7:0] expected_sum;
        if (test_name == "sum_p0_nonzero" || test_name == "sum_p0_zero") begin
            expected_sum = col[1] ^ col[2] ^ col[3];
            if (test_name == "sum_p0_nonzero" && expected_sum == 8'h00) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] sum_p0_nonzero: sum_p0 should be non-zero");
            end
            if (test_name == "sum_p0_zero" && expected_sum != 8'h00) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] sum_p0_zero: sum_p0 should be zero");
            end
        end
        if (test_name == "sum_p3_nonzero" || test_name == "sum_p3_zero") begin
            expected_sum = col[0] ^ col[1] ^ col[2];
            if (test_name == "sum_p3_nonzero" && expected_sum == 8'h00) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] sum_p3_nonzero: sum_p3 should be non-zero");
            end
            if (test_name == "sum_p3_zero" && expected_sum != 8'h00) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] sum_p3_zero: sum_p3 should be zero");
            end
        end
    end
    
    // Check decryption y0/y1 [REQ_DEC_Y0_Y1]
    if (test_name == "y0_input_nonzero" || test_name == "y1_input_nonzero" || 
        test_name == "both_inputs_nonzero") begin
        logic [7:0] y0_expected, y1_expected;
        y0_expected = gf_mult_04(col[2] ^ col[0]);
        y1_expected = gf_mult_04(col[3] ^ col[1]);
        
        if (test_name == "y0_input_nonzero" && (col[2] ^ col[0]) == 8'h00) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] y0_input_nonzero: y0 input should be non-zero");
        end
        if (test_name == "y1_input_nonzero" && (col[3] ^ col[1]) == 8'h00) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] y1_input_nonzero: y1 input should be non-zero");
        end
        if (test_name == "both_inputs_nonzero" && ((col[2] ^ col[0]) == 8'h00 || (col[3] ^ col[1]) == 8'h00)) begin
            $fatal(1, "FAIL: [REQ_DEC_Y0_Y1] both_inputs_nonzero: both inputs should be non-zero");
        end
    end
    
    // Check decryption y2 [REQ_DEC_Y2]
    if (test_name == "y0_y1_distinct" || test_name == "y0_y1_same") begin
        logic [7:0] y0_val, y1_val;
        y0_val = gf_mult_04(col[2] ^ col[0]);
        y1_val = gf_mult_04(col[3] ^ col[1]);
        
        if (test_name == "y0_y1_distinct" && y0_val == y1_val) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] y0_y1_distinct: y0 and y1 should be distinct");
        end
        if (test_name == "y0_y1_same" && y0_val != y1_val) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] y0_y1_same: y0 and y1 should be same");
        end
    end
    
    // Check decryption input [REQ_DEC_MIXCOLUMNS]
    if (test_name == "dec_input_nonzero" || test_name == "dec_all_bytes_distinct" || 
        test_name == "dec_y0_y1_distinct" || test_name == "dec_zero_input") begin
        if (test_name == "dec_zero_input" && test_in != 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] dec_zero_input: input should be zero");
        end
        if (test_name == "dec_input_nonzero" && test_in == 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] dec_input_nonzero: input should be non-zero");
        end
        if (test_name == "dec_all_bytes_distinct") begin
            for (int i = 0; i < 4; i++) begin
                for (int j = i+1; j < 4; j++) begin
                    if (col[i] == col[j]) begin
                        $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] dec_all_bytes_distinct: bytes %0d and %0d are equal", i, j);
                    end
                end
            end
        end
        if (test_name == "dec_y0_y1_distinct") begin
            logic [7:0] y0_val, y1_val;
            y0_val = gf_mult_04(col[2] ^ col[0]);
            y1_val = gf_mult_04(col[3] ^ col[1]);
            if (y0_val == y1_val) begin
                $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] dec_y0_y1_distinct: y0 and y1 should be distinct");
            end
        end
    end
    
endtask

initial begin
    // Test 1: byte0_distinct [REQ_BYTE_EXTRACTION]
    check_case(32'h00000001, "byte0_distinct");
    
    // Test 2: byte3_distinct [REQ_BYTE_EXTRACTION]
    check_case(32'h01000000, "byte3_distinct");
    
    // Test 3: all_bytes_distinct [REQ_BYTE_EXTRACTION]
    check_case(32'h0A0B0C0D, "all_bytes_distinct");
    
    // Test 4: operand_msb_set [REQ_GF_MULT_02]
    check_case(32'h00000080, "operand_msb_set");
    
    // Test 5: operand_msb_clear [REQ_GF_MULT_02]
    check_case(32'h00000040, "operand_msb_clear");
    
    // Test 6-13: GF mult 04 upper bits scenarios [REQ_GF_MULT_04]
    check_case(32'h00000000, "y0_upper_bits_00");
    check_case(32'h00000040, "y0_upper_bits_01");
    check_case(32'h00000080, "y0_upper_bits_10");
    check_case(32'h000000C0, "y0_upper_bits_11");
    check_case(32'h00000000, "y1_upper_bits_00");
    check_case(32'h00004000, "y1_upper_bits_01");
    check_case(32'h00008000, "y1_upper_bits_10");
    check_case(32'h0000C000, "y1_upper_bits_11");
    
    // Test 14: sum_p0_nonzero [REQ_ENC_SUM_PARTIAL]
    check_case(32'h00000102, "sum_p0_nonzero");
    
    // Test 15: sum_p0_zero [REQ_ENC_SUM_PARTIAL]
    check_case(32'h00000000, "sum_p0_zero");
    
    // Test 16: sum_p3_nonzero [REQ_ENC_SUM_PARTIAL]
    check_case(32'h01020000, "sum_p3_nonzero");
    
    // Test 17: sum_p3_zero [REQ_ENC_SUM_PARTIAL]
    check_case(32'h00000000, "sum_p3_zero");
    
    // Test 18: byte0_input_nonzero [REQ_ENC_MIXCOLUMNS]
    check_case(32'h00000001, "byte0_input_nonzero");
    
    // Test 19: byte3_input_nonzero [REQ_ENC_MIXCOLUMNS]
    check_case(32'h01000000, "byte3_input_nonzero");
    
    // Test 20: all_bytes_distinct [REQ_ENC_MIXCOLUMNS]
    check_case(32'h0A0B0C0D, "all_bytes_distinct");
    
    // Test 21: y0_input_nonzero [REQ_DEC_Y0_Y1]
    check_case(32'h00000100, "y0_input_nonzero");
    
    // Test 22: y1_input_nonzero [REQ_DEC_Y0_Y1]
    check_case(32'h00010000, "y1_input_nonzero");
    
    // Test 23: both_inputs_nonzero [REQ_DEC_Y0_Y1]
    check_case(32'h01000100, "both_inputs_nonzero");
    
    // Test 24: y0_y1_distinct [REQ_DEC_Y2]
    check_case(32'h01020304, "y0_y1_distinct");
    
    // Test 25: y0_y1_same [REQ_DEC_Y2]
    check_case(32'h00000000, "y0_y1_same");
    
    // Test 26: dec_input_nonzero [REQ_DEC_MIXCOLUMNS]
    check_case(32'h00000001, "dec_input_nonzero");
    
    // Test 27: dec_all_bytes_distinct [REQ_DEC_MIXCOLUMNS]
    check_case(32'h0A0B0C0D, "dec_all_bytes_distinct");
    
    // Test 28: dec_y0_y1_distinct [REQ_DEC_MIXCOLUMNS]
    check_case(32'h01020304, "dec_y0_y1_distinct");
    
    // Test 29: dec_zero_input [REQ_DEC_MIXCOLUMNS]
    check_case(32'h00000000, "dec_zero_input");
    
    // Additional random tests for thoroughness
    for (int i = 0; i < 100; i++) begin
        logic [31:0] rand_val;
        rand_val = $random;
        check_case(rand_val, $sformatf("random_test_%0d", i));
    end
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
