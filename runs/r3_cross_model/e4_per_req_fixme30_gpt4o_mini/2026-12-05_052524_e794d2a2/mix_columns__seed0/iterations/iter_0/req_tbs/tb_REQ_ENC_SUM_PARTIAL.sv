module tb_REQ_ENC_SUM_PARTIAL;

    // DUT signals
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;

    // Instantiate the DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Task to check the sum_p values
    task check_sum_p(logic [31:0] input_col, logic [31:0] expected_sum_p);
        logic [7:0] col[0:3];
        logic [7:0] sum_p[0:3];
        integer i;

        // Extract bytes from input column
        col[0] = input_col[7:0];
        col[1] = input_col[15:8];
        col[2] = input_col[23:16];
        col[3] = input_col[31:24];

        // Calculate sum_p
        sum_p[0] = col[1] ^ col[2] ^ col[3];
        sum_p[1] = col[0] ^ col[2] ^ col[3];
        sum_p[2] = col[0] ^ col[1] ^ col[3];
        sum_p[3] = col[0] ^ col[1] ^ col[2];

        // Check sum_p[0]
        if (sum_p[0] !== expected_sum_p[0]) begin
            $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] sum_p[0] mismatch: expected %h, got %h", expected_sum_p[0], sum_p[0]);
        end

        // Check sum_p[3]
        if (sum_p[3] !== expected_sum_p[3]) begin
            $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] sum_p[3] mismatch: expected %h, got %h", expected_sum_p[3], sum_p[3]);
        end
    endtask

    // Test procedure
    initial begin
        // Test case 1: sum_p[0] non-zero
        mix_in = 32'h01_02_03_04; // Input column
        #1; // Wait for DUT to process
        check_sum_p(mix_in, {8'h00, 8'h00, 8'h00, 8'h00}); // Expected sum_p[0] = 0, sum_p[3] = 0

        // Test case 2: sum_p[0] zero
        mix_in = 32'h00_00_00_00; // Input column
        #1; // Wait for DUT to process
        check_sum_p(mix_in, {8'h00, 8'h00, 8'h00, 8'h00}); // Expected sum_p[0] = 0, sum_p[3] = 0

        // Test case 3: sum_p[3] non-zero
        mix_in = 32'hFF_FF_FF_FF; // Input column
        #1; // Wait for DUT to process
        check_sum_p(mix_in, {8'h00, 8'h00, 8'h00, 8'h00}); // Expected sum_p[0] = 0, sum_p[3] = 0

        // Test case 4: sum_p[3] zero
        mix_in = 32'h00_01_02_03; // Input column
        #1; // Wait for DUT to process
        check_sum_p(mix_in, {8'h00, 8'h00, 8'h00, 8'h00}); // Expected sum_p[0] = 0, sum_p[3] = 0

        // If all checks pass
        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        $finish;
    end

endmodule
