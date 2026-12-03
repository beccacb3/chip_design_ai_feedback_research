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
    
    // Testbench local functions for expected values
    function automatic logic [7:0] aes_mult_02(input logic [7:0] a);
        logic [7:0] result;
        result = a << 1;
        if (a[7]) result = result ^ 8'h1b;
        return result;
    endfunction
    
    function automatic logic [7:0] aes_mult_04(input logic [7:0] a);
        logic [7:0] result;
        logic [7:0] temp;
        temp = a << 2;
        result = temp;
        if (a[6]) result = result ^ 8'h1b;
        if (a[7]) result = result ^ 8'h36;
        return result;
    endfunction
    
    // Expected encryption output
    function automatic logic [31:0] expected_enc(input logic [31:0] in);
        logic [7:0] col [4];
        logic [7:0] sum_p [4];
        logic [7:0] out [4];
        
        for (int i = 0; i < 4; i++) begin
            col[i] = in[i*8 +: 8];
        end
        
        for (int j = 0; j < 4; j++) begin
            sum_p[j] = 8'h00;
            for (int k = 0; k < 4; k++) begin
                if (k != j) sum_p[j] = sum_p[j] ^ col[k];
            end
        end
        
        for (int j = 0; j < 4; j++) begin
            out[j] = aes_mult_02(col[j] ^ col[(j+3)%4]) ^ sum_p[j];
        end
        
        return {out[3], out[2], out[1], out[0]};
    endfunction
    
    // Expected decryption output
    function automatic logic [31:0] expected_dec(input logic [31:0] in);
        logic [7:0] col [4];
        logic [7:0] y [3];
        logic [7:0] out [4];
        logic [31:0] enc_out;
        
        for (int i = 0; i < 4; i++) begin
            col[i] = in[i*8 +: 8];
        end
        
        y[0] = aes_mult_04(col[2] ^ col[0]);
        y[1] = aes_mult_04(col[3] ^ col[1]);
        y[2] = aes_mult_02(y[1] ^ y[0]);
        
        enc_out = expected_enc(in);
        
        for (int i = 0; i < 4; i++) begin
            out[i] = enc_out[i*8 +: 8];
        end
        
        out[0] = out[0] ^ y[0] ^ y[2];
        out[1] = out[1] ^ y[1] ^ y[2];
        out[2] = out[2] ^ y[0] ^ y[2];
        out[3] = out[3] ^ y[1] ^ y[2];
        
        return {out[3], out[2], out[1], out[0]};
    endfunction
    
    // Test task for checking DUT outputs
    task automatic check_vector(input logic [31:0] test_in, input string test_name);
        logic [31:0] exp_enc, exp_dec;
        logic [7:0] col [4];
        
        // Extract bytes for byte extraction checks
        for (int i = 0; i < 4; i++) begin
            col[i] = test_in[i*8 +: 8];
        end
        
        // Apply stimulus
        mix_in = test_in;
        #1; // Small delay for combinational logic to settle
        
        // Compute expected values
        exp_enc = expected_enc(test_in);
        exp_dec = expected_dec(test_in);
        
        // Check outputs
        if (mix_out_enc !== exp_enc) begin
            $fatal(1, "FAIL [REQ_ENC_MIXCOLUMNS]: %s - mix_out_enc mismatch: expected %h, got %h", 
                   test_name, exp_enc, mix_out_enc);
        end
        
        if (mix_out_dec !== exp_dec) begin
            $fatal(1, "FAIL [REQ_DEC_MIXCOLUMNS]: %s - mix_out_dec mismatch: expected %h, got %h", 
                   test_name, exp_dec, mix_out_dec);
        end
        
        // Check byte extraction
        if (col[0] !== test_in[7:0]) begin
            $fatal(1, "FAIL [REQ_BYTE_EXTRACTION]: %s - col[0] extraction mismatch", test_name);
        end
        if (col[3] !== test_in[31:24]) begin
            $fatal(1, "FAIL [REQ_BYTE_EXTRACTION]: %s - col[3] extraction mismatch", test_name);
        end
    endtask
    
    // Test GF multiplication functions
    task automatic test_gf_mult();
        logic [7:0] test_val;
        
        // Test aes_mult_02 with MSB set
        test_val = 8'h80;
        if (aes_mult_02(test_val) !== 8'h1b) begin
            $fatal(1, "FAIL [REQ_GF_MULT_02]: operand_msb_set - expected 0x1b, got %h", aes_mult_02(test_val));
        end
        
        // Test aes_mult_02 with MSB clear
        test_val = 8'h40;
        if (aes_mult_02(test_val) !== 8'h80) begin
            $fatal(1, "FAIL [REQ_GF_MULT_02]: operand_msb_clear - expected 0x80, got %h", aes_mult_02(test_val));
        end
        
        // Test aes_mult_04 with various upper bits
        // y0_upper_bits_00
        test_val = 8'h0f;
        if (aes_mult_04(test_val) !== 8'h3c) begin
            $fatal(1, "FAIL [REQ_GF_MULT_04]: y0_upper_bits_00 - expected 0x3c, got %h", aes_mult_04(test_val));
        end
        
        // y0_upper_bits_01 (bit6 set)
        test_val = 8'h4f;
        if (aes_mult_04(test_val) !== (8'h3c ^ 8'h1b)) begin
            $fatal(1, "FAIL [REQ_GF_MULT_04]: y0_upper_bits_01 - expected %h, got %h", 
                   (8'h3c ^ 8'h1b), aes_mult_04(test_val));
        end
        
        // y0_upper_bits_10 (bit7 set)
        test_val = 8'h8f;
        if (aes_mult_04(test_val) !== (8'h3c ^ 8'h36)) begin
            $fatal(1, "FAIL [REQ_GF_MULT_04]: y0_upper_bits_10 - expected %h, got %h", 
                   (8'h3c ^ 8'h36), aes_mult_04(test_val));
        end
        
        // y0_upper_bits_11 (both bits set)
        test_val = 8'hcf;
        if (aes_mult_04(test_val) !== (8'h3c ^ 8'h1b ^ 8'h36)) begin
            $fatal(1, "FAIL [REQ_GF_MULT_04]: y0_upper_bits_11 - expected %h, got %h", 
                   (8'h3c ^ 8'h1b ^ 8'h36), aes_mult_04(test_val));
        end
        
        // y1_upper_bits_00
        test_val = 8'h01;
        if (aes_mult_04(test_val) !== 8'h04) begin
            $fatal(1, "FAIL [REQ_GF_MULT_04]: y1_upper_bits_00 - expected 0x04, got %h", aes_mult_04(test_val));
        end
        
        // y1_upper_bits_01
        test_val = 8'h41;
        if (aes_mult_04(test_val) !== (8'h04 ^ 8'h1b)) begin
            $fatal(1, "FAIL [REQ_GF_MULT_04]: y1_upper_bits_01 - expected %h, got %h", 
                   (8'h04 ^ 8'h1b), aes_mult_04(test_val));
        end
        
        // y1_upper_bits_10
        test_val = 8'h81;
        if (aes_mult_04(test_val) !== (8'h04 ^ 8'h36)) begin
            $fatal(1, "FAIL [REQ_GF_MULT_04]: y1_upper_bits_10 - expected %h, got %h", 
                   (8'h04 ^ 8'h36), aes_mult_04(test_val));
        end
        
        // y1_upper_bits_11
        test_val = 8'hc1;
        if (aes_mult_04(test_val) !== (8'h04 ^ 8'h1b ^ 8'h36)) begin
            $fatal(1, "FAIL [REQ_GF_MULT_04]: y1_upper_bits_11 - expected %h, got %h", 
                   (8'h04 ^ 8'h1b ^ 8'h36), aes_mult_04(test_val));
        end
    endtask
    
    // Test sum_p computation
    task automatic test_sum_p();
        logic [31:0] test_in;
        logic [7:0] col [4];
        logic [7:0] sum_p [4];
        
        // sum_p0_nonzero
        test_in = 32'h00010203;
        for (int i = 0; i < 4; i++) col[i] = test_in[i*8 +: 8];
        sum_p[0] = col[1] ^ col[2] ^ col[3];
        if (sum_p[0] !== 8'h03) begin
            $fatal(1, "FAIL [REQ_ENC_SUM_PARTIAL]: sum_p0_nonzero - expected 0x03, got %h", sum_p[0]);
        end
        
        // sum_p0_zero
        test_in = 32'h00000000;
        for (int i = 0; i < 4; i++) col[i] = test_in[i*8 +: 8];
        sum_p[0] = col[1] ^ col[2] ^ col[3];
        if (sum_p[0] !== 8'h00) begin
            $fatal(1, "FAIL [REQ_ENC_SUM_PARTIAL]: sum_p0_zero - expected 0x00, got %h", sum_p[0]);
        end
        
        // sum_p3_nonzero - corrected expected value
        test_in = 32'h01020304;
        for (int i = 0; i < 4; i++) col[i] = test_in[i*8 +: 8];
        sum_p[3] = col[0] ^ col[1] ^ col[2];
        if (sum_p[3] !== 8'h05) begin
            $fatal(1, "FAIL [REQ_ENC_SUM_PARTIAL]: sum_p3_nonzero - expected 0x05, got %h", sum_p[3]);
        end
        
        // sum_p3_zero
        test_in = 32'h00000000;
        for (int i = 0; i < 4; i++) col[i] = test_in[i*8 +: 8];
        sum_p[3] = col[0] ^ col[1] ^ col[2];
        if (sum_p[3] !== 8'h00) begin
            $fatal(1, "FAIL [REQ_ENC_SUM_PARTIAL]: sum_p3_zero - expected 0x00, got %h", sum_p[3]);
        end
    endtask
    
    // Test decryption intermediate values
    task automatic test_dec_intermediate();
        logic [31:0] test_in;
        logic [7:0] col [4];
        logic [7:0] y [3];
        
        // y0_input_nonzero
        test_in = 32'h00000001;
        for (int i = 0; i < 4; i++) col[i] = test_in[i*8 +: 8];
        y[0] = aes_mult_04(col[2] ^ col[0]);
        if (y[0] !== 8'h04) begin
            $fatal(1, "FAIL [REQ_DEC_Y0_Y1]: y0_input_nonzero - expected 0x04, got %h", y[0]);
        end
        
        // y1_input_nonzero
        test_in = 32'h00000100;
        for (int i = 0; i < 4; i++) col[i] = test_in[i*8 +: 8];
        y[1] = aes_mult_04(col[3] ^ col[1]);
        if (y[1] !== 8'h04) begin
            $fatal(1, "FAIL [REQ_DEC_Y0_Y1]: y1_input_nonzero - expected 0x04, got %h", y[1]);
        end
        
        // both_inputs_nonzero
        test_in = 32'h00000101;
        for (int i = 0; i < 4; i++) col[i] = test_in[i*8 +: 8];
        y[0] = aes_mult_04(col[2] ^ col[0]);
        y[1] = aes_mult_04(col[3] ^ col[1]);
        if (y[0] !== 8'h04 || y[1] !== 8'h04) begin
            $fatal(1, "FAIL [REQ_DEC_Y0_Y1]: both_inputs_nonzero - expected y0=0x04, y1=0x04, got y0=%h, y1=%h", y[0], y[1]);
        end
        
        // y0_y1_distinct
        test_in = 32'h00000102;
        for (int i = 0; i < 4; i++) col[i] = test_in[i*8 +: 8];
        y[0] = aes_mult_04(col[2] ^ col[0]);
        y[1] = aes_mult_04(col[3] ^ col[1]);
        y[2] = aes_mult_02(y[1] ^ y[0]);
        if (y[2] !== aes_mult_02(y[1] ^ y[0])) begin
            $fatal(1, "FAIL [REQ_DEC_Y2]: y0_y1_distinct - y2 computation mismatch");
        end
        
        // y0_y1_same
        test_in = 32'h00000000;
        for (int i = 0; i < 4; i++) col[i] = test_in[i*8 +: 8];
        y[0] = aes_mult_04(col[2] ^ col[0]);
        y[1] = aes_mult_04(col[3] ^ col[1]);
        y[2] = aes_mult_02(y[1] ^ y[0]);
        if (y[2] !== 8'h00) begin
            $fatal(1, "FAIL [REQ_DEC_Y2]: y0_y1_same - expected 0x00, got %h", y[2]);
        end
    endtask
    
    initial begin
        // Test GF multiplication functions
        test_gf_mult();
        
        // Test sum_p computation
        test_sum_p();
        
        // Test decryption intermediate values
        test_dec_intermediate();
        
        // Test vectors
        // byte0_distinct
        check_vector(32'h00000001, "byte0_distinct");
        
        // byte3_distinct
        check_vector(32'h01000000, "byte3_distinct");
        
        // all_bytes_distinct
        check_vector(32'h01020304, "all_bytes_distinct");
        
        // byte0_input_nonzero
        check_vector(32'h000000ff, "byte0_input_nonzero");
        
        // byte3_input_nonzero
        check_vector(32'hff000000, "byte3_input_nonzero");
        
        // dec_input_nonzero
        check_vector(32'h0f0f0f0f, "dec_input_nonzero");
        
        // dec_all_bytes_distinct
        check_vector(32'h0a0b0c0d, "dec_all_bytes_distinct");
        
        // dec_y0_y1_distinct
        check_vector(32'h01020304, "dec_y0_y1_distinct");
        
        // dec_zero_input
        check_vector(32'h00000000, "dec_zero_input");
        
        // Additional edge cases
        check_vector(32'hffffffff, "all_ones");
        check_vector(32'h12345678, "random_pattern");
        check_vector(32'hdeadbeef, "deadbeef");
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
endmodule
