module tb_REQ_RESET;

    // DUT interface signals
    logic        clk;
    logic        rst;
    logic        enable;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [2:0]  fpu_op;
    logic        sign;
    logic [55:0] diff_2;
    logic [10:0] exponent_2;

    // DUT instantiation
    fpu_sub dut (
        .clk        (clk),
        .rst        (rst),
        .enable     (enable),
        .opa        (opa),
        .opb        (opb),
        .fpu_op     (fpu_op),
        .sign       (sign),
        .diff_2     (diff_2),
        .exponent_2 (exponent_2)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Task to check all outputs are zero
    task automatic check_outputs_zero;
        input [8*20-1:0] context;
        begin
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] sign not zero %0s. Got %b", context, sign);
            end
            if (diff_2 !== 56'd0) begin
                $fatal(1, "FAIL: [REQ_RESET] diff_2 not zero %0s. Got %h", context, diff_2);
            end
            if (exponent_2 !== 11'd0) begin
                $fatal(1, "FAIL: [REQ_RESET] exponent_2 not zero %0s. Got %h", context, exponent_2);
            end
        end
    endtask

    // Task: Scenario 1 - reset_asserted
    task automatic check_reset;
        begin
            // Drive rst before the clock edge so DUT samples it
            rst = 1'b1;
            @(posedge clk);  // DUT samples rst=1, outputs go to 0
            check_outputs_zero("after reset assertion");

            // Deassert reset
            rst = 1'b0;
            @(posedge clk);  // DUT samples rst=0, outputs should remain 0 (no enable)
            check_outputs_zero("after reset deassertion (enable low)");
        end
    endtask

    // Task: Scenario 2 - reset_asserted_with_enable
    task automatic check_reset_with_enable;
        begin
            // Set enable high and provide non-zero inputs
            enable = 1'b1;
            opa    = 64'h3FF0000000000000; // 1.0
            opb    = 64'h4000000000000000; // 2.0
            fpu_op = 3'b001;
            @(posedge clk);  // DUT may process inputs with enable=1

            // Assert reset while enable is high
            rst = 1'b1;
            @(posedge clk);  // DUT samples rst=1, outputs must go to 0
            check_outputs_zero("when reset asserted with enable high");

            // Deassert reset, keep enable high
            rst = 1'b0;
            @(posedge clk);  // DUT samples rst=0, outputs should still be 0 at this edge
            check_outputs_zero("after reset deassertion with enable high");

            // Clean up: disable enable
            enable = 1'b0;
            opa    = 64'd0;
            opb    = 64'd0;
            fpu_op = 3'd0;
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        opa    = 64'd0;
        opb    = 64'd0;
        fpu_op = 3'd0;

        // Apply initial reset to clear any power-up X states
        rst = 1'b1;
        repeat(2) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);

        // Scenario 1: reset_asserted
        $display("Running test: reset_asserted");
        check_reset();

        // Scenario 2: reset_asserted_with_enable
        $display("Running test: reset_asserted_with_enable");
        check_reset_with_enable();

        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
