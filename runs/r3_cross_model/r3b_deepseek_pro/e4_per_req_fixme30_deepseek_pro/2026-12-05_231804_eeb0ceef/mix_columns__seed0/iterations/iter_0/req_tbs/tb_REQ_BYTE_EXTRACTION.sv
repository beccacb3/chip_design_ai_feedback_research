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

    // Internal byte extraction expected values
    // According to spec: col[0] is LSB (bits 7:0), col[3] is MSB (bits 31:24)
    logic [7:0] expected_col [0:3];

    // Task to set input and compute expected column bytes
    task automatic set_input_and_expect(input logic [31:0] val);
        mix_in = val;
        expected_col[0] = val[7:0];
        expected_col[1] = val[15:8];
        expected_col[2] = val[23:16];
        expected_col[3] = val[31:24];
    endtask

    // Function to compute expected mix_out_enc based on internal signals
    // This function replicates the DUT's encryption logic to verify byte extraction
    // indirectly through the outputs. Since we cannot access internal signals,
    // we verify byte extraction by checking that the outputs match the expected
    // transformation based on the extracted bytes.
    function automatic [31:0] compute_expected_enc(input logic [31:0] in);
        logic [7:0] col [0:3];
        logic [7:0] sum_p [0:3];
        logic [7:0] mult2 [0:3];
        logic [7:0] result [0:3];

        // Extract bytes (same as DUT)
        col[0] = in[7:0];
        col[1] = in[15:8];
        col[2] = in[23:16];
        col[3] = in[31:24];

        // Compute sum_p[j] = XOR of all columns except col[j]
        sum_p[0] = col[1] ^ col[2] ^ col[3];
        sum_p[1] = col[0] ^ col[2] ^ col[3];
        sum_p[2] = col[0] ^ col[1] ^ col[3];
        sum_p[3] = col[0] ^ col[1] ^ col[2];

        // Compute aes_mult_02 for each column
        for (int i = 0; i < 4; i++) begin
            mult2[i] = aes_mult_02(col[i]);
        end

        // Compute result bytes
        for (int j = 0; j < 4; j++) begin
            result[j] = mult2[j] ^ sum_p[j];
        end

        return {result[3], result[2], result[1], result[0]};
    endfunction

    // Function to compute expected mix_out_dec based on internal signals
    function automatic [31:0] compute_expected_dec(input logic [31:0] in);
        logic [7:0] col [0:3];
        logic [7:0] y [0:2];
        logic [7:0] enc_result [0:3];
        logic [7:0] dec_result [0:3];
        logic [31:0] enc_val;

        // Extract bytes (same as DUT)
        col[0] = in[7:0];
        col[1] = in[15:8];
        col[2] = in[23:16];
        col[3] = in[31:24];

        // Compute encryption result first
        enc_val = compute_expected_enc(in);
        enc_result[0] = enc_val[7:0];
        enc_result[1] = enc_val[15:8];
        enc_result[2] = enc_val[23:16];
        enc_result[3] = enc_val[31:24];

        // Compute y signals for decryption
        y[0] = aes_mult_04(col[0] ^ col[2]);
        y[1] = aes_mult_04(col[1] ^ col[3]);
        y[2] = aes_mult_02(y[0] ^ y[1]);

        // Compute decryption result
        dec_result[0] = enc_result[0] ^ y[2];
        dec_result[1] = enc_result[1] ^ y[2];
        dec_result[2] = enc_result[2] ^ y[2];
        dec_result[3] = enc_result[3] ^ y[2];

        return {dec_result[3], dec_result[2], dec_result[1], dec_result[0]};
    endfunction

    // GF(2^8) multiplication by 2
    function automatic [7:0] aes_mult_02(input [7:0] x);
        logic [7:0] shifted;
        shifted = x << 1;
        if (x[7])
            aes_mult_02 = shifted ^ 8'h1b;
        else
            aes_mult_02 = shifted;
    endfunction

    // GF(2^8) multiplication by 4
    function automatic [7:0] aes_mult_04(input [7:0] x);
        aes_mult_04 = aes_mult_02(aes_mult_02(x));
    endfunction

    // Task to verify outputs match expected values
    task automatic check_outputs(input [31:0] expected_enc, input [31:0] expected_dec);
        // Allow time for combinational logic to settle
        #1;
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] mix_out_enc mismatch. Input: 0x%08h, Expected: 0x%08h, Got: 0x%08h",
                   mix_in, expected_enc, mix_out_enc);
        end
        if (mix_out_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] mix_out_dec mismatch. Input: 0x%08h, Expected: 0x%08h, Got: 0x%08h",
                   mix_in, expected_dec, mix_out_dec);
        end
    endtask

    // Test procedure
    initial begin
        // Test 1: byte0_distinct - Only byte 0 (LSB) is non-zero, others zero
        set_input_and_expect(32'h000000AB);
        check_outputs(compute_expected_enc(mix_in), compute_expected_dec(mix_in));

        // Test 2: byte3_distinct - Only byte 3 (MSB) is non-zero, others zero
        set_input_and_expect(32'hCD000000);
        check_outputs(compute_expected_enc(mix_in), compute_expected_dec(mix_in));

        // Test 3: all_bytes_distinct - All four bytes have distinct non-zero values
        set_input_and_expect(32'h12_34_56_78);
        check_outputs(compute_expected_enc(mix_in), compute_expected_dec(mix_in));

        // Additional corner cases to ensure byte extraction is correct
        // Test 4: All bytes zero
        set_input_and_expect(32'h00000000);
        check_outputs(compute_expected_enc(mix_in), compute_expected_dec(mix_in));

        // Test 5: All bytes maximum value
        set_input_and_expect(32'hFFFFFFFF);
        check_outputs(compute_expected_enc(mix_in), compute_expected_dec(mix_in));

        // Test 6: Alternating byte patterns to catch byte swapping errors
        set_input_and_expect(32'hAA_BB_CC_DD);
        check_outputs(compute_expected_enc(mix_in), compute_expected_dec(mix_in));

        // Test 7: Verify byte ordering with specific pattern
        // col[0]=0x01, col[1]=0x02, col[2]=0x04, col[3]=0x08
        set_input_and_expect(32'h08_04_02_01);
        check_outputs(compute_expected_enc(mix_in), compute_expected_dec(mix_in));

        // Test 8: Reverse ordering to ensure no byte swapping
        // col[0]=0x80, col[1]=0x40, col[2]=0x20, col[3]=0x10
        set_input_and_expect(32'h10_20_40_80);
        check_outputs(compute_expected_enc(mix_in), compute_expected_dec(mix_in));

        // All checks passed
        $display("PASS: [REQ_BYTE_EXTRACTION]");
        $finish;
    end

endmodule
