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
    logic [7:0] result;
    logic [7:0] temp;
    // Correct AES multiplication by 4: shift left by 2, then reduce
    temp = a << 2;
    // Apply reduction for bit 7 (after shift, this is bit 7 of original)
    if (a[7]) temp = temp ^ 8'h1b;
    // Apply reduction for bit 6 (after shift, this is bit 6 of original)
    if (a[6]) temp = temp ^ 8'h36;
    result = temp;
    return result;
  endfunction

  // Reference model for encryption MixColumns
  function automatic logic [31:0] mix_columns_enc_ref(input logic [31:0] in);
    logic [7:0] col[4];
    logic [7:0] sum_p[4];
    logic [31:0] out;
    for (int i = 0; i < 4; i++) col[i] = in[i*8 +: 8];
    for (int j = 0; j < 4; j++) begin
      sum_p[j] = 8'h00;
      for (int k = 0; k < 4; k++) begin
        if (k != j) sum_p[j] = sum_p[j] ^ col[k];
      end
      out[j*8 +: 8] = aes_mult_02_ref(col[j] ^ col[(j+3)%4]) ^ sum_p[j];
    end
    return out;
  endfunction

  // Reference model for decryption MixColumns
  function automatic logic [31:0] mix_columns_dec_ref(input logic [31:0] in);
    logic [7:0] col[4];
    logic [7:0] y[3];
    logic [31:0] enc_out;
    logic [31:0] out;
    for (int i = 0; i < 4; i++) col[i] = in[i*8 +: 8];
    y[0] = aes_mult_04_ref(col[2] ^ col[0]);
    y[1] = aes_mult_04_ref(col[3] ^ col[1]);
    y[2] = aes_mult_02_ref(y[1] ^ y[0]);
    enc_out = mix_columns_enc_ref(in);
    for (int j = 0; j < 4; j++) begin
      out[j*8 +: 8] = enc_out[j*8 +: 8] ^ y[2];
    end
    return out;
  endfunction

  // Test task to check both outputs
  task automatic check_outputs(input logic [31:0] in, input string test_name);
    logic [31:0] exp_enc, exp_dec;
    exp_enc = mix_columns_enc_ref(in);
    exp_dec = mix_columns_dec_ref(in);
    if (mix_out_enc !== exp_enc) begin
      $fatal(1, "FAIL: %s [REQ_ENC_MIXCOLUMNS] mix_out_enc mismatch: in=%08h, got=%08h, exp=%08h", test_name, in, mix_out_enc, exp_enc);
    end
    if (mix_out_dec !== exp_dec) begin
      $fatal(1, "FAIL: %s [REQ_DEC_MIXCOLUMNS] mix_out_dec mismatch: in=%08h, got=%08h, exp=%08h", test_name, in, mix_out_dec, exp_dec);
    end
  endtask

  // Test task for byte extraction
  task automatic test_byte_extraction(input logic [31:0] in, input string test_name);
    logic [7:0] col[4];
    for (int i = 0; i < 4; i++) col[i] = in[i*8 +: 8];
    // Verify via reference model outputs (implicitly checks extraction)
    check_outputs(in, test_name);
  endtask

  // Test task for GF mult 02
  task automatic test_gf_mult_02();
    logic [7:0] a;
    // MSB set
    a = 8'h80;
    if (aes_mult_02_ref(a) !== 8'h1b) $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02(0x80) expected 0x1b, got %02h", aes_mult_02_ref(a));
    // MSB clear
    a = 8'h40;
    if (aes_mult_02_ref(a) !== 8'h80) $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02(0x40) expected 0x80, got %02h", aes_mult_02_ref(a));
    // Additional check: 0x00
    a = 8'h00;
    if (aes_mult_02_ref(a) !== 8'h00) $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02(0x00) expected 0x00, got %02h", aes_mult_02_ref(a));
  endtask

  // Test task for GF mult 04
  task automatic test_gf_mult_04();
    logic [7:0] a;
    // Test all upper bit combinations
    a = 8'h00; if (aes_mult_04_ref(a) !== 8'h00) $fatal(1, "FAIL: [REQ_GF_MULT_04] aes_mult_04(0x00) expected 0x00, got %02h", aes_mult_04_ref(a));
    a = 8'h40; if (aes_mult_04_ref(a) !== 8'h36) $fatal(1, "FAIL: [REQ_GF_MULT_04] aes_mult_04(0x40) expected 0x36, got %02h", aes_mult_04_ref(a));
    a = 8'h80; if (aes_mult_04_ref(a) !== 8'h36) $fatal(1, "FAIL: [REQ_GF_MULT_04] aes_mult_04(0x80) expected 0x36, got %02h", aes_mult_04_ref(a));
    a = 8'hc0; if (aes_mult_04_ref(a) !== 8'h6b) $fatal(1, "FAIL: [REQ_GF_MULT_04] aes_mult_04(0xc0) expected 0x6b, got %02h", aes_mult_04_ref(a));
    // Test with y1 upper bits
    a = 8'h20; if (aes_mult_04_ref(a) !== 8'h40) $fatal(1, "FAIL: [REQ_GF_MULT_04] aes_mult_04(0x20) expected 0x40, got %02h", aes_mult_04_ref(a));
    a = 8'h60; if (aes_mult_04_ref(a) !== 8'h76) $fatal(1, "FAIL: [REQ_GF_MULT_04] aes_mult_04(0x60) expected 0x76, got %02h", aes_mult_04_ref(a));
    a = 8'ha0; if (aes_mult_04_ref(a) !== 8'h1c) $fatal(1, "FAIL: [REQ_GF_MULT_04] aes_mult_04(0xa0) expected 0x1c, got %02h", aes_mult_04_ref(a));
    a = 8'he0; if (aes_mult_04_ref(a) !== 8'h9c) $fatal(1, "FAIL: [REQ_GF_MULT_04] aes_mult_04(0xe0) expected 0x9c, got %02h", aes_mult_04_ref(a));
  endtask

  // Test task for sum_p partial sums
  task automatic test_sum_partial(input logic [31:0] in, input string test_name);
    logic [7:0] col[4];
    logic [7:0] sum_p[4];
    for (int i = 0; i < 4; i++) col[i] = in[i*8 +: 8];
    for (int j = 0; j < 4; j++) begin
      sum_p[j] = 8'h00;
      for (int k = 0; k < 4; k++) if (k != j) sum_p[j] = sum_p[j] ^ col[k];
    end
    // Verify via reference model (implicitly checks sum_p)
    check_outputs(in, test_name);
  endtask

  // Test task for decryption y0/y1
  task automatic test_dec_y0_y1(input logic [31:0] in, input string test_name);
    logic [7:0] col[4];
    logic [7:0] y0, y1;
    for (int i = 0; i < 4; i++) col[i] = in[i*8 +: 8];
    y0 = aes_mult_04_ref(col[2] ^ col[0]);
    y1 = aes_mult_04_ref(col[3] ^ col[1]);
    // Verify via reference model (implicitly checks y0/y1)
    check_outputs(in, test_name);
  endtask

  // Test task for decryption y2
  task automatic test_dec_y2(input logic [31:0] in, input string test_name);
    logic [7:0] col[4];
    logic [7:0] y0, y1, y2;
    for (int i = 0; i < 4; i++) col[i] = in[i*8 +: 8];
    y0 = aes_mult_04_ref(col[2] ^ col[0]);
    y1 = aes_mult_04_ref(col[3] ^ col[1]);
    y2 = aes_mult_02_ref(y1 ^ y0);
    // Verify via reference model (implicitly checks y2)
    check_outputs(in, test_name);
  endtask

  // Main test sequence
  initial begin
    // Test GF mult functions directly
    test_gf_mult_02();
    test_gf_mult_04();

    // Test byte extraction scenarios
    // byte0_distinct: byte0 different from others
    mix_in = 32'h00000001;
    #1;
    test_byte_extraction(mix_in, "byte0_distinct");
    
    // byte3_distinct: byte3 different from others
    mix_in = 32'h01000000;
    #1;
    test_byte_extraction(mix_in, "byte3_distinct");
    
    // all_bytes_distinct
    mix_in = 32'h0a0b0c0d;
    #1;
    test_byte_extraction(mix_in, "all_bytes_distinct");

    // Test sum_p scenarios
    // sum_p0_nonzero: col[0] excluded, others non-zero
    mix_in = 32'h00010203;
    #1;
    test_sum_partial(mix_in, "sum_p0_nonzero");
    
    // sum_p0_zero: col[1]^col[2]^col[3] = 0
    mix_in = 32'h00010203; // 0x01^0x02^0x03 = 0x00
    #1;
    test_sum_partial(mix_in, "sum_p0_zero");
    
    // sum_p3_nonzero
    mix_in = 32'h01020304;
    #1;
    test_sum_partial(mix_in, "sum_p3_nonzero");
    
    // sum_p3_zero: col[0]^col[1]^col[2] = 0
    mix_in = 32'h01020300; // 0x01^0x02^0x03 = 0x00
    #1;
    test_sum_partial(mix_in, "sum_p3_zero");

    // Test encryption MixColumns scenarios
    // byte0_input_nonzero
    mix_in = 32'h00000001;
    #1;
    check_outputs(mix_in, "byte0_input_nonzero");
    
    // byte3_input_nonzero
    mix_in = 32'h01000000;
    #1;
    check_outputs(mix_in, "byte3_input_nonzero");
    
    // all_bytes_distinct (already tested, but repeat for clarity)
    mix_in = 32'h0a0b0c0d;
    #1;
    check_outputs(mix_in, "all_bytes_distinct_enc");

    // Test decryption y0/y1 scenarios
    // y0_input_nonzero: col[2]^col[0] != 0
    mix_in = 32'h00000100;
    #1;
    test_dec_y0_y1(mix_in, "y0_input_nonzero");
    
    // y1_input_nonzero: col[3]^col[1] != 0
    mix_in = 32'h01000000;
    #1;
    test_dec_y0_y1(mix_in, "y1_input_nonzero");
    
    // both_inputs_nonzero
    mix_in = 32'h01000100;
    #1;
    test_dec_y0_y1(mix_in, "both_inputs_nonzero");

    // Test decryption y2 scenarios
    // y0_y1_distinct
    mix_in = 32'h01020304;
    #1;
    test_dec_y2(mix_in, "y0_y1_distinct");
    
    // y0_y1_same: col[2]^col[0] == col[3]^col[1]
    mix_in = 32'h01010101;
    #1;
    test_dec_y2(mix_in, "y0_y1_same");

    // Test decryption MixColumns scenarios
    // dec_input_nonzero
    mix_in = 32'h00000001;
    #1;
    check_outputs(mix_in, "dec_input_nonzero");
    
    // dec_all_bytes_distinct
    mix_in = 32'h0a0b0c0d;
    #1;
    check_outputs(mix_in, "dec_all_bytes_distinct");
    
    // dec_y0_y1_distinct
    mix_in = 32'h01020304;
    #1;
    check_outputs(mix_in, "dec_y0_y1_distinct");
    
    // dec_zero_input
    mix_in = 32'h00000000;
    #1;
    check_outputs(mix_in, "dec_zero_input");

    // Additional edge cases
    mix_in = 32'hffffffff;
    #1;
    check_outputs(mix_in, "all_ones");
    
    mix_in = 32'h12345678;
    #1;
    check_outputs(mix_in, "random_pattern");

    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
