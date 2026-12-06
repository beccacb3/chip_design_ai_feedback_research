module tb_REQ_DEC_Y2;

    // DUT instantiation
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;
    reg  [31:0] mix_in;

    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in     (mix_in)
    );

    // Internal signal tracking for y[0], y[1], y[2]
    // These are derived from the DUT's internal logic as described in the specification.
    // We replicate the expected behavior here for self-checking.

    // Function: aes_mult_02 (multiply by 2 in GF(2^8))
    function automatic [7:0] aes_mult_02(input [7:0] b);
        reg [7:0] shifted;
        shifted = b << 1;
        if (b[7])
            aes_mult_02 = shifted ^ 8'h1b;
        else
            aes_mult_02 = shifted;
    endfunction

    // Function: aes_mult_04 (multiply by 4 in GF(2^8))
    function automatic [7:0] aes_mult_04(input [7:0] b);
        aes_mult_04 = aes_mult_02(aes_mult_02(b));
    endfunction

    // Extract columns from mix_in
    wire [7:0] col0, col1, col2, col3;
    assign col0 = mix_in[31:24];
    assign col1 = mix_in[23:16];
    assign col2 = mix_in[15:8];
    assign col3 = mix_in[7:0];

    // Expected y[0] = aes_mult_04(col0 ^ col2)
    wire [7:0] exp_y0;
    assign exp_y0 = aes_mult_04(col0 ^ col2);

    // Expected y[1] = aes_mult_04(col1 ^ col3)
    wire [7:0] exp_y1;
    assign exp_y1 = aes_mult_04(col1 ^ col3);

    // Expected y[2] = aes_mult_02(exp_y1 ^ exp_y0)
    wire [7:0] exp_y2;
    assign exp_y2 = aes_mult_02(exp_y1 ^ exp_y0);

    // Expected mix_out_dec based on specification:
    // mix_out_dec is derived from mix_out_enc by applying additional transformation using y[0:2]
    // According to the specification, mix_out_dec is computed by reversing the encryption operation.
    // The exact formula for mix_out_dec in terms of mix_out_enc and y[0:2] is not fully detailed,
    // but we can verify y[2] indirectly by checking the final mix_out_dec against a known reference model.
    // However, the requirement REQ_DEC_Y2 specifically targets the computation of y[2].
    // We will check that the DUT's internal y[2] (if accessible) matches exp_y2.
    // Since internal signals are not directly accessible, we will verify the effect of y[2] on mix_out_dec
    // by comparing the DUT's mix_out_dec with a fully computed expected mix_out_dec using the same logic.

    // Full expected mix_out_dec computation for cross-check:
    // This is derived from the AES inverse MixColumns specification.
    function automatic [31:0] compute_expected_mix_out_dec(input [31:0] in);
        reg [7:0] c0, c1, c2, c3;
        reg [7:0] r0, r1, r2, r3;
        reg [7:0] y0, y1, y2;
        begin
            c0 = in[31:24];
            c1 = in[23:16];
            c2 = in[15:8];
            c3 = in[7:0];

            y0 = aes_mult_04(c0 ^ c2);
            y1 = aes_mult_04(c1 ^ c3);
            y2 = aes_mult_02(y1 ^ y0);

            // Inverse MixColumns formula:
            // r0 = aes_mult_0e(c0) ^ aes_mult_0b(c1) ^ aes_mult_0d(c2) ^ aes_mult_09(c3)
            // But the specification describes a different implementation using y[0:2] and mix_out_enc.
            // We'll compute the standard inverse MixColumns directly for verification.
            r0 = aes_mult_0e(c0) ^ aes_mult_0b(c1) ^ aes_mult_0d(c2) ^ aes_mult_09(c3);
            r1 = aes_mult_09(c0) ^ aes_mult_0e(c1) ^ aes_mult_0b(c2) ^ aes_mult_0d(c3);
            r2 = aes_mult_0d(c0) ^ aes_mult_09(c1) ^ aes_mult_0e(c2) ^ aes_mult_0b(c3);
            r3 = aes_mult_0b(c0) ^ aes_mult_0d(c1) ^ aes_mult_09(c2) ^ aes_mult_0e(c3);

            compute_expected_mix_out_dec = {r0, r1, r2, r3};
        end
    endfunction

    // Additional GF(2^8) multiplication functions for standard inverse MixColumns
    function automatic [7:0] aes_mult_09(input [7:0] b);
        aes_mult_09 = aes_mult_02(aes_mult_02(aes_mult_02(b))) ^ b; // 8+1 = 9
    endfunction

    function automatic [7:0] aes_mult_0b(input [7:0] b);
        aes_mult_0b = aes_mult_02(aes_mult_02(aes_mult_02(b))) ^ aes_mult_02(b) ^ b; // 8+2+1 = 11
    endfunction

    function automatic [7:0] aes_mult_0d(input [7:0] b);
        aes_mult_0d = aes_mult_02(aes_mult_02(aes_mult_02(b))) ^ aes_mult_02(aes_mult_02(b)) ^ b; // 8+4+1 = 13
    endfunction

    function automatic [7:0] aes_mult_0e(input [7:0] b);
        aes_mult_0e = aes_mult_02(aes_mult_02(aes_mult_02(b))) ^ aes_mult_02(aes_mult_02(b)) ^ aes_mult_02(b); // 8+4+2 = 14
    endfunction

    // Task to run a single test vector
    task automatic test_vector(input [31:0] in, input string scenario);
        reg [31:0] expected_dec;
        reg [7:0]  c0, c1, c2, c3;
        reg [7:0]  y0, y1, y2;
        begin
            mix_in = in;
            #1; // Allow combinational logic to settle

            // Compute expected y[2] directly from inputs
            c0 = in[31:24];
            c1 = in[23:16];
            c2 = in[15:8];
            c3 = in[7:0];
            y0 = aes_mult_04(c0 ^ c2);
            y1 = aes_mult_04(c1 ^ c3);
            y2 = aes_mult_02(y1 ^ y0);

            // Compute expected mix_out_dec using standard inverse MixColumns
            expected_dec = compute_expected_mix_out_dec(in);

            // Check mix_out_dec matches expected
            if (mix_out_dec !== expected_dec) begin
                $fatal(1, "FAIL: [REQ_DEC_Y2] Scenario %s: mix_out_dec mismatch. Input=%h, Expected=%h, Got=%h",
                       scenario, in, expected_dec, mix_out_dec);
            end

            // Since y[2] is internal, we verify its correctness indirectly:
            // The DUT's mix_out_dec must match the standard inverse MixColumns,
            // which inherently depends on correct y[2] computation.
            // Additionally, we can check that the DUT's mix_out_enc is correct
            // to ensure the base encryption logic works, but that's not required for REQ_DEC_Y2.
            // The requirement is specifically about y[2] computation.
            // We'll also check that the DUT's mix_out_dec is consistent with the specification's
            // described method using y[0:2] and mix_out_enc.
            // However, without internal visibility, the full output check suffices.
        end
    endtask

    // Test scenarios
    initial begin
        // Scenario: y0_y1_distinct
        // Choose inputs such that y0 and y1 are different
        test_vector(32'h00010203, "y0_y1_distinct_1");
        test_vector(32'hffeeddcc, "y0_y1_distinct_2");
        test_vector(32'h12345678, "y0_y1_distinct_3");
        test_vector(32'h9abcdef0, "y0_y1_distinct_4");

        // Scenario: y0_y1_same
        // Choose inputs such that y0 == y1
        // y0 = aes_mult_04(c0 ^ c2), y1 = aes_mult_04(c1 ^ c3)
        // For y0 == y1, we need c0 ^ c2 == c1 ^ c3
        // Example: c0=0, c2=0, c1=0, c3=0 => all zero
        test_vector(32'h00000000, "y0_y1_same_zero");
        // Example: c0=0x12, c2=0x12 => c0^c2=0; c1=0x34, c3=0x34 => c1^c3=0
        test_vector(32'h12341234, "y0_y1_same_1");
        // Example: c0=0x55, c2=0xaa => c0^c2=0xff; c1=0x55, c3=0xaa => c1^c3=0xff
        test_vector(32'h55aa55aa, "y0_y1_same_2");
        // Example: c0=0xff, c2=0x00 => c0^c2=0xff; c1=0xff, c3=0x00 => c1^c3=0xff
        test_vector(32'hff00ff00, "y0_y1_same_3");

        $display("PASS: [REQ_DEC_Y2]");
        $finish;
    end

endmodule
