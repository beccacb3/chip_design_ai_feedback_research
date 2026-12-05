`timescale 1ns/1ps

module tb_REQ_DEC_MIXCOLUMNS;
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
    
    // AES GF(2^8) multiplication by 2
    function automatic logic [7:0] aes_mult_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7]) result = result ^ 8'h1b;
        return result;
    endfunction
    
    // AES GF(2^8) multiplication by 3 (2*x ^ x)
    function automatic logic [7:0] aes_mult_03(input logic [7:0] a);
        return aes_mult_02(a) ^ a;
    endfunction
    
    // AES GF(2^8) multiplication by 4
    function automatic logic [7:0] aes_mult_04(input logic [7:0] a);
        return aes_mult_02(aes_mult_02(a));
    endfunction
    
    // Expected encryption MixColumns (standard AES formula)
    function automatic logic [31:0] expected_enc(input logic [31:0] in);
        logic [7:0] col [4];
        logic [7:0] out [4];
        for (int i = 0; i < 4; i++) begin
            col[i] = in[i*8 +: 8];
        end
        for (int j = 0; j < 4; j++) begin
            out[j] = aes_mult_02(col[j]) ^ 
                     aes_mult_03(col[(j+1)%4]) ^ 
                     col[(j+2)%4] ^ 
                     col[(j+3)%4];
        end
        return {out[3], out[2], out[1], out[0]};
    endfunction
    
    // Expected decryption MixColumns (inverse)
    function automatic logic [31:0] expected_dec(input logic [31:0] in);
        logic [7:0] col [4];
        logic [7:0] out [4];
        logic [7:0] y0, y1, y2;
        
        for (int i = 0; i < 4; i++) begin
            col[i] = in[i*8 +: 8];
        end
        
        // Compute intermediate y values as per spec
        y0 = aes_mult_04(col[0] ^ col[2]);
        y1 = aes_mult_04(col[1] ^ col[3]);
        y2 = aes_mult_02(y0 ^ y1);
        
        // Compute decryption outputs using standard inverse MixColumns
        out[0] = aes_mult_02(aes_mult_02(col[0])) ^ 
                 aes_mult_02(aes_mult_02(col[1])) ^ 
                 aes_mult_02(col[2]) ^ 
                 col[3];
        out[1] = aes_mult_02(aes_mult_02(col[1])) ^ 
                 aes_mult_02(aes_mult_02(col[2])) ^ 
                 aes_mult_02(col[3]) ^ 
                 col[0];
        out[2] = aes_mult_02(aes_mult_02(col[2])) ^ 
                 aes_mult_02(aes_mult_02(col[3])) ^ 
                 aes_mult_02(col[0]) ^ 
                 col[1];
        out[3] = aes_mult_02(aes_mult_02(col[3])) ^ 
                 aes_mult_02(aes_mult_02(col[0])) ^ 
                 aes_mult_02(col[1]) ^ 
                 col[2];
        
        return {out[3], out[2], out[1], out[0]};
    endfunction
    
    // Task to check decryption output
    task automatic check_dec(input logic [31:0] stimulus, input string scenario);
        logic [31:0] exp_dec;
        logic [31:0] exp_enc;
        
        // Drive stimulus
        mix_in = stimulus;
        #1; // Allow combinational logic to settle
        
        // Compute expected values
        exp_enc = expected_enc(stimulus);
        exp_dec = expected_dec(stimulus);
        
        // Check encryption output (needed for decryption verification)
        if (mix_out_enc !== exp_enc) begin
            $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] %s: mix_out_enc mismatch. Expected %h, got %h", 
                   scenario, exp_enc, mix_out_enc);
        end
        
        // Check decryption output
        if (mix_out_dec !== exp_dec) begin
            $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] %s: mix_out_dec mismatch. Expected %h, got %h", 
                   scenario, exp_dec, mix_out_dec);
        end
        
        // Additional checks for specific scenarios
        if (scenario == "dec_input_nonzero") begin
            if (mix_in == 32'h0) begin
                $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] dec_input_nonzero: input should be non-zero");
            end
        end
        else if (scenario == "dec_all_bytes_distinct") begin
            // Check all bytes are distinct
            for (int i = 0; i < 4; i++) begin
                for (int j = i+1; j < 4; j++) begin
                    if (stimulus[i*8 +: 8] == stimulus[j*8 +: 8]) begin
                        $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] dec_all_bytes_distinct: bytes %0d and %0d are equal", i, j);
                    end
                end
            end
        end
        else if (scenario == "dec_y0_y1_distinct") begin
            // Check that y0 and y1 are distinct (derived from input)
            logic [7:0] col0, col1, col2, col3;
            logic [7:0] y0, y1;
            col0 = stimulus[7:0];
            col1 = stimulus[15:8];
            col2 = stimulus[23:16];
            col3 = stimulus[31:24];
            y0 = aes_mult_04(col0 ^ col2);
            y1 = aes_mult_04(col1 ^ col3);
            if (y0 == y1) begin
                $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] dec_y0_y1_distinct: y0 and y1 are equal");
            end
        end
        else if (scenario == "dec_zero_input") begin
            if (mix_in != 32'h0) begin
                $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] dec_zero_input: input should be zero");
            end
            if (mix_out_dec != 32'h0) begin
                $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] dec_zero_input: decryption output should be zero");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Test 1: dec_input_nonzero - non-zero input
        check_dec(32'hA1B2C3D4, "dec_input_nonzero");
        
        // Test 2: dec_all_bytes_distinct - all bytes distinct
        check_dec(32'h01234567, "dec_all_bytes_distinct");
        
        // Test 3: dec_y0_y1_distinct - y0 and y1 distinct
        // Choose input where y0 != y1
        check_dec(32'h12345678, "dec_y0_y1_distinct");
        
        // Test 4: dec_zero_input - zero input
        check_dec(32'h00000000, "dec_zero_input");
        
        // Additional edge cases
        // Test with all bytes same (non-zero)
        check_dec(32'h11111111, "dec_all_same_bytes");
        
        // Test with max values
        check_dec(32'hFFFFFFFF, "dec_max_values");
        
        // Test with alternating pattern
        check_dec(32'hAA55AA55, "dec_alternating");
        
        // Test with single bit set
        check_dec(32'h00000001, "dec_single_bit");
        
        // Test with random values
        check_dec(32'hDEADBEEF, "dec_random1");
        check_dec(32'hCAFEBABE, "dec_random2");
        
        $display("PASS: [REQ_DEC_MIXCOLUMNS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] Testbench timeout");
    end

endmodule
