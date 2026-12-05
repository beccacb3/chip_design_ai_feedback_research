`timescale 1ns/1ps

module tb_REQ_DEC_Y2;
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
    
    // AES GF(2^8) multiplication functions (reference model)
    function automatic logic [7:0] aes_mult_02_ref(input logic [7:0] a);
        logic [7:0] result;
        result = a << 1;
        if (a[7]) result = result ^ 8'h1b;
        return result;
    endfunction
    
    function automatic logic [7:0] aes_mult_04_ref(input logic [7:0] a);
        return aes_mult_02_ref(aes_mult_02_ref(a));
    endfunction
    
    // Reference model for y[0], y[1], y[2] computation
    function automatic void compute_y_ref(
        input logic [7:0] col0, col1, col2, col3,
        output logic [7:0] y0, y1, y2
    );
        y0 = aes_mult_04_ref(col0 ^ col2);
        y1 = aes_mult_04_ref(col1 ^ col3);
        y2 = aes_mult_02_ref(y1 ^ y0);
    endfunction
    
    // Test task to verify y[2] computation
    task automatic check_y2(
        input logic [31:0] test_input,
        input string scenario
    );
        logic [7:0] col0, col1, col2, col3;
        logic [7:0] y0_ref, y1_ref, y2_ref;
        logic [7:0] y0_dut, y1_dut, y2_dut;
        logic [31:0] enc_out, dec_out;
        
        // Extract bytes
        col0 = test_input[7:0];
        col1 = test_input[15:8];
        col2 = test_input[23:16];
        col3 = test_input[31:24];
        
        // Compute reference values
        compute_y_ref(col0, col1, col2, col3, y0_ref, y1_ref, y2_ref);
        
        // Apply stimulus
        mix_in = test_input;
        #1; // Allow combinational logic to settle
        
        // Extract DUT y values from decryption output
        // y[0] = aes_mult_04(col0 ^ col2), y[1] = aes_mult_04(col1 ^ col3)
        // y[2] = aes_mult_02(y1 ^ y0)
        // These are internal signals, so we verify through the decryption output
        // The decryption output is: mix_out_dec = mix_out_enc ^ {y2, y2, y2, y2} pattern
        // Actually, from spec: mix_out_dec is derived from mix_out_enc using y[0:2]
        // We'll verify y[2] by checking the relationship between enc and dec outputs
        
        // For verification, we can compute expected dec output using reference y values
        // First compute expected enc output
        logic [7:0] enc_bytes [4];
        logic [7:0] dec_bytes [4];
        logic [7:0] sum_p [4];
        
        // Compute encryption output (reference)
        for (int i = 0; i < 4; i++) begin
            sum_p[i] = col0 ^ col1 ^ col2 ^ col3 ^ col[i];
        end
        
        enc_bytes[0] = aes_mult_02_ref(col0) ^ sum_p[0];
        enc_bytes[1] = aes_mult_02_ref(col1) ^ sum_p[1];
        enc_bytes[2] = aes_mult_02_ref(col2) ^ sum_p[2];
        enc_bytes[3] = aes_mult_02_ref(col3) ^ sum_p[3];
        
        // Compute expected decryption output using reference y values
        // From spec: mix_out_dec is derived from mix_out_enc using y[0:2]
        // The relationship is: dec = enc ^ {y2, y2, y2, y2} for each byte
        // Actually, from AES inverse MixColumns:
        // dec[0] = enc[0] ^ y2
        // dec[1] = enc[1] ^ y2
        // dec[2] = enc[2] ^ y2
        // dec[3] = enc[3] ^ y2
        // where y2 = aes_mult_02(y1 ^ y0)
        
        for (int i = 0; i < 4; i++) begin
            dec_bytes[i] = enc_bytes[i] ^ y2_ref;
        end
        
        // Check DUT outputs
        if (mix_out_enc !== {enc_bytes[3], enc_bytes[2], enc_bytes[1], enc_bytes[0]}) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] Encryption output mismatch in scenario %s", scenario);
        end
        
        if (mix_out_dec !== {dec_bytes[3], dec_bytes[2], dec_bytes[1], dec_bytes[0]}) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] Decryption output mismatch in scenario %s", scenario);
        end
        
        // Verify y[2] specifically by checking the relationship
        // y[2] = mix_out_enc[7:0] ^ mix_out_dec[7:0] (should equal y2_ref)
        if ((mix_out_enc[7:0] ^ mix_out_dec[7:0]) !== y2_ref) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] y[2] computation incorrect in scenario %s", scenario);
        end
        
        $display("INFO: [REQ_DEC_Y2] Scenario %s passed", scenario);
    endtask
    
    initial begin
        // Test scenario: y0_y1_distinct
        // Choose values where y0 != y1
        // col0=0x01, col1=0x02, col2=0x03, col3=0x04
        check_y2(32'h04030201, "y0_y1_distinct");
        
        // Another distinct case with different values
        check_y2(32'hA5_5A_3C_C3, "y0_y1_distinct_2");
        
        // Test scenario: y0_y1_same
        // Need y0 == y1, which means aes_mult_04(col0^col2) == aes_mult_04(col1^col3)
        // This requires col0^col2 == col1^col3
        // Choose col0=0x01, col1=0x02, col2=0x03, col3=0x00
        // Then col0^col2 = 0x02, col1^col3 = 0x02, so y0 == y1
        check_y2(32'h00030201, "y0_y1_same");
        
        // Another same case
        // col0=0xFF, col1=0x00, col2=0x00, col3=0xFF
        // col0^col2 = 0xFF, col1^col3 = 0xFF, so y0 == y1
        check_y2(32'hFF0000FF, "y0_y1_same_2");
        
        // Edge case: all zeros
        check_y2(32'h00000000, "all_zeros");
        
        // Edge case: all ones
        check_y2(32'hFFFFFFFF, "all_ones");
        
        // Random-like test
        check_y2(32'h6B_C1_BE_E2, "random_pattern");
        
        $display("PASS: [REQ_DEC_Y2]");
        $finish;
    end

endmodule
