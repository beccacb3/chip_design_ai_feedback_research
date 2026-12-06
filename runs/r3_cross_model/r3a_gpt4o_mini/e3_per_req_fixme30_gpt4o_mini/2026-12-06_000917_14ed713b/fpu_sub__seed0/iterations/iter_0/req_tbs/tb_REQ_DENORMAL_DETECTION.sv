module tb_REQ_DENORMAL_DETECTION;

    // Parameters
    localparam CLK_PERIOD = 10;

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
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        enable = 0;
        opa = 64'b0;
        opb = 64'b0;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        rst = 0;
        #(CLK_PERIOD);

        // Test cases
        test_small_operand_denormal();
        test_large_operand_denormal();
        test_large_norm_small_denorm_case();
        test_small_operand_nonzero_by_exponent();
        test_small_operand_nonzero_by_mantissa();
        test_small_operand_zero();

        $display("PASS: [REQ_DENORMAL_DETECTION]");
        $finish;
    end

    // Task to test small operand denormal
    task test_small_operand_denormal();
        // Small operand denormalized (exponent = 0, non-zero mantissa)
        opa = 64'b0_00000000_0000000000000000000000000000000000000000000000000001; // Denormalized
        opb = 64'b0_10000001_0000000000000000000000000000000000000000000000000000; // Normalized
        enable = 1;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        check_denormal_conditions(1, 0, 0);
    endtask

    // Task to test large operand denormal
    task test_large_operand_denormal();
        // Large operand denormalized (exponent = 0, non-zero mantissa)
        opa = 64'b0_10000001_0000000000000000000000000000000000000000000000000000; // Normalized
        opb = 64'b0_00000000_0000000000000000000000000000000000000000000000000001; // Denormalized
        enable = 1;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        check_denormal_conditions(0, 1, 0);
    endtask

    // Task to test large normalized and small denormalized case
    task test_large_norm_small_denorm_case();
        opa = 64'b0_10000001_0000000000000000000000000000000000000000000000000000; // Normalized
        opb = 64'b0_00000000_0000000000000000000000000000000000000000000000000001; // Denormalized
        enable = 1;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        check_denormal_conditions(0, 1, 1);
    endtask

    // Task to test small operand non-zero by exponent
    task test_small_operand_nonzero_by_exponent();
        opa = 64'b0_00000001_0000000000000000000000000000000000000000000000000000; // Non-zero by exponent
        opb = 64'b0_00000000_0000000000000000000000000000000000000000000000000000; // Zero
        enable = 1;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        check_denormal_conditions(0, 0, 0);
    endtask

    // Task to test small operand non-zero by mantissa
    task test_small_operand_nonzero_by_mantissa();
        opa = 64'b0_00000000_0000000000000000000000000000000000000000000000000001; // Non-zero by mantissa
        opb = 64'b0_00000000_0000000000000000000000000000000000000000000000000000; // Zero
        enable = 1;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        check_denormal_conditions(0, 0, 0);
    endtask

    // Task to test small operand zero
    task test_small_operand_zero();
        opa = 64'b0_00000000_0000000000000000000000000000000000000000000000000000; // Zero
        opb = 64'b0_10000001_0000000000000000000000000000000000000000000000000000; // Normalized
        enable = 1;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        check_denormal_conditions(0, 0, 0);
    endtask

    // Check denormal conditions
    task check_denormal_conditions(input int small_is_denorm, input int large_is_denorm, input int large_norm_small_denorm);
        if (small_is_denorm !== (exponent_2 == 0 && diff_2[54:0] != 0)) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal check failed");
        end
        if (large_is_denorm !== (exponent_2 == 0 && diff_2[54:0] != 0)) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal check failed");
        end
        if (large_norm_small_denorm !== (exponent_2 != 0 && diff_2[54:0] == 0)) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case check failed");
        end
    endtask

endmodule
