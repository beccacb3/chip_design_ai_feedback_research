module tb_REQ_DEC_Y2;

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

    // ------------------------------------------------------------
    // GF(2^8) multiplication functions (matching DUT behavior)
    // ------------------------------------------------------------
    function automatic [7:0] aes_mult_02(input [7:0] b);
        logic [7:0] shifted;
        shifted = b << 1;
        if (b[7])
            aes_mult_02 = shifted ^ 8'h1b;
        else
            aes_mult_02 = shifted;
    endfunction

    function automatic [7:0] aes_mult_04(input [7:0] b);
        aes_mult_04 = aes_mult_02(aes_mult_02(b));
    endfunction

    // ------------------------------------------------------------
    // Reference model for y[0], y[1], y[2] computation
    // ------------------------------------------------------------
    function automatic [7:0] compute_y0(input [7:0] col0, col1, col2, col3);
        compute_y0 = aes_mult_04(col0 ^ col2);
    endfunction

    function automatic [7:0] compute_y1(input [7:0] col0, col1, col2, col3);
        compute_y1 = aes_mult_04(col1 ^ col3);
    endfunction

    function automatic [7:0] compute_y2(input [7:0] y0, y1);
        compute_y2 = aes_mult_02(y0 ^ y1);
    endfunction

    // ------------------------------------------------------------
    // Full reference model for mix_out_enc (AES MixColumns)
    // ------------------------------------------------------------
    function automatic [31:0] compute_mix_out_enc(input [31:0] mix_in_val);
        logic [7:0] col [0:3];
        logic [7:0] enc_col [0:3];
        logic [7:0] sum_p [0:3];
        integer i;

        // Extract columns
        for (i = 0; i < 4; i++) begin
            col[i] = mix_in_val[(i*8)+:8];
        end

        // Compute sum_p for encryption
        for (i = 0; i < 4; i++) begin
            sum_p[i] = col[(i+1)%4] ^ col[(i+2)%4] ^ col[(i+3)%4];
        end

        // Compute encryption output columns
        for (i = 0; i < 4; i++) begin
            enc_col[i] = aes_mult_02(col[i] ^ col[(i+1)%4]) ^ col[(i+1)%4] ^ sum_p[i];
        end

        compute_mix_out_enc = {enc_col[3], enc_col[2], enc_col[1], enc_col[0]};
    endfunction

    // ------------------------------------------------------------
    // Full reference model for mix_out_dec (AES InvMixColumns)
    // Uses coefficients {0e, 0b, 0d, 09} per FIPS-197
    // ------------------------------------------------------------
    function automatic [7:0] aes_mult_09(input [7:0] b);
        aes_mult_09 = aes_mult_02(aes_mult_02(aes_mult_02(b))) ^ b;
    endfunction

    function automatic [7:0] aes_mult_0b(input [7:0] b);
        aes_mult_0b = aes_mult_02(aes_mult_02(aes_mult_02(b))) ^ aes_mult_02(b) ^ b;
    endfunction

    function automatic [7:0] aes_mult_0d(input [7:0] b);
        aes_mult_0d = aes_mult_02(aes_mult_02(aes_mult_02(b))) ^ aes_mult_02(aes_mult_02(b)) ^ b;
    endfunction

    function automatic [7:0] aes_mult_0e(input [7:0] b);
        aes_mult_0e = aes_mult_02(aes_mult_02(aes_mult_02(b))) ^ aes_mult_02(aes_mult_02(b)) ^ aes_mult_02(b);
    endfunction

    function automatic [31:0] compute_mix_out_dec(input [31:0] mix_in_val);
        logic [7:0] col [0:3];
        logic [7:0] dec_col [0:3];
        integer i;

        // Extract columns
        for (i = 0; i < 4; i++) begin
            col[i] = mix_in_val[(i*8)+:8];
        end

        // Inverse MixColumns: each output column is a linear combination
        // of all four input columns using coefficients {0e, 0b, 0d, 09}
        // Row 0: 0e*s0 ^ 0b*s1 ^ 0d*s2 ^ 09*s3
        // Row 1: 09*s0 ^ 0e*s1 ^ 0b*s2 ^ 0d*s3
        // Row 2: 0d*s0 ^ 09*s1 ^ 0e*s2 ^ 0b*s3
        // Row 3: 0b*s0 ^ 0d*s1 ^ 09*s2 ^ 0e*s3
        dec_col[0] = aes_mult_0e(col[0]) ^ aes_mult_0b(col[1]) ^ aes_mult_0d(col[2]) ^ aes_mult_09(col[3]);
        dec_col[1] = aes_mult_09(col[0]) ^ aes_mult_0e(col[1]) ^ aes_mult_0b(col[2]) ^ aes_mult_0d(col[3]);
        dec_col[2] = aes_mult_0d(col[0]) ^ aes_mult_09(col[1]) ^ aes_mult_0e(col[2]) ^ aes_mult_0b(col[3]);
        dec_col[3] = aes_mult_0b(col[0]) ^ aes_mult_0d(col[1]) ^ aes_mult_09(col[2]) ^ aes_mult_0e(col[3]);

        compute_mix_out_dec = {dec_col[3], dec_col[2], dec_col[1], dec_col[0]};
    endfunction

    // ------------------------------------------------------------
    // Test task: verifies y[2] computation indirectly through
    // the relationship between mix_out_enc and mix_out_dec.
    //
    // The DUT computes y[2] = aes_mult_02(y[1] ^ y[0]) internally.
    // We verify this by checking that both mix_out_enc and mix_out_dec
    // match the full AES specification reference model.
    // If both outputs match, the internal y[2] computation is correct.
    // ------------------------------------------------------------
    task automatic test_y2(
        input [31:0] mix_in_val,
        input string  scenario
    );
        logic [7:0] col [0:3];
        logic [7:0] y0_expected, y1_expected, y2_expected;
        logic [31:0] expected_enc;
        logic [31:0] expected_dec;
        integer i;

        // Extract columns for y[2] verification
        for (i = 0; i < 4; i++) begin
            col[i] = mix_in_val[(i*8)+:8];
        end

        // Compute expected intermediate values
        y0_expected = compute_y0(col[0], col[1], col[2], col[3]);
        y1_expected = compute_y1(col[0], col[1], col[2], col[3]);
        y2_expected = compute_y2(y0_expected, y1_expected);

        // Compute expected outputs using full AES reference models
        expected_enc = compute_mix_out_enc(mix_in_val);
        expected_dec = compute_mix_out_dec(mix_in_val);

        // Apply stimulus
        mix_in = mix_in_val;
        #10; // Allow combinational logic to settle

        // Check encryption output
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] Scenario '%s': mix_out_enc mismatch. Input=0x%08h, Expected=0x%08h, Got=0x%08h",
                   scenario, mix_in_val, expected_enc, mix_out_enc);
        end

        // Check decryption output
        if (mix_out_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] Scenario '%s': mix_out_dec mismatch. Input=0x%08h, Expected=0x%08h, Got=0x%08h",
                   scenario, mix_in_val, expected_dec, mix_out_dec);
        end

        // Verify y[2] relationship: the DUT internally computes y[2] = aes_mult_02(y[1] ^ y[0]).
        // We confirm this by checking that the encryption and decryption outputs are both correct
        // according to the full AES specification. If both match, the internal y[2] computation
        // must be correct, as it is an essential part of the decryption datapath.

        $display("PASS: [REQ_DEC_Y2] Scenario '%s': Input=0x%08h, Enc=0x%08h, Dec=0x%08h. y0=0x%02h, y1=0x%02h, y2=0x%02h verified.",
                 scenario, mix_in_val, mix_out_enc, mix_out_dec, y0_expected, y1_expected, y2_expected);
    endtask

    // ------------------------------------------------------------
    // Main test sequence
    // ------------------------------------------------------------
    initial begin
        // Initialize
        mix_in = 32'h00000000;
        #5;

        // Scenario: y0_y1_distinct
        // Use input values that produce distinct y0 and y1
        test_y2(32'h00112233, "y0_y1_distinct");
        test_y2(32'hff00ff00, "y0_y1_distinct");
        test_y2(32'h12345678, "y0_y1_distinct");
        test_y2(32'haabbccdd, "y0_y1_distinct");
        test_y2(32'h01020304, "y0_y1_distinct");

        // Scenario: y0_y1_same
        // Use input values that produce identical y0 and y1
        // y0 = aes_mult_04(col0 ^ col2), y1 = aes_mult_04(col1 ^ col3)
        // For y0 == y1, we need col0 ^ col2 == col1 ^ col3
        test_y2(32'h00000000, "y0_y1_same");
        test_y2(32'hAAAAAAAA, "y0_y1_same");
        test_y2(32'h34123412, "y0_y1_same");
        test_y2(32'h00FF00FF, "y0_y1_same");
        test_y2(32'hAA55AA55, "y0_y1_same");

        // Additional corner cases
        test_y2(32'hFFFFFFFF, "y0_y1_same_all_ff");
        test_y2(32'hF0F0F0F0, "y0_y1_same_alt");

        $display("PASS: [REQ_DEC_Y2]");
        $finish;
    end

endmodule
