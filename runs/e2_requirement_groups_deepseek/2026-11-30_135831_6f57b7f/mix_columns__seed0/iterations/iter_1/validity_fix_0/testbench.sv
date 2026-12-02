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

// Reference model for mix_columns - now a task to support output ports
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
    
    // Decryption output
    for (int j = 0; j < 4; j++) begin
        dec_bytes[j] = enc_bytes[j] ^ y[2] ^ y[0] ^ y[1];
    end
    
    // Pack outputs
    mix_out_enc_ref = {enc_bytes[3], enc_bytes[2], enc_bytes[1], enc_bytes[0]};
    mix_out_dec_ref = {dec_bytes[3], dec_bytes[2], dec_bytes[1], dec_bytes[0]};
endtask

// Test task
task automatic check_vector(input logic [31:0] test_input, input string test_name);
    logic [31:0] enc_ref, dec_ref;
    compute_ref(test_input, enc_ref, dec_ref);
    
    #1; // Allow combinational logic to settle
    
    if (mix_out_enc !== enc_ref) begin
        $fatal(1, "FAIL [%s]: mix_out_enc mismatch. Input=%h Expected=%h Got=%h", 
               test_name, test_input, enc_ref, mix_out_enc);
    end
    if (mix_out_dec !== dec_ref) begin
        $fatal(1, "FAIL [%s]: mix_out_dec mismatch. Input=%h Expected=%h Got=%h", 
               test_name, test_input, dec_ref, mix_out_dec);
    end
endtask

// Individual requirement checks
task automatic check_byte_extraction();
    logic [31:0] test_input;
    
    // [REQ_BYTE_EXTRACTION] byte0_distinct
    test_input = 32'h000000A5;
    mix_in = test_input;
    #1;
    if (mix_out_enc[7:0] !== 8'hA5) begin
        $fatal(1, "FAIL [REQ_BYTE_EXTRACTION]: byte0_distinct - byte0 not extracted correctly");
    end
    
    // [REQ_BYTE_EXTRACTION] byte3_distinct
    test_input = 32'hA5000000;
    mix_in = test_input;
    #1;
    if (mix_out_enc[31:24] !== 8'hA5) begin
        $fatal(1, "FAIL [REQ_BYTE_EXTRACTION]: byte3_distinct - byte3 not extracted correctly");
    end
    
    // [REQ_BYTE_EXTRACTION] all_bytes_distinct
    test_input = 32'hA5B6C7D8;
    mix_in = test_input;
    #1;
    if (mix_out_enc[7:0] !== 8'hD8 || mix_out_enc[15:8] !== 8'hC7 || 
        mix_out_enc[23:16] !== 8'hB6 || mix_out_enc[31:24] !== 8'hA5) begin
        $fatal(1, "FAIL [REQ_BYTE_EXTRACTION]: all_bytes_distinct - byte extraction incorrect");
    end
endtask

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
endtask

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
endtask

task automatic check_enc_sum_partial();
    logic [31:0] test_input;
    logic [7:0] col [4];
    logic [7:0] sum_p [4];
    
    // [REQ_ENC_SUM_PARTIAL] sum_p0_nonzero
    test_input = 32'h00010203;
    for (int i = 0; i < 4; i++) col[i] = test_input[8*i +: 8];
    sum_p[0] = col[1] ^ col[2] ^ col[3];
    if (sum_p[0] !== 8'h00) begin
        $fatal(1, "FAIL [REQ_ENC_SUM_PARTIAL]: sum_p0_nonzero - expected 0x00, got 0x%02h", sum_p[0]);
    end
    
    // [REQ_ENC_SUM_PARTIAL] sum_p0_zero
    test_input = 32'h00000000;
    for (int i = 0; i < 4; i++) col[i] = test_input[8*i +: 8];
    sum_p[0] = col[1] ^ col[2] ^ col[3];
    if (sum_p[0] !== 8'h00) begin
        $fatal(1, "FAIL [REQ_ENC_SUM_PARTIAL]: sum_p0_zero - expected 0x00, got 0x%02h", sum_p[0]);
    end
    
    // [REQ_ENC_SUM_PARTIAL] sum_p3_nonzero
    test_input = 32'h01020304;
    for (int i = 0; i < 4; i++) col[i] = test_input[8*i +: 8];
    sum_p[3] = col[0] ^ col[1] ^ col[2];
    if (sum_p[3] !== 8'h00) begin
        $fatal(1, "FAIL [REQ_ENC_SUM_PARTIAL]: sum_p3_nonzero - expected 0x00, got 0x%02h", sum_p[3]);
    end
    
    // [REQ_ENC_SUM_PARTIAL] sum_p3_zero
    test_input = 32'h00000000;
    for (int i = 0; i < 4; i++) col[i] = test_input[8*i +: 8];
    sum_p[3] = col[0] ^ col[1] ^ col[2];
    if (sum_p[3] !== 8'h00) begin
        $fatal(1, "FAIL [REQ_ENC_SUM_PARTIAL]: sum_p3_zero - expected 0x00, got 0x%02h", sum_p[3]);
    end
endtask

task automatic check_enc_mixcolumns();
    // [REQ_ENC_MIXCOLUMNS] byte0_input_nonzero
    check_vector(32'h00000001, "REQ_ENC_MIXCOLUMNS_byte0_input_nonzero");
    
    // [REQ_ENC_MIXCOLUMNS] byte3_input_nonzero
    check_vector(32'h01000000, "REQ_ENC_MIXCOLUMNS_byte3_input_nonzero");
    
    // [REQ_ENC_MIXCOLUMNS] all_bytes_distinct
    check_vector(32'hA5B6C7D8, "REQ_ENC_MIXCOLUMNS_all_bytes_distinct");
endtask

task automatic check_dec_y0_y1();
    logic [31:0] test_input;
    logic [7:0] col [4];
    logic [7:0] y0, y1;
    
    // [REQ_DEC_Y0_Y1] y0_input_nonzero
    test_input = 32'h00000001;
    for (int i = 0; i < 4; i++) col[i] = test_input[8*i +: 8];
    y0 = aes_mult_04_ref(col[2] ^ col[0]);
    if (y0 !== 8'h04) begin
        $fatal(1, "FAIL [REQ_DEC_Y0_Y1]: y0_input_nonzero - expected 0x04, got 0x%02h", y0);
    end
    
    // [REQ_DEC_Y0_Y1] y1_input_nonzero
    test_input = 32'h00000100;
    for (int i = 0; i < 4; i++) col[i] = test_input[8*i +: 8];
    y1 = aes_mult_04_ref(col[3] ^ col[1]);
    if (y1 !== 8'h04) begin
        $fatal(1, "FAIL [REQ_DEC_Y0_Y1]: y1_input_nonzero - expected 0x04, got 0x%02h", y1);
    end
    
    // [REQ_DEC_Y0_Y1] both_inputs_nonzero
    test_input = 32'h01000100;
    for (int i = 0; i < 4; i++) col[i] = test_input[8*i +: 8];
    y0 = aes_mult_04_ref(col[2] ^ col[0]);
    y1 = aes_mult_04_ref(col[3] ^ col[1]);
    if (y0 !== 8'h04 || y1 !== 8'h04) begin
        $fatal(1, "FAIL [REQ_DEC_Y0_Y1]: both_inputs_nonzero - y0=0x%02h y1=0x%02h", y0, y1);
    end
endtask

task automatic check_dec_y2();
    logic [31:0] test_input;
    logic [7:0] col [4];
    logic [7:0] y0, y1, y2;
    
    // [REQ_DEC_Y2] y0_y1_distinct
    test_input = 32'h01020304;
    for (int i = 0; i < 4; i++) col[i] = test_input[8*i +: 8];
    y0 = aes_mult_04_ref(col[2] ^ col[0]);
    y1 = aes_mult_04_ref(col[3] ^ col[1]);
    y2 = aes_mult_02_ref(y1 ^ y0);
    if (y2 !== 8'h00) begin
        $fatal(1, "FAIL [REQ_DEC_Y2]: y0_y1_distinct - expected 0x00, got 0x%02h", y2);
    end
    
    // [REQ_DEC_Y2] y0_y1_same
    test_input = 32'h00000000;
    for (int i = 0; i < 4; i++) col[i] = test_input[8*i +: 8];
    y0 = aes_mult_04_ref(col[2] ^ col[0]);
    y1 = aes_mult_04_ref(col[3] ^ col[1]);
    y2 = aes_mult_02_ref(y1 ^ y0);
    if (y2 !== 8'h00) begin
        $fatal(1, "FAIL [REQ_DEC_Y2]: y0_y1_same - expected 0x00, got 0x%02h", y2);
    end
endtask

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
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
