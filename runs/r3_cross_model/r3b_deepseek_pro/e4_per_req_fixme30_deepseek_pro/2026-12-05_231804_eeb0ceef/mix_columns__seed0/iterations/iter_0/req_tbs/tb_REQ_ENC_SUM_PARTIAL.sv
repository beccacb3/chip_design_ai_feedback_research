module tb_REQ_ENC_SUM_PARTIAL;

    // DUT interface
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;
    reg  [31:0] mix_in;

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Internal signals for verification
    wire [7:0] col [0:3];
    assign col[0] = mix_in[7:0];
    assign col[1] = mix_in[15:8];
    assign col[2] = mix_in[23:16];
    assign col[3] = mix_in[31:24];

    // Expected sum_p values
    wire [7:0] expected_sum_p [0:3];
    assign expected_sum_p[0] = col[1] ^ col[2] ^ col[3];
    assign expected_sum_p[1] = col[0] ^ col[2] ^ col[3];
    assign expected_sum_p[2] = col[0] ^ col[1] ^ col[3];
    assign expected_sum_p[3] = col[0] ^ col[1] ^ col[2];

    // Task to check sum_p for a specific byte position
    task automatic check_sum_p;
        input [31:0] test_input;
        input string  test_name;
        integer j;
        reg [7:0] expected;
        reg [7:0] actual_col;
        reg [7:0] actual_sum_p;
        reg [7:0] mult_02_val;
        reg [7:0] other_cols [0:2];
        integer k;
    begin
        mix_in = test_input;
        #10; // Allow combinational logic to settle

        for (j = 0; j < 4; j = j + 1) begin
            // Extract actual output byte
            case (j)
                0: actual_col = mix_out_enc[7:0];
                1: actual_col = mix_out_enc[15:8];
                2: actual_col = mix_out_enc[23:16];
                3: actual_col = mix_out_enc[31:24];
            endcase

            // Compute expected sum_p[j]
            expected = expected_sum_p[j];

            // To verify sum_p[j] is used correctly, we need to check that
            // mix_out_enc byte j = aes_mult_02(col[j]) ^ sum_p[j]
            // We can compute aes_mult_02(col[j]) independently
            mult_02_val = aes_mult_02(col[j]);

            // The actual sum_p[j] used in DUT can be derived:
            // sum_p[j] = mix_out_enc byte j ^ aes_mult_02(col[j])
            actual_sum_p = actual_col ^ mult_02_val;

            // Check that actual_sum_p matches expected_sum_p[j]
            if (actual_sum_p !== expected) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] %s: sum_p[%0d] mismatch. Expected 0x%02h, Got 0x%02h (input=0x%08h, col[%0d]=0x%02h, mult_02=0x%02h, enc_byte=0x%02h)",
                       test_name, j, expected, actual_sum_p, test_input, j, col[j], mult_02_val, actual_col);
            end
        end
    end
    endtask

    // AES multiplication by 2 in GF(2^8)
    function automatic [7:0] aes_mult_02;
        input [7:0] byte_in;
    begin
        aes_mult_02 = (byte_in[7] == 1'b1) ? ((byte_in << 1) ^ 8'h1b) : (byte_in << 1);
    end
    endfunction

    // Test scenarios
    initial begin
        // Scenario: sum_p0_nonzero
        // Choose col[1], col[2], col[3] such that their XOR is non-zero
        // col[0] can be anything
        check_sum_p(32'hFF_00_00_00, "sum_p0_nonzero"); // col[0]=0x00, col[1]=0x00, col[2]=0x00, col[3]=0xFF => sum_p[0]=0xFF
        check_sum_p(32'hAA_55_33_0F, "sum_p0_nonzero_2"); // col[0]=0x0F, col[1]=0x33, col[2]=0x55, col[3]=0xAA => sum_p[0]=0x33^0x55^0xAA=0x6C

        // Scenario: sum_p0_zero
        // Choose col[1], col[2], col[3] such that their XOR is zero
        // e.g., col[1]=0x12, col[2]=0x34, col[3]=0x12^0x34=0x26
        check_sum_p(32'h26_34_12_00, "sum_p0_zero"); // col[0]=0x00, col[1]=0x12, col[2]=0x34, col[3]=0x26 => sum_p[0]=0x12^0x34^0x26=0x00
        check_sum_p(32'h00_00_00_00, "sum_p0_zero_all_zero"); // All zeros => sum_p[0]=0

        // Scenario: sum_p3_nonzero
        // Choose col[0], col[1], col[2] such that their XOR is non-zero
        check_sum_p(32'h00_FF_00_00, "sum_p3_nonzero"); // col[0]=0x00, col[1]=0x00, col[2]=0xFF, col[3]=0x00 => sum_p[3]=0x00^0x00^0xFF=0xFF
        check_sum_p(32'h0F_33_55_AA, "sum_p3_nonzero_2"); // col[0]=0xAA, col[1]=0x55, col[2]=0x33, col[3]=0x0F => sum_p[3]=0xAA^0x55^0x33=0x6C

        // Scenario: sum_p3_zero
        // Choose col[0], col[1], col[2] such that their XOR is zero
        check_sum_p(32'h26_34_12_00, "sum_p3_zero"); // col[0]=0x00, col[1]=0x12, col[2]=0x34, col[3]=0x26 => sum_p[3]=0x00^0x12^0x34=0x26? Wait, need sum_p[3]=0
        // Let's compute: sum_p[3] = col[0] ^ col[1] ^ col[2]
        // For sum_p[3]=0: col[0] ^ col[1] ^ col[2] = 0 => col[2] = col[0] ^ col[1]
        check_sum_p(32'h00_56_56_00, "sum_p3_zero"); // col[0]=0x00, col[1]=0x56, col[2]=0x56, col[3]=0x00 => sum_p[3]=0x00^0x56^0x56=0x00
        check_sum_p(32'h00_00_00_00, "sum_p3_zero_all_zero"); // All zeros => sum_p[3]=0

        // Additional corner cases: test all sum_p positions with various patterns
        // Test with maximum values
        check_sum_p(32'hFF_FF_FF_FF, "all_ones"); // sum_p[j] = 0xFF ^ 0xFF ^ 0xFF = 0xFF for all j
        // Test with alternating pattern
        check_sum_p(32'hF0_0F_F0_0F, "alternating"); // col[0]=0x0F, col[1]=0xF0, col[2]=0x0F, col[3]=0xF0
        // sum_p[0] = 0xF0^0x0F^0xF0 = 0x0F
        // sum_p[1] = 0x0F^0x0F^0xF0 = 0xF0
        // sum_p[2] = 0x0F^0xF0^0xF0 = 0x0F
        // sum_p[3] = 0x0F^0xF0^0x0F = 0xF0

        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        $finish;
    end

endmodule
