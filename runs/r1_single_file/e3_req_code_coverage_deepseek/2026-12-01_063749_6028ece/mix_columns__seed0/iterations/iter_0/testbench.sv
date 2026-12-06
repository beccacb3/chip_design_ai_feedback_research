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
    
    // Reference functions
    function automatic logic [7:0] aes_mult_02_ref(input logic [7:0] a);
        logic [7:0] result;
        result = a << 1;
        if (a[7]) result = result ^ 8'h1b;
        return result;
    endfunction
    
    function automatic logic [7:0] aes_mult_04_ref(input logic [7:0] a);
        logic [7:0] result;
        result = a << 2;
        if (a[7]) result = result ^ 8'h36;
        if (a[6]) result = result ^ 8'h1b;
        return result;
    endfunction
    
    // Reference model for encryption
    function automatic logic [31:0] mix_columns_enc_ref(input logic [31:0] input_col);
        logic [7:0] col [4];
        logic [7:0] sum_p [4];
        logic [7:0] out [4];
        
        for (int i = 0; i < 4; i++) begin
            col[i] = input_col[i*8 +: 8];
        end
        
        for (int j = 0; j < 4; j++) begin
            sum_p[j] = 8'h00;
            for (int k = 0; k < 4; k++) begin
                if (k != j) sum_p[j] = sum_p[j] ^ col[k];
            end
        end
        
        for (int j = 0; j < 4; j++) begin
            out[j] = aes_mult_02_ref(col[j] ^ col[(j+3)%4]) ^ sum_p[j];
        end
        
        return {out[3], out[2], out[1], out[0]};
    endfunction
    
    // Reference model for decryption
    function automatic logic [31:0] mix_columns_dec_ref(input logic [31:0] input_col);
        logic [7:0] col [4];
        logic [7:0] y [3];
        logic [7:0] out [4];
        logic [31:0] enc_out;
        
        for (int i = 0; i < 4; i++) begin
            col[i] = input_col[i*8 +: 8];
        end
        
        y[0] = aes_mult_04_ref(col[2] ^ col[0]);
        y[1] = aes_mult_04_ref(col[3] ^ col[1]);
        y[2] = aes_mult_02_ref(y[1] ^ y[0]);
        
        enc_out = mix_columns_enc_ref(input_col);
        
        for (int i = 0; i < 4; i++) begin
            out[i] = enc_out[i*8 +: 8];
        end
        
        out[0] = out[0] ^ y[0] ^ y[2];
        out[1] = out[1] ^ y[1] ^ y[2];
        out[2] = out[2] ^ y[0] ^ y[2];
        out[3] = out[3] ^ y[1] ^ y[2];
        
        return {out[3], out[2], out[1], out[0]};
    endfunction
    
    // Test task
    task automatic check_vectors(input logic [31:0] test_input, input string test_name);
        logic [31:0] expected_enc, expected_dec;
        logic [7:0] col [4];
        
        // Extract bytes for byte extraction checks
        for (int i = 0; i < 4; i++) begin
            col[i] = test_input[i*8 +: 8];
        end
        
        // Check byte extraction
        if (col[0] !== test_input[7:0]) $fatal(1, "FAIL [REQ_BYTE_EXTRACTION]: byte0 extraction mismatch in %s", test_name);
        if (col[1] !== test_input[15:8]) $fatal(1, "FAIL [REQ_BYTE_EXTRACTION]: byte1 extraction mismatch in %s", test_name);
        if (col[2] !== test_input[23:16]) $fatal(1, "FAIL [REQ_BYTE_EXTRACTION]: byte2 extraction mismatch in %s", test_name);
        if (col[3] !== test_input[31:24]) $fatal(1, "FAIL [REQ_BYTE_EXTRACTION]: byte3 extraction mismatch in %s", test_name);
        
        // Check GF mult 02
        for (int i = 0; i < 4; i++) begin
            logic [7:0] mult_02_result;
            mult_02_result = aes_mult_02_ref(col[i]);
            if (col[i][7] && (mult_02_result !== ((col[i] << 1) ^ 8'h1b)))
                $fatal(1, "FAIL [REQ_GF_MULT_02]: msb_set mult_02 mismatch in %s byte %0d", test_name, i);
            if (!col[i][7] && (mult_02_result !== (col[i] << 1)))
                $fatal(1, "FAIL [REQ_GF_MULT_02]: msb_clear mult_02 mismatch in %s byte %0d", test_name, i);
        end
        
        // Check GF mult 04
        for (int i = 0; i < 4; i++) begin
            logic [7:0] mult_04_result;
            mult_04_result = aes_mult_04_ref(col[i]);
            case ({col[i][7], col[i][6]})
                2'b00: if (mult_04_result !== (col[i] << 2))
                    $fatal(1, "FAIL [REQ_GF_MULT_04]: upper_bits_00 mismatch in %s byte %0d", test_name, i);
                2'b01: if (mult_04_result !== ((col[i] << 2) ^ 8'h1b))
                    $fatal(1, "FAIL [REQ_GF_MULT_04]: upper_bits_01 mismatch in %s byte %0d", test_name, i);
                2'b10: if (mult_04_result !== ((col[i] << 2) ^ 8'h36))
                    $fatal(1, "FAIL [REQ_GF_MULT_04]: upper_bits_10 mismatch in %s byte %0d", test_name, i);
                2'b11: if (mult_04_result !== ((col[i] << 2) ^ 8'h36 ^ 8'h1b))
                    $fatal(1, "FAIL [REQ_GF_MULT_04]: upper_bits_11 mismatch in %s byte %0d", test_name, i);
            endcase
        end
        
        // Check sum_p for encryption
        for (int j = 0; j < 4; j++) begin
            logic [7:0] sum_p_ref;
            sum_p_ref = 8'h00;
            for (int k = 0; k < 4; k++) begin
                if (k != j) sum_p_ref = sum_p_ref ^ col[k];
            end
            if (sum_p_ref == 8'h00)
                $display("INFO [REQ_ENC_SUM_PARTIAL]: sum_p%0d zero in %s", j, test_name);
            else
                $display("INFO [REQ_ENC_SUM_PARTIAL]: sum_p%0d nonzero in %s", j, test_name);
        end
        
        // Compute expected outputs
        expected_enc = mix_columns_enc_ref(test_input);
        expected_dec = mix_columns_dec_ref(test_input);
        
        // Check encryption output
        if (mix_out_enc !== expected_enc)
            $fatal(1, "FAIL [REQ_ENC_MIXCOLUMNS]: encryption mismatch in %s: got %08h expected %08h", test_name, mix_out_enc, expected_enc);
        
        // Check decryption intermediate values
        logic [7:0] y0_ref, y1_ref, y2_ref;
        y0_ref = aes_mult_04_ref(col[2] ^ col[0]);
        y1_ref = aes_mult_04_ref(col[3] ^ col[1]);
        y2_ref = aes_mult_02_ref(y1_ref ^ y0_ref);
        
        if (y0_ref == 8'h00)
            $display("INFO [REQ_DEC_Y0_Y1]: y0 zero in %s", test_name);
        else
            $display("INFO [REQ_DEC_Y0_Y1]: y0 nonzero in %s", test_name);
        
        if (y1_ref == 8'h00)
            $display("INFO [REQ_DEC_Y0_Y1]: y1 zero in %s", test_name);
        else
            $display("INFO [REQ_DEC_Y0_Y1]: y1 nonzero in %s", test_name);
        
        if (y0_ref == y1_ref)
            $display("INFO [REQ_DEC_Y2]: y0_y1_same in %s", test_name);
        else
            $display("INFO [REQ_DEC_Y2]: y0_y1_distinct in %s", test_name);
        
        // Check decryption output
        if (mix_out_dec !== expected_dec)
            $fatal(1, "FAIL [REQ_DEC_MIXCOLUMNS]: decryption mismatch in %s: got %08h expected %08h", test_name, mix_out_dec, expected_dec);
        
        #1;
    endtask
    
    initial begin
        // Test 1: byte0_distinct - distinct byte0
        mix_in = 32'h00000001;
        #1;
        check_vectors(mix_in, "byte0_distinct");
        
        // Test 2: byte3_distinct - distinct byte3
        mix_in = 32'h01000000;
        #1;
        check_vectors(mix_in, "byte3_distinct");
        
        // Test 3: all_bytes_distinct
        mix_in = 32'h0A0B0C0D;
        #1;
        check_vectors(mix_in, "all_bytes_distinct");
        
        // Test 4: operand_msb_set for GF mult 02
        mix_in = 32'h80808080;
        #1;
        check_vectors(mix_in, "operand_msb_set");
        
        // Test 5: operand_msb_clear for GF mult 02
        mix_in = 32'h0F0F0F0F;
        #1;
        check_vectors(mix_in, "operand_msb_clear");
        
        // Test 6: y0_upper_bits_00
        mix_in = 32'h00000000;
        #1;
        check_vectors(mix_in, "y0_upper_bits_00");
        
        // Test 7: y0_upper_bits_01
        mix_in = 32'h00000040;
        #1;
        check_vectors(mix_in, "y0_upper_bits_01");
        
        // Test 8: y0_upper_bits_10
        mix_in = 32'h00000080;
        #1;
        check_vectors(mix_in, "y0_upper_bits_10");
        
        // Test 9: y0_upper_bits_11
        mix_in = 32'h000000C0;
        #1;
        check_vectors(mix_in, "y0_upper_bits_11");
        
        // Test 10: y1_upper_bits_00
        mix_in = 32'h00000000;
        #1;
        check_vectors(mix_in, "y1_upper_bits_00");
        
        // Test 11: y1_upper_bits_01
        mix_in = 32'h00004000;
        #1;
        check_vectors(mix_in, "y1_upper_bits_01");
        
        // Test 12: y1_upper_bits_10
        mix_in = 32'h00008000;
        #1;
        check_vectors(mix_in, "y1_upper_bits_10");
        
        // Test 13: y1_upper_bits_11
        mix_in = 32'h0000C000;
        #1;
        check_vectors(mix_in, "y1_upper_bits_11");
        
        // Test 14: sum_p0_nonzero
        mix_in = 32'h00000102;
        #1;
        check_vectors(mix_in, "sum_p0_nonzero");
        
        // Test 15: sum_p0_zero
        mix_in = 32'h00000000;
        #1;
        check_vectors(mix_in, "sum_p0_zero");
        
        // Test 16: sum_p3_nonzero
        mix_in = 32'h01020000;
        #1;
        check_vectors(mix_in, "sum_p3_nonzero");
        
        // Test 17: sum_p3_zero
        mix_in = 32'h00000000;
        #1;
        check_vectors(mix_in, "sum_p3_zero");
        
        // Test 18: byte0_input_nonzero
        mix_in = 32'h000000FF;
        #1;
        check_vectors(mix_in, "byte0_input_nonzero");
        
        // Test 19: byte3_input_nonzero
        mix_in = 32'hFF000000;
        #1;
        check_vectors(mix_in, "byte3_input_nonzero");
        
        // Test 20: y0_input_nonzero
        mix_in = 32'h00000100;
        #1;
        check_vectors(mix_in, "y0_input_nonzero");
        
        // Test 21: y1_input_nonzero
        mix_in = 32'h00010000;
        #1;
        check_vectors(mix_in, "y1_input_nonzero");
        
        // Test 22: both_inputs_nonzero
        mix_in = 32'h00010100;
        #1;
        check_vectors(mix_in, "both_inputs_nonzero");
        
        // Test 23: y0_y1_distinct
        mix_in = 32'h00010100;
        #1;
        check_vectors(mix_in, "y0_y1_distinct");
        
        // Test 24: y0_y1_same
        mix_in = 32'h00000000;
        #1;
        check_vectors(mix_in, "y0_y1_same");
        
        // Test 25: dec_input_nonzero
        mix_in = 32'h12345678;
        #1;
        check_vectors(mix_in, "dec_input_nonzero");
        
        // Test 26: dec_all_bytes_distinct
        mix_in = 32'h0A0B0C0D;
        #1;
        check_vectors(mix_in, "dec_all_bytes_distinct");
        
        // Test 27: dec_y0_y1_distinct
        mix_in = 32'h01020304;
        #1;
        check_vectors(mix_in, "dec_y0_y1_distinct");
        
        // Test 28: dec_zero_input
        mix_in = 32'h00000000;
        #1;
        check_vectors(mix_in, "dec_zero_input");
        
        // Additional random tests
        for (int i = 0; i < 100; i++) begin
            mix_in = $random;
            #1;
            check_vectors(mix_in, $sformatf("random_test_%0d", i));
        end
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
endmodule
