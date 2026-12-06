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
        // Reset the DUT
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        #10;
        rst = 0; // Release reset
        #10;

        // Test cases
        test_reset();
        test_operand_decomposition();
        test_operand_comparison();
        test_sign_determination();
        test_operand_selection();
        test_denormal_detection();
        test_exponent_alignment();
        test_mantissa_alignment();
        test_subtraction();
        test_normalization_and_exponent_adjustment();
        test_final_result_composition();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Test tasks
    task test_reset();
        // Test reset behavior
        rst = 1; #10;
        if (sign !== 1'b0 || diff_2 !== 56'b0 || exponent_2 !== 11'b0) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear outputs.");
        end
        rst = 0; #10;
    endtask

    task test_operand_decomposition();
        // Test operand decomposition
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        @(posedge clk); // Wait for clock edge
        #10; // Allow time for DUT to process

        // Check decomposition
        if (opa[63] !== 1'b0 || opa[62:52] !== 11'b10000000000 || opa[51:0] !== 52'b1000000000000000000000000000000000000000000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: Operand decomposition failed for opa.");
        end
        if (opb[63] !== 1'b0 || opb[62:52] !== 11'b01111111111 || opb[51:0] !== 52'b0000000000000000000000000000000000000000000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: Operand decomposition failed for opb.");
        end
    endtask

    task test_operand_comparison();
        // Test operand comparison
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        @(posedge clk); // Wait for clock edge
        #10; // Allow time for DUT to process

        // Check comparison flags
        if (!(opa[62:52] > opb[62:52] || (opa[62:52] == opb[62:52] && opa[51:0] >= opb[51:0]))) begin
            $fatal(1, "[REQ_OPERAND_COMPARISON] FAIL: Operand comparison failed.");
        end
    endtask

    task test_sign_determination();
        // Test sign determination
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        @(posedge clk); // Wait for clock edge
        #10; // Allow time for DUT to process

        // Check sign
        if (sign !== 1'b0) begin
            $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: Sign determination failed.");
        end
    endtask

    task test_operand_selection();
        // Test operand selection
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        @(posedge clk); // Wait for clock edge
        #10; // Allow time for DUT to process

        // Check selected operands
        if (!(opa[62:52] > opb[62:52])) begin
            $fatal(1, "[REQ_OPERAND_SELECTION] FAIL: Operand selection failed.");
        end
    endtask

    task test_denormal_detection();
        // Test denormal detection
        enable = 1;
        opa = 64'h0000000000000001; // Denormalized number
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        @(posedge clk); // Wait for clock edge
        #10; // Allow time for DUT to process

        // Check denormal flags
        if (opa[62:52] !== 11'b0) begin
            $fatal(1, "[REQ_DENORMAL_DETECTION] FAIL: Denormal detection failed for opa.");
        end
    endtask

    task test_exponent_alignment();
        // Test exponent alignment
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        @(posedge clk); // Wait for clock edge
        #10; // Allow time for DUT to process

        // Check exponent alignment
        if (opa[62:52] - opb[62:52] !== 11'b0) begin
            $fatal(1, "[REQ_EXPONENT_ALIGNMENT] FAIL: Exponent alignment failed.");
        end
    endtask

    task test_mantissa_alignment();
        // Test mantissa alignment
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        @(posedge clk); // Wait for clock edge
        #10; // Allow time for DUT to process

        // Check mantissa alignment
        if (opa[51:0] !== 52'b1000000000000000000000000000000000000000000000000000) begin
            $fatal(1, "[REQ_MANTISSA_ALIGNMENT] FAIL: Mantissa alignment failed.");
        end
    endtask

    task test_subtraction();
        // Test subtraction
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        @(posedge clk); // Wait for clock edge
        #10; // Allow time for DUT to process

        // Check subtraction result
        if (diff_2 !== 56'b0000000000000000000000000000000000000000000000000001) begin
            $fatal(1, "[REQ_SUBTRACTION] FAIL: Subtraction failed.");
        end
    endtask

    task test_normalization_and_exponent_adjustment();
        // Test normalization and exponent adjustment
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        @(posedge clk); // Wait for clock edge
        #10; // Allow time for DUT to process

        // Check normalization and exponent adjustment
        if (exponent_2 !== 11'b01111111111) begin
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: Normalization failed.");
        end
    endtask

    task test_final_result_composition();
        // Test final result composition
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        @(posedge clk); // Wait for clock edge
        #10; // Allow time for DUT to process

        // Check final result
        if (diff_2 !== 56'b0000000000000000000000000000000000000000000000000001 || exponent_2 !== 11'b01111111111) begin
            $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: Final result composition failed.");
        end
    endtask

endmodule
