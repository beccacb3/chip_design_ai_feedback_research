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
    
    // Testbench local functions for AES GF(2^8) operations
    function automatic logic [7:0] gf_mult_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7]) result = result ^ 8'h1b;
        return result;
    endfunction
    
    function automatic logic [7:0] gf_mult_04(input logic [7:0] a);
        return gf_mult_02(gf_mult_02(a));
    endfunction
    
    function automatic logic [7:0] gf_mult_08(input logic [7:0] a);
        return gf_mult_02(gf_mult_04(a));
    endfunction
    
    function automatic logic [7:0] gf_mult_09(input logic [7:0] a);
        return gf_mult_08(a) ^ a;
    endfunction
    
    function automatic logic [7:0] gf_mult_11(input logic [7:0] a);
        return gf_mult_08(a) ^ gf_mult_02(a) ^ a;
    endfunction
    
    function automatic logic [7:0] gf_mult_13(input logic [7:0] a);
        return gf_mult_08(a) ^ gf_mult_04(a) ^ a;
    endfunction
    
    function automatic logic [7:0] gf_mult_14(input logic [7:0] a);
        return gf_mult_08(a) ^ gf_mult_04(a) ^ gf_mult_02(a);
    endfunction
    
    // Reference model for encryption MixColumns (standard AES)
    function automatic logic [31:0] ref_mix_out_enc(input logic [31:0] in);
        logic [7:0] col [4];
        logic [7:0] enc_col [4];
        logic [31:0] enc_result;
        
        // Extract bytes (col[0] = LSB, col[3] = MSB)
        for (int i = 0; i < 4; i++) begin
            col[i] = in[i*8 +: 8];
        end
        
        // Standard AES MixColumns matrix multiplication
        enc_col[0] = gf_mult_02(col[0]) ^ gf_mult_03(col[1]) ^ col[2] ^ col[3];
        enc_col[1] = col[0] ^ gf_mult_02(col[1]) ^ gf_mult_03(col[2]) ^ col[3];
        enc_col[2] = col[0] ^ col[1] ^ gf_mult_02(col[2]) ^ gf_mult_03(col[3]);
        enc_col[3] = gf_mult_03(col[0]) ^ col[1] ^ col[2] ^ gf_mult_02(col[3]);
        
        enc_result = {enc_col[3], enc_col[2], enc_col[1], enc_col[0]};
        return enc_result;
    endfunction
    
    function automatic logic [7:0] gf_mult_03(input logic [7:0] a);
        return gf_mult_02(a) ^ a;
    endfunction
    
    // Reference model for decryption using DUT's algorithm
    // Based on specification: mix_out_dec derived from mix_out_enc and y[0:2]
    function automatic logic [31:0] ref_mix_out_dec(input logic [31:0] in);
        logic [7:0] col [4];
        logic [7:0] enc_col [4];
        logic [7:0] y [3];
        logic [7:0] dec_col [4];
        logic [31:0] enc_result;
        logic [31:0] dec_result;
        
        // Extract bytes
        for (int i = 0; i < 4; i++) begin
            col[i] = in[i*8 +: 8];
        end
        
        // Compute encryption output first
        enc_result = ref_mix_out_enc(in);
        for (int i = 0; i < 4; i++) begin
            enc_col[i] = enc_result[i*8 +: 8];
        end
        
        // Compute y values as per specification
        y[0] = gf_mult_04(col[0] ^ col[2]);
        y[1] = gf_mult_04(col[1] ^ col[3]);
        y[2] = gf_mult_02(y[0] ^ y[1]);
        
        // Compute decryption output using mix_out_enc and y values
        dec_col[0] = enc_col[0] ^ y[0] ^ y[2];
        dec_col[1] = enc_col[1] ^ y[1] ^ y[2];
        dec_col[2] = enc_col[2] ^ y[0] ^ y[2];
        dec_col[3] = enc_col[3] ^ y[1] ^ y[2];
        
        dec_result = {dec_col[3], dec_col[2], dec_col[1], dec_col[0]};
        return dec_result;
    endfunction
    
    // Task to check decryption output
    task automatic check_dec(input logic [31:0] stimulus, input string scenario);
        logic [31:0] expected;
        expected = ref_mix_out_dec(stimulus);
        #1; // Small delay for combinational settling
        if (mix_out_dec !== expected) begin
            $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] %s: mix_out_dec mismatch. Expected %h, got %h", 
                   scenario, expected, mix_out_dec);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Test 1: dec_zero_input
        mix_in = 32'h00000000;
        #1;
        if (mix_out_dec !== 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] dec_zero_input: Expected 0, got %h", mix_out_dec);
        end
        
        // Test 2: dec_input_nonzero - simple nonzero value
        mix_in = 32'h01020304;
        check_dec(mix_in, "dec_input_nonzero");
        
        // Test 3: dec_all_bytes_distinct - all bytes different
        mix_in = 32'h0A1B2C3D;
        check_dec(mix_in, "dec_all_bytes_distinct");
        
        // Test 4: dec_y0_y1_distinct - ensure y0 and y1 are distinct
        // Choose values where col0^col2 != col1^col3
        mix_in = 32'h12345678;
        check_dec(mix_in, "dec_y0_y1_distinct");
        
        // Additional edge cases
        // Test with maximum values
        mix_in = 32'hFFFFFFFF;
        check_dec(mix_in, "dec_all_ones");
        
        // Test with alternating pattern
        mix_in = 32'hAA55AA55;
        check_dec(mix_in, "dec_alternating");
        
        // Test with single byte set
        mix_in = 32'h000000FF;
        check_dec(mix_in, "dec_single_byte");
        
        // Test with random values
        mix_in = 32'hDEADBEEF;
        check_dec(mix_in, "dec_random1");
        
        mix_in = 32'h13579BDF;
        check_dec(mix_in, "dec_random2");
        
        $display("PASS: [REQ_DEC_MIXCOLUMNS]");
        $finish;
    end
    
    // Monitor for unexpected X/Z values
    always @(mix_in) begin
        if (mix_in === 32'hX || mix_in === 32'hZ) begin
            $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] Input contains X/Z values");
        end
    end
    
endmodule
