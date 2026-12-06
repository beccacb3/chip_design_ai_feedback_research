module tb_REQ_BYTE_EXTRACTION;

    // DUT signals
    logic [31:0] mix_in;
    wire  [31:0] mix_out_enc;
    wire  [31:0] mix_out_dec;

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in     (mix_in)
    );

    // GF(2^8) multiplication by 2
    function automatic [7:0] aes_mult_02(input [7:0] x);
        logic [7:0] shifted;
        shifted = x << 1;
        if (x[7])
            aes_mult_02 = shifted ^ 8'h1b;
        else
            aes_mult_02 = shifted;
    endfunction

    // GF(2^8) multiplication by 3
    function automatic [7:0] aes_mult_03(input [7:0] x);
        aes_mult_03 = aes_mult_02(x) ^ x;
    endfunction

    // GF(2^8) multiplication by 4
    function automatic [7:0] aes_mult_04(input [7:0] x);
        aes_mult_04 = aes_mult_02(aes_mult_02(x));
    endfunction

    // GF(2^8) multiplication by 8
    function automatic [7:0] aes_mult_08(input [7:0] x);
        aes_mult_08 = aes_mult_02(aes_mult_04(x));
    endfunction

    // GF(2^8) multiplication by 9
    function automatic [7:0] aes_mult_09(input [7:0] x);
        aes_mult_09 = aes_mult_08(x) ^ x;
    endfunction

    // GF(2^8) multiplication by 11 (0x0b)
    function automatic [7:0] aes_mult_0b(input [7:0] x);
        aes_mult_0b = aes_mult_08(x) ^ aes_mult_02(x) ^ x;
    endfunction

    // GF(2^8) multiplication by 13 (0x0d)
    function automatic [7:0] aes_mult_0d(input [7:0] x);
        aes_mult_0d = aes_mult_08(x) ^ aes_mult_04(x) ^ x;
    endfunction

    // GF(2^8) multiplication by 14 (0x0e)
    function automatic [7:0] aes_mult_0e(input [7:0] x);
        aes_mult_0e = aes_mult_08(x) ^ aes_mult_04(x) ^ aes_mult_02(x);
    endfunction

    // Compute expected mix_out_enc using correct AES MixColumns formula
    // Specification: col[0] = LSB (bits [7:0]), col[3] = MSB (bits [31:24])
    function automatic [31:0] compute_expected_enc(input logic [31:0] in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;

        // Extract bytes per specification: col[0] = LSB, col[3] = MSB
        s0 = in[7:0];
        s1 = in[15:8];
        s2 = in[23:16];
        s3 = in[31:24];

        // AES MixColumns matrix multiplication:
        // [02 03 01 01]   [s0]
        // [01 02 03 01] * [s1]
        // [01 01 02 03]   [s2]
        // [03 01 01 02]   [s3]
        r0 = aes_mult_02(s0) ^ aes_mult_03(s1) ^ s2          ^ s3;
        r1 = s0          ^ aes_mult_02(s1) ^ aes_mult_03(s2) ^ s3;
        r2 = s0          ^ s1          ^ aes_mult_02(s2) ^ aes_mult_03(s3);
        r3 = aes_mult_03(s0) ^ s1          ^ s2          ^ aes_mult_02(s3);

        // Output: r0 at [7:0], r1 at [15:8], r2 at [23:16], r3 at [31:24]
        return {r3, r2, r1, r0};
    endfunction

    // Compute expected mix_out_dec using correct AES inverse MixColumns formula
    // Specification: col[0] = LSB (bits [7:0]), col[3] = MSB (bits [31:24])
    function automatic [31:0] compute_expected_dec(input logic [31:0] in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;

        // Extract bytes per specification: col[0] = LSB, col[3] = MSB
        s0 = in[7:0];
        s1 = in[15:8];
        s2 = in[23:16];
        s3 = in[31:24];

        // AES inverse MixColumns matrix multiplication:
        // [0e 0b 0d 09]   [s0]
        // [09 0e 0b 0d] * [s1]
        // [0d 09 0e 0b]   [s2]
        // [0b 0d 09 0e]   [s3]
        r0 = aes_mult_0e(s0) ^ aes_mult_0b(s1) ^ aes_mult_0d(s2) ^ aes_mult_09(s3);
        r1 = aes_mult_09(s0) ^ aes_mult_0e(s1) ^ aes_mult_0b(s2) ^ aes_mult_0d(s3);
        r2 = aes_mult_0d(s0) ^ aes_mult_09(s1) ^ aes_mult_0e(s2) ^ aes_mult_0b(s3);
        r3 = aes_mult_0b(s0) ^ aes_mult_0d(s1) ^ aes_mult_09(s2) ^ aes_mult_0e(s3);

        // Output: r0 at [7:0], r1 at [15:8], r2 at [23:16], r3 at [31:24]
        return {r3, r2, r1, r0};
    endfunction

    // Task to set input and verify outputs
    task automatic check_outputs(input logic [31:0] val);
        logic [31:0] expected_enc;
        logic [31:0] expected_dec;
        mix_in = val;
        expected_enc = compute_expected_enc(val);
        expected_dec = compute_expected_dec(val);
        // Allow combinational logic to settle
        #1;
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] mix_out_enc mismatch. Input: 0x%08h, Expected: 0x%08h, Got: 0x%08h",
                   val, expected_enc, mix_out_enc);
        end
        if (mix_out_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] mix_out_dec mismatch. Input: 0x%08h, Expected: 0x%08h, Got: 0x%08h",
                   val, expected_dec, mix_out_dec);
        end
    endtask

    // Test procedure
    initial begin
        // Test 1: byte0_distinct - Only byte 0 (LSB) is non-zero, others zero
        // col[0]=0xAB, col[1]=0x00, col[2]=0x00, col[3]=0x00
        check_outputs(32'h000000AB);

        // Test 2: byte3_distinct - Only byte 3 (MSB) is non-zero, others zero
        // col[0]=0x00, col[1]=0x00, col[2]=0x00, col[3]=0xCD
        check_outputs(32'hCD000000);

        // Test 3: all_bytes_distinct - All four bytes have distinct non-zero values
        // col[0]=0x78, col[1]=0x56, col[2]=0x34, col[3]=0x12
        check_outputs(32'h12345678);

        // Additional corner cases to ensure byte extraction is correct
        // Test 4: All bytes zero
        check_outputs(32'h00000000);

        // Test 5: All bytes maximum value
        check_outputs(32'hFFFFFFFF);

        // Test 6: Alternating byte patterns to catch byte swapping errors
        // col[0]=0xDD, col[1]=0xCC, col[2]=0xBB, col[3]=0xAA
        check_outputs(32'hAABBCCDD);

        // Test 7: Verify byte ordering with specific pattern
        // col[0]=0x01, col[1]=0x02, col[2]=0x04, col[3]=0x08
        check_outputs(32'h08040201);

        // Test 8: Reverse ordering to ensure no byte swapping
        // col[0]=0x80, col[1]=0x40, col[2]=0x20, col[3]=0x10
        check_outputs(32'h10204080);

        // All checks passed
        $display("PASS: [REQ_BYTE_EXTRACTION]");
        $finish;
    end

endmodule
