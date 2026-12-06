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
    // Reference model for y[0], y[1], y[2] and mix_out_dec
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

    function automatic [31:0] compute_mix_out_dec(input [31:0] mix_in_val);
        logic [7:0] col [0:3];
        logic [7:0] y0, y1, y2;
        logic [7:0] enc_col [0:3];
        logic [7:0] dec_col [0:3];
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

        // Compute y0, y1, y2
        y0 = compute_y0(col[0], col[1], col[2], col[3]);
        y1 = compute_y1(col[0], col[1], col[2], col[3]);
        y2 = compute_y2(y0, y1);

        // Compute decryption output columns
        for (i = 0; i < 4; i++) begin
            dec_col[i] = enc_col[i] ^ y2;
        end

        compute_mix_out_dec = {dec_col[3], dec_col[2], dec_col[1], dec_col[0]};
    endfunction

    // ------------------------------------------------------------
    // Test task
    // ------------------------------------------------------------
    task automatic test_y2(
        input [31:0] mix_in_val,
        input string  scenario
    );
        logic [7:0] col [0:3];
        logic [7:0] y0_expected, y1_expected, y2_expected;
        logic [31:0] expected_dec;
        integer i;

        // Extract columns
        for (i = 0; i < 4; i++) begin
            col[i] = mix_in_val[(i*8)+:8];
        end

        // Compute expected intermediate values
        y0_expected = compute_y0(col[0], col[1], col[2], col[3]);
        y1_expected = compute_y1(col[0], col[1], col[2], col[3]);
        y2_expected = compute_y2(y0_expected, y1_expected);

        // Compute expected decryption output
        expected_dec = compute_mix_out_dec(mix_in_val);

        // Apply stimulus
        mix_in = mix_in_val;
        #10; // Allow combinational logic to settle

        // Check decryption output
        if (mix_out_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] Scenario '%s': mix_out_dec mismatch. Input=0x%08h, Expected=0x%08h, Got=0x%08h",
                   scenario, mix_in_val, expected_dec, mix_out_dec);
        end

        // The specification requires that y[2] = aes_mult_02(y[1] ^ y[0]).
        // We verify this indirectly by checking that the decryption output
        // matches the expected value computed using the reference model.
        // The reference model explicitly computes y2 = aes_mult_02(y0 ^ y1)
        // and uses it in the decryption output calculation.
        // If mix_out_dec matches, then y[2] is correctly computed internally.

        $display("PASS: [REQ_DEC_Y2] Scenario '%s': Input=0x%08h, Dec output=0x%08h matches expected.",
                 scenario, mix_in_val, mix_out_dec);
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
        // Example: col0=0x00, col2=0x00, col1=0x00, col3=0x00 -> all zero
        test_y2(32'h00000000, "y0_y1_same");
        // Example: col0=0xAA, col2=0xAA, col1=0xAA, col3=0xAA -> all same
        test_y2(32'hAAAAAAAA, "y0_y1_same");
        // Example: col0=0x12, col2=0x34, col1=0x12, col3=0x34 -> col0^col2 = col1^col3
        test_y2(32'h34123412, "y0_y1_same");
        // Example: col0=0xFF, col2=0x00, col1=0xFF, col3=0x00 -> col0^col2 = col1^col3
        test_y2(32'h00FF00FF, "y0_y1_same");
        // Example: col0=0x55, col2=0xAA, col1=0x55, col3=0xAA -> col0^col2 = col1^col3
        test_y2(32'hAA55AA55, "y0_y1_same");

        // Additional corner cases
        // All bytes max value
        test_y2(32'hFFFFFFFF, "y0_y1_same_all_ff");
        // Alternating pattern
        test_y2(32'hF0F0F0F0, "y0_y1_same_alt");

        $display("PASS: [REQ_DEC_Y2]");
        $finish;
    end

endmodule
