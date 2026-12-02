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
function automatic logic [7:0] aes_mult_02_ref(input logic [7:0] a);
    logic [7:0] result;
    result = a << 1;
    if (a[7]) result = result ^ 8'h1b;
    return result;
endfunction

function automatic logic [7:0] aes_mult_04_ref(input logic [7:0] a);
    logic [7:0] y0, y1;
    y0 = a << 1;
    if (a[7]) y0 = y0 ^ 8'h1b;
    y1 = y0 << 1;
    if (y0[7]) y1 = y1 ^ 8'h1b;
    return y1;
endfunction

// Reference model for mix_columns
task automatic compute_ref(
    input logic [31:0] mix_in,
    output logic [31:0] mix_out_enc_ref,
    output logic [31:0] mix_out_dec_ref
);
    logic [7:0] col [4];
    logic [7:0] sum_p [4];
    logic [7:0] y [3];
    logic [7:0] enc_bytes [4];
    logic [7:0] dec_bytes [4];
    
    // Byte extraction
    for (int i = 0; i < 4; i++) begin
        col[i] = mix_in[8*i +: 8];
    end
    
    // Encryption partial sums
    for (int j = 0; j < 4; j++) begin
        sum_p[j] = 8'h00;
        for (int k = 0; k < 4; k++) begin
            if (k != j) sum_p[j] = sum_p[j] ^ col[k];
        end
    end
    
    // Encryption output
    for (int j = 0; j < 4; j++) begin
        enc_bytes[j] = aes_mult_02_ref(col[j] ^ col[(j+3)%4]) ^ sum_p[j];
    end
    
    // Decryption intermediates
    y[0] = aes_mult_04_ref(col[2] ^ col[0]);
    y[1] = aes_mult_04_ref(col[3] ^ col[1]);
    y[2] = aes_mult_02_ref(y[1] ^ y[0]);
    
    // Decryption output - correct AES inverse MixColumns
    dec_bytes[0] = enc_bytes[0] ^ y[2] ^ y[0];
    dec_bytes[1] = enc_bytes[1] ^ y[2] ^ y[1];
    dec_bytes[2] = enc_bytes[2] ^ y[2] ^ y[0];
    dec_bytes[3] = enc_bytes[3] ^ y[2] ^ y[1];
    
    // Pack outputs
    mix_out_enc_ref = {enc_bytes[3], enc_bytes[2], enc_bytes[1], enc_bytes[0]};
    mix_out_dec_ref = {dec_bytes[3], dec_bytes[2], dec_bytes[1], dec_bytes[0]};
endtask

// Test task for full vector verification
task automatic check_vector(input logic [31:0] test_input, input string test_name);
    logic [31:0] enc_ref, dec_ref;
    compute_ref(test_input, enc_ref, dec_ref);
    
    // Apply stimulus
    mix_in = test_input;
    
    // Allow combinational logic to settle
    #10;
    
    if (mix_out_enc !== enc_ref) begin
        $fatal(1, "FAIL [%s]: mix_out_enc mismatch. Input=%h Expected=%h Got=%h", 
               test_name, test_input, enc_ref, mix_out_enc);
    end
    if (mix_out_dec !== dec_ref) begin
        $fatal(1, "FAIL [%s]: mix_out_dec mismatch. Input=%h Expected=%h Got=%h", 
               test_name, test_input, dec_ref, mix_out_dec);
    end
endtask

// Test task for specific byte extraction scenarios
task automatic check_byte_extraction();
    // [REQ_BYTE_EXTRACTION] byte0_distinct - verify through full transformation
    check_vector(32'h000000A5, "REQ_BYTE_EXTRACTION_byte0_distinct");
    
    // [REQ_BYTE_EXTRACTION] byte3_distinct - verify through full transformation
    check_vector(32'hA5000000, "REQ_BYTE_EXTRACTION_byte3_distinct");
    
    // [REQ_BYTE_EXTRACTION] all_bytes_distinct - verify through full transformation
    check_vector(32'hA5B6C7D8, "REQ_BYTE_EXTRACTION_all_bytes_distinct");
endtask

// Test task for GF multiplication by 2 scenarios
task automatic check_gf_mult_02();
    logic [7:0] test_byte;
    logic [7:0] expected;
    
    // [REQ_GF_MULT_02] operand_msb_set
    test_byte = 8'h80;
    expected = aes_mult_02_ref(test_byte);
    if (expected !== 8'h1b) begin
        $fatal(1, "FAIL [REQ_GF_MULT_02]: operand_msb_set - expected 0x1b, got 0x%02h", expected);
    end
    
    // [REQ_GF_MULT_02] operand_msb_clear
    test_byte = 8'h40;
    expected = aes_mult_02_ref(test_byte);
    if (expected !== 8'h80) begin
        $fatal(1, "FAIL [REQ_GF_MULT_02]: operand_msb_clear - expected 0x80, got 0x%02h", expected);
    end
    
    // Verify through DUT with specific patterns
    check_vector(32'h00000080, "REQ_GF_MULT_02_msb_set_dut");
    check_vector(32'h00000040, "REQ_GF_MULT_02_msb_clear_dut");
endtask

// Test task for GF multiplication by 4 scenarios
task automatic check_gf_mult_04();
    logic [7:0] test_byte;
    logic [7:0] expected;
    
    // [REQ_GF_MULT_04] y0_upper_bits_00
    test_byte = 8'h10;
    expected = aes_mult_04_ref(test_byte);
    if (expected !== 8'h40) begin
        $fatal(1, "FAIL [REQ_GF_MULT_04]: y0_upper_bits_00 - expected 0x40, got 0x%02h", expected);
    end
    
    // [REQ_GF_MULT_04] y0_upper_bits_01
    test_byte = 8'h30;
    expected = aes_mult_04_ref(test_byte);
    if (expected !== 8'hC0) begin
        $fatal(1, "FAIL [REQ_GF_MULT_04]: y0_upper_bits_01 - expected 0xC0, got 0x%02h", expected);
    end
    
    // [REQ_GF_MULT_04] y0_upper_bits_10
    test_byte = 8'h50;
    expected = aes_mult_04_ref(test_byte);
    if (expected !== 8'hA0) begin
        $fatal(1, "FAIL [REQ_GF_MULT_04]: y0_upper_bits_10 - expected 0xA0, got 0x%02h", expected);
    end
    
    // [REQ_GF_MULT_04] y0_upper_bits_11
    test_byte = 8'h70;
    expected = aes_mult_04_ref(test_byte);
    if (expected !== 8'hC0) begin
        $fatal(1, "FAIL [REQ_GF_MULT_04]: y0_upper_bits_11 - expected 0xC0, got 0x%02h", expected);
    end
    
    // [REQ_GF_MULT_04] y1_upper_bits_00
    test_byte = 8'h08;
    expected = aes_mult_04_ref(test_byte);
    if (expected !== 8'h20) begin
        $fatal(1, "FAIL [REQ_GF_MULT_04]: y1_upper_bits_00 - expected 0x20, got 0x%02h", expected);
    end
    
    // [REQ_GF_MULT_04] y1_upper_bits_01
    test_byte = 8'h18;
    expected = aes_mult_04_ref(test_byte);
    if (expected !== 8'h60) begin
        $fatal(1, "FAIL [REQ_GF_MULT_04]: y1_upper_bits_01 - expected 0x60, got 0x%02h", expected);
    end
    
    // [REQ_GF_MULT_04] y1_upper_bits_10
    test_byte = 8'h28;
    expected = aes_mult_04_ref(test_byte);
    if (expected !== 8'hA0) begin
        $fatal(1, "FAIL [REQ_GF_MULT_04]: y1_upper_bits_10 - expected 0xA0, got 0x%02h", expected);
    end
    
    // [REQ_GF_MULT_04] y1_upper_bits_11
    test_byte = 8'h38;
    expected = aes_mult_04_ref(test_byte);
    if (expected !== 8'hE0) begin
        $fatal(1, "FAIL [REQ_GF_MULT_04]: y1_upper_bits_11 - expected 0xE0, got 0x%02h", expected);
    end
    
    // Verify through DUT with specific patterns
    check_vector(32'h00000010, "REQ_GF_MULT_04_y0_00_dut");
    check_vector(32'h00000030, "REQ_GF_MULT_04_y0_01_dut");
    check_vector(32'h00000050, "REQ_GF_MULT_04_y0_10_dut");
    check_vector(32'h00000070, "REQ_GF_MULT_04_y0_11_dut");
    check_vector(32'h00000008, "REQ_GF_MULT_04_y1_00_dut");
    check_vector(32'h00000018, "REQ_GF_MULT_04_y1_01_dut");
    check_vector(32'h00000028, "REQ_GF_MULT_04_y1_10_dut");
    check_vector(32'h00000038, "REQ_GF_MULT_04_y1_11_dut");
endtask

// Test task for encryption partial sum scenarios
task automatic check_enc_sum_partial();
    // [REQ_ENC_SUM_PARTIAL] sum_p0_nonzero - verify through full transformation
    check_vector(32'h00010203, "REQ_ENC_SUM_PARTIAL_sum_p0_nonzero");
    
    // [REQ_ENC_SUM_PARTIAL] sum_p0_zero - verify through full transformation
    check_vector(32'h00000000, "REQ_ENC_SUM_PARTIAL_sum_p0_zero");
    
    // [REQ_ENC_SUM_PARTIAL] sum_p3_nonzero - verify through full transformation
    check_vector(32'h01020304, "REQ_ENC_SUM_PARTIAL_sum_p3_nonzero");
    
    // [REQ_ENC_SUM_PARTIAL] sum_p3_zero - verify through full transformation
    check_vector(32'h00000000, "REQ_ENC_SUM_PARTIAL_sum_p3_zero");
endtask

// Test task for encryption MixColumns scenarios
task automatic check_enc_mixcolumns();
    // [REQ_ENC_MIXCOLUMNS] byte0_input_nonzero
    check_vector(32'h00000001, "REQ_ENC_MIXCOLUMNS_byte0_input_nonzero");
    
    // [REQ_ENC_MIXCOLUMNS] byte3_input_nonzero
    check_vector(32'h01000000, "REQ_ENC_MIXCOLUMNS_byte3_input_nonzero");
    
    // [REQ_ENC_MIXCOLUMNS] all_bytes_distinct
    check_vector(32'hA5B6C7D8, "REQ_ENC_MIXCOLUMNS_all_bytes_distinct");
endtask

// Test task for decryption y0/y1 scenarios
task automatic check_dec_y0_y1();
    // [REQ_DEC_Y0_Y1] y0_input_nonzero - verify through full transformation
    check_vector(32'h00000001, "REQ_DEC_Y0_Y1_y0_input_nonzero");
    
    // [REQ_DEC_Y0_Y1] y1_input_nonzero - verify through full transformation
    check_vector(32'h00000100, "REQ_DEC_Y0_Y1_y1_input_nonzero");
    
    // [REQ_DEC_Y0_Y1] both_inputs_nonzero - verify through full transformation
    check_vector(32'h01000100, "REQ_DEC_Y0_Y1_both_inputs_nonzero");
endtask

// Test task for decryption y2 scenarios
task automatic check_dec_y2();
    // [REQ_DEC_Y2] y0_y1_distinct - verify through full transformation
    check_vector(32'h01020304, "REQ_DEC_Y2_y0_y1_distinct");
    
    // [REQ_DEC_Y2] y0_y1_same - verify through full transformation
    check_vector(32'h00000000, "REQ_DEC_Y2_y0_y1_same");
endtask

// Test task for decryption MixColumns scenarios
task automatic check_dec_mixcolumns();
    // [REQ_DEC_MIXCOLUMNS] dec_input_nonzero
    check_vector(32'h00000001, "REQ_DEC_MIXCOLUMNS_dec_input_nonzero");
    
    // [REQ_DEC_MIXCOLUMNS] dec_all_bytes_distinct
    check_vector(32'hA5B6C7D8, "REQ_DEC_MIXCOLUMNS_dec_all_bytes_distinct");
    
    // [REQ_DEC_MIXCOLUMNS] dec_y0_y1_distinct
    check_vector(32'h01020304, "REQ_DEC_MIXCOLUMNS_dec_y0_y1_distinct");
    
    // [REQ_DEC_MIXCOLUMNS] dec_zero_input
    check_vector(32'h00000000, "REQ_DEC_MIXCOLUMNS_dec_zero_input");
endtask

// Main test sequence
initial begin
    $display("Starting mix_columns testbench...");
    
    // Initialize inputs
    mix_in = 32'h00000000;
    
    // Allow DUT to initialize
    #10;
    
    // Run all requirement checks
    check_byte_extraction();
    check_gf_mult_02();
    check_gf_mult_04();
    check_enc_sum_partial();
    check_enc_mixcolumns();
    check_dec_y0_y1();
    check_dec_y2();
    check_dec_mixcolumns();
    
    // Additional edge cases
    check_vector(32'hFFFFFFFF, "all_ones");
    check_vector(32'h12345678, "random_pattern");
    check_vector(32'hDEADBEEF, "dead_beef");
    check_vector(32'h01010101, "repeated_bytes");
    check_vector(32'h80808080, "msb_set_all_bytes");
    check_vector(32'h7F7F7F7F, "msb_clear_all_bytes");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
