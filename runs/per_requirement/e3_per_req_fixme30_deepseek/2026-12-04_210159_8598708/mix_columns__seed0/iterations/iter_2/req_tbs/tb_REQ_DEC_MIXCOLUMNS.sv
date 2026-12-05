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
    
    // AES GF(2^8) multiplication by 4
    function automatic logic [7:0] aes_mult_04(input logic [7:0] a);
        return aes_mult_02(aes_mult_02(a));
    endfunction
    
    // Expected encryption MixColumns using specification's formula
    // mix_out_enc[j] = aes_mult_02(col[j]) ^ sum_p[j]
    // where sum_p[j] = XOR of all columns except col[j]
    function automatic logic [31:0] expected_enc(input logic [31:0] in);
        logic [7:0] col [4];
        logic [7:0] out [4];
        logic [7:0] sum_p;
        
        // Extract bytes: col[0] = LSB, col[3] = MSB
        for (int i = 0; i < 4; i++) begin
            col[i] = in[i*8 +: 8];
        end
        
        for (int j = 0; j < 4; j++) begin
            sum_p = 8'h00;
            for (int k = 0; k < 4; k++) begin
                if (k != j) sum_p = sum_p ^ col[k];
            end
            out[j] = aes_mult_02(col[j]) ^ sum_p;
        end
        
        return {out[3], out[2], out[1], out[0]};
    endfunction
    
    // Expected decryption MixColumns using specification's formula
    // Uses mix_out_enc and intermediate y values
    function automatic logic [31:0] expected_dec(input logic [31:0] in);
        logic [7:0] col [4];
        logic [7:0] out [4];
        logic [7:0] y0, y1, y2;
        logic [31:0] enc_out;
        
        // Extract bytes
        for (int i = 0; i < 4; i++) begin
            col[i] = in[i*8 +: 8];
        end
        
        // Compute intermediate y values as per spec
        y0 = aes_mult_04(col[0] ^ col[2]);
        y1 = aes_mult_04(col[1] ^ col[3]);
        y2 = aes_mult_02(y0 ^ y1);
        
        // Compute encryption output first
        enc_out = expected_enc(in);
        
        // Decryption output derived from encryption output and y values
        // mix_out_dec = mix_out_enc ^ {y2, y1, y0, y2} (based on spec structure)
        out[0] = enc_out[7:0] ^ y2;
        out[1] = enc_out[15:8] ^ y0;
        out[2] = enc_out[23:16] ^ y1;
        out[3] = enc_out[31:24] ^ y2;
        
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
