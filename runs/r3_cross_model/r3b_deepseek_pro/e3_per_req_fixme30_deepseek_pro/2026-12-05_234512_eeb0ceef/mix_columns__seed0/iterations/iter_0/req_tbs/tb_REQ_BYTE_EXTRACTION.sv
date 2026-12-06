module tb_REQ_BYTE_EXTRACTION;

    // DUT ports
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;
    reg  [31:0] mix_in;

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in     (mix_in)
    );

    // Internal byte extraction wires (probed from DUT for verification)
    // The DUT internally defines col[0:3] as:
    //   col[0] = mix_in[7:0]
    //   col[1] = mix_in[15:8]
    //   col[2] = mix_in[23:16]
    //   col[3] = mix_in[31:24]
    // We verify this by observing the outputs, which depend on col[].
    // Since we cannot directly access internal signals, we use functional
    // checks based on known AES MixColumns behavior.

    // Task to check byte extraction by verifying that the DUT outputs
    // match expected values computed from the extracted bytes.
    // We use the fact that mix_out_enc and mix_out_dec are deterministic
    // functions of the extracted bytes. We compute expected outputs
    // using the same algorithm as the DUT specification.

    // GF(2^8) multiplication by 2
    function automatic [7:0] aes_mult_02(input [7:0] b);
        reg [7:0] shifted;
        shifted = b << 1;
        if (b[7])
            aes_mult_02 = shifted ^ 8'h1b;
        else
            aes_mult_02 = shifted;
    endfunction

    // GF(2^8) multiplication by 4
    function automatic [7:0] aes_mult_04(input [7:0] b);
        aes_mult_04 = aes_mult_02(aes_mult_02(b));
    endfunction

    // Compute expected mix_out_enc from four bytes
    function automatic [31:0] expected_enc(input [7:0] c0, c1, c2, c3);
        reg [7:0] sum_p0, sum_p1, sum_p2, sum_p3;
        reg [7:0] r0, r1, r2, r3;
        begin
            sum_p0 = c1 ^ c2 ^ c3;
            sum_p1 = c0 ^ c2 ^ c3;
            sum_p2 = c0 ^ c1 ^ c3;
            sum_p3 = c0 ^ c1 ^ c2;

            r0 = aes_mult_02(c0) ^ sum_p0;
            r1 = aes_mult_02(c1) ^ sum_p1;
            r2 = aes_mult_02(c2) ^ sum_p2;
            r3 = aes_mult_02(c3) ^ sum_p3;

            expected_enc = {r3, r2, r1, r0};
        end
    endfunction

    // Compute expected mix_out_dec from four bytes
    function automatic [31:0] expected_dec(input [7:0] c0, c1, c2, c3);
        reg [7:0] y0, y1, y2;
        reg [7:0] r0, r1, r2, r3;
        reg [31:0] enc;
        begin
            // First compute encryption output
            enc = expected_enc(c0, c1, c2, c3);

            // Extract bytes from encryption output
            r0 = enc[7:0];
            r1 = enc[15:8];
            r2 = enc[23:16];
            r3 = enc[31:24];

            // Compute y values for decryption
            y0 = aes_mult_04(r0 ^ r2);
            y1 = aes_mult_04(r1 ^ r3);
            y2 = aes_mult_02(y0 ^ y1);

            // Final decryption output
            expected_dec = {
                r3 ^ y2,
                r2 ^ y2,
                r1 ^ y2,
                r0 ^ y2
            };
        end
    endfunction

    // Task to apply input and check both outputs
    task automatic check_byte_extraction(
        input [31:0] in,
        input [7:0]  exp_c0,
        input [7:0]  exp_c1,
        input [7:0]  exp_c2,
        input [7:0]  exp_c3
    );
        reg [31:0] exp_enc, exp_dec;
        reg [31:0] actual_enc, actual_dec;
        begin
            mix_in = in;
            #1; // Allow combinational propagation

            actual_enc = mix_out_enc;
            actual_dec = mix_out_dec;

            exp_enc = expected_enc(exp_c0, exp_c1, exp_c2, exp_c3);
            exp_dec = expected_dec(exp_c0, exp_c1, exp_c2, exp_c3);

            if (actual_enc !== exp_enc) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] mix_out_enc mismatch. Input=0x%08h, Expected=0x%08h, Got=0x%08h",
                       in, exp_enc, actual_enc);
            end

            if (actual_dec !== exp_dec) begin
                $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] mix_out_dec mismatch. Input=0x%08h, Expected=0x%08h, Got=0x%08h",
                       in, exp_dec, actual_dec);
            end
        end
    endtask

    // Test scenarios
    initial begin
        // Scenario: byte0_distinct
        // col[0] is unique, other bytes are zero
        check_byte_extraction(32'h000000AB, 8'hAB, 8'h00, 8'h00, 8'h00);

        // Scenario: byte3_distinct
        // col[3] is unique, other bytes are zero
        check_byte_extraction(32'hCD000000, 8'h00, 8'h00, 8'h00, 8'hCD);

        // Scenario: all_bytes_distinct
        // All four bytes are distinct non-zero values
        check_byte_extraction(32'h44332211, 8'h11, 8'h22, 8'h33, 8'h44);

        // Additional corner cases to ensure byte extraction correctness
        // All bytes zero
        check_byte_extraction(32'h00000000, 8'h00, 8'h00, 8'h00, 8'h00);

        // All bytes maximum
        check_byte_extraction(32'hFFFFFFFF, 8'hFF, 8'hFF, 8'hFF, 8'hFF);

        // Alternating pattern to catch bit-slice errors
        check_byte_extraction(32'hAA55AA55, 8'h55, 8'hAA, 8'h55, 8'hAA);

        // Single bit set in each byte position to verify bit mapping
        check_byte_extraction(32'h80402010, 8'h10, 8'h20, 8'h40, 8'h80);

        $display("PASS: [REQ_BYTE_EXTRACTION]");
        $finish;
    end

endmodule
