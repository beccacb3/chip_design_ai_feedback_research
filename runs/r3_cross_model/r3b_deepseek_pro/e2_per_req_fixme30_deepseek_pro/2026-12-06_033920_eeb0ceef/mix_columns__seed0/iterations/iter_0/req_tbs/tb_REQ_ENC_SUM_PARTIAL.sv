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
        reg [7:0] actual;
        reg [7:0] col_j;
        reg [7:0] mult_02_col_j;
        reg [7:0] sum_p_j;
        reg [7:0] other_cols [0:2];
        integer k;
    begin
        mix_in = test_input;
        #10; // Allow combinational logic to settle

        for (j = 0; j < 4; j = j + 1) begin
            // Extract col[j]
            col_j = mix_in[(j*8)+:8];

            // Compute mult_02(col[j])
            mult_02_col_j = (col_j[7] == 1'b1) ? 
                            ((col_j << 1) ^ 8'h1b) : 
                            (col_j << 1);

            // Extract the three other columns
            k = 0;
            if (j != 0) begin other_cols[k] = mix_in[7:0];   k = k + 1; end
            if (j != 1) begin other_cols[k] = mix_in[15:8];  k = k + 1; end
            if (j != 2) begin other_cols[k] = mix_in[23:16]; k = k + 1; end
            if (j != 3) begin other_cols[k] = mix_in[31:24]; k = k + 1; end

            // Compute sum_p[j] = XOR of the three other columns
            sum_p_j = other_cols[0] ^ other_cols[1] ^ other_cols[2];

            // Expected mix_out_enc byte j = mult_02(col[j]) ^ sum_p[j]
            expected = mult_02_col_j ^ sum_p_j;
            actual = mix_out_enc[(j*8)+:8];

            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] %s: mix_out_enc byte %0d mismatch. Expected 0x%02h, got 0x%02h. Input=0x%08h, sum_p[%0d]=0x%02h",
                       test_name, j, expected, actual, test_input, j, sum_p_j);
            end
        end
    end
    endtask

    // Test procedure
    initial begin
        // Test 1: sum_p0_nonzero
        // col[0]=0x00, col[1]=0x01, col[2]=0x02, col[3]=0x03
        // sum_p[0] = 0x01 ^ 0x02 ^ 0x03 = 0x00? No, 0x01^0x02=0x03, 0x03^0x03=0x00
        // Let's make sum_p[0] nonzero: col[0]=0x00, col[1]=0x01, col[2]=0x02, col[3]=0x04
        // sum_p[0] = 0x01 ^ 0x02 ^ 0x04 = 0x07
        check_sum_p(32'h04020100, "sum_p0_nonzero");

        // Test 2: sum_p0_zero
        // col[0]=0x00, col[1]=0x01, col[2]=0x02, col[3]=0x03
        // sum_p[0] = 0x01 ^ 0x02 ^ 0x03 = 0x00
        check_sum_p(32'h03020100, "sum_p0_zero");

        // Test 3: sum_p3_nonzero
        // col[0]=0x01, col[1]=0x02, col[2]=0x04, col[3]=0x00
        // sum_p[3] = 0x01 ^ 0x02 ^ 0x04 = 0x07
        check_sum_p(32'h00040201, "sum_p3_nonzero");

        // Test 4: sum_p3_zero
        // col[0]=0x01, col[1]=0x02, col[2]=0x03, col[3]=0x00
        // sum_p[3] = 0x01 ^ 0x02 ^ 0x03 = 0x00
        check_sum_p(32'h00030201, "sum_p3_zero");

        // Additional corner cases for complete coverage
        // All zeros
        check_sum_p(32'h00000000, "all_zeros");

        // All ones
        check_sum_p(32'hFFFFFFFF, "all_ones");

        // Random pattern
        check_sum_p(32'hA5C3F01E, "random_pattern");

        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        $finish;
    end

endmodule
