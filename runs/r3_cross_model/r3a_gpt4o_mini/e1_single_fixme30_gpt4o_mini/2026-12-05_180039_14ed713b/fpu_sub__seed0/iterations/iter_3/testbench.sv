module tb_fpu_sub;

    // Parameters
    localparam NUM_TESTS = 10;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg [63:0] opa;
    reg [63:0] opb;
    reg [2:0] fpu_op;
    wire sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;

    // Instantiate the DUT
    fpu_sub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .opa(opa),
        .opb(opb),
        .fpu_op(fpu_op),
        .sign(sign),
        .diff_2(diff_2),
        .exponent_2(exponent_2)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units period
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #10;
        rst = 0;
        #10;

        // Run tests
        run_tests();

        // If all tests pass
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to run all tests
    task run_tests;
        integer i;
        reg expected_sign;
        reg [10:0] expected_exponent;
        reg [55:0] expected_diff;

        // Test cases
        reg [63:0] test_cases[NUM_TESTS-1:0][1:0];
        reg [10:0] expected_exponents[NUM_TESTS-1:0];
        reg expected_signs[NUM_TESTS-1:0];
        reg [55:0] expected_diffs[NUM_TESTS-1:0];

        initial begin
            // Initialize test cases
            test_cases[0][0] = 64'h4000000000000000; // 2.0
            test_cases[0][1] = 64'h3FF0000000000000; // 1.0
            expected_signs[0] = 0; // Result should be positive
            expected_exponents[0] = 11'b10000000000; // Expected exponent for 1.0
            expected_diffs[0] = 56'h00000000000000; // Expected diff for 1.0

            test_cases[1][0] = 64'h3FF0000000000000; // 1.0
            test_cases[1][1] = 64'h4000000000000000; // 2.0
            expected_signs[1] = 1; // Result should be negative
            expected_exponents[1] = 11'b10000000000; // Expected exponent for 1.0
            expected_diffs[1] = 56'h80000000000000; // Expected diff for -1.0

            test_cases[2][0] = 64'h0000000000000000; // 0.0
            test_cases[2][1] = 64'h4000000000000000; // 2.0
            expected_signs[2] = 1; // Result should be negative
            expected_exponents[2] = 11'b10000000000; // Expected exponent for 2.0
            expected_diffs[2] = 56'h80000000000000; // Expected diff for -2.0

            test_cases[3][0] = 64'h4000000000000000; // 2.0
            test_cases[3][1] = 64'h0000000000000000; // 0.0
            expected_signs[3] = 0; // Result should be positive
            expected_exponents[3] = 11'b10000000000; // Expected exponent for 2.0
            expected_diffs[3] = 56'h40000000000000; // Expected diff for 2.0

            test_cases[4][0] = 64'h7FF0000000000000; // Inf
            test_cases[4][1] = 64'h4000000000000000; // 2.0
            expected_signs[4] = 0; // Result should be Inf
            expected_exponents[4] = 11'b11111111111; // Expected exponent for Inf
            expected_diffs[4] = 56'h7FF00000000000; // Expected diff for Inf

            test_cases[5][0] = 64'h4000000000000000; // 2.0
            test_cases[5][1] = 64'h7FF0000000000000; // Inf
            expected_signs[5] = 1; // Result should be -Inf
            expected_exponents[5] = 11'b11111111111; // Expected exponent for Inf
            expected_diffs[5] = 56'hFFF00000000000; // Expected diff for -Inf

            test_cases[6][0] = 64'h0000000000000001; // Denormalized number
            test_cases[6][1] = 64'h0000000000000002; // Denormalized number
            expected_signs[6] = 1; // Result should be negative
            expected_exponents[6] = 11'b00000000000; // Expected exponent for denormals
            expected_diffs[6] = 56'hFFFFFFFFFFFF; // Expected diff for denormals

            test_cases[7][0] = 64'h0000000000000002; // Denormalized number
            test_cases[7][1] = 64'h0000000000000001; // Denormalized number
            expected_signs[7] = 0; // Result should be positive
            expected_exponents[7] = 11'b00000000000; // Expected exponent for denormals
            expected_diffs[7] = 56'h000000000001; // Expected diff for denormals

            test_cases[8][0] = 64'h3FF0000000000000; // 1.0
            test_cases[8][1] = 64'h3FF0000000000000; // 1.0
            expected_signs[8] = 0; // Result should be 0
            expected_exponents[8] = 11'b00000000000; // Expected exponent for 0
            expected_diffs[8] = 56'h00000000000000; // Expected diff for 0

            test_cases[9][0] = 64'h3FF0000000000000; // 1.0
            test_cases[9][1] = 64'h3FE0000000000000; // 0.5
            expected_signs[9] = 0; // Result should be positive
            expected_exponents[9] = 11'b01111111111; // Expected exponent for 0.5
            expected_diffs[9] = 56'h00000000000000; // Expected diff for 0.5

            // Loop through test cases
            for (i = 0; i < NUM_TESTS; i++) begin
                opa = test_cases[i][0];
                opb = test_cases[i][1];
                fpu_op = 3'b000; // Assuming this is the operation code for subtraction
                enable = 1;

                // Wait for a clock cycle
                @(posedge clk);
                enable = 0;

                // Wait for the result to settle
                @(posedge clk);
                @(posedge clk); // Additional wait to ensure output is stable

                // Check results
                if (sign !== expected_signs[i]) begin
                    $fatal(1, "FAIL: Test %0d - Expected sign: %0b, Got: %0b", i, expected_signs[i], sign);
                end

                if (exponent_2 !== expected_exponents[i]) begin
                    $fatal(1, "FAIL: Test %0d - Expected exponent: %0d, Got: %0d", i, expected_exponents[i], exponent_2);
                end

                if (diff_2 !== expected_diffs[i]) begin
                    $fatal(1, "FAIL: Test %0d - Expected diff: %h, Got: %h", i, expected_diffs[i], diff_2);
                end
            end
        end
    endtask

endmodule
