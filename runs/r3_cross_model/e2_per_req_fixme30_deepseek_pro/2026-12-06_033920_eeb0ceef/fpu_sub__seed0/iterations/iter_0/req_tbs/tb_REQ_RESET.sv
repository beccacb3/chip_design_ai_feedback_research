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

    // Task to apply reset and check outputs
    task automatic check_reset();
        // Assert reset
        rst = 1'b1;
        @(posedge clk);
        // Check outputs immediately after reset assertion
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] sign not zero after reset. Got %b", sign);
        end
        if (diff_2 !== 56'd0) begin
            $fatal(1, "FAIL: [REQ_RESET] diff_2 not zero after reset. Got %h", diff_2);
        end
        if (exponent_2 !== 11'd0) begin
            $fatal(1, "FAIL: [REQ_RESET] exponent_2 not zero after reset. Got %h", exponent_2);
        end
        // Deassert reset
        rst = 1'b0;
        @(posedge clk);
        // Check outputs remain zero after reset deassertion (no enable)
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] sign not zero after reset deassertion. Got %b", sign);
        end
        if (diff_2 !== 56'd0) begin
            $fatal(1, "FAIL: [REQ_RESET] diff_2 not zero after reset deassertion. Got %h", diff_2);
        end
        if (exponent_2 !== 11'd0) begin
            $fatal(1, "FAIL: [REQ_RESET] exponent_2 not zero after reset deassertion. Got %h", exponent_2);
        end
    endtask

    // Task to apply reset with enable active and check outputs
    task automatic check_reset_with_enable();
        // Set enable high
        enable = 1'b1;
        // Provide some non-zero inputs
        opa    = 64'h3FF0000000000000; // 1.0
        opb    = 64'h4000000000000000; // 2.0
        fpu_op = 3'b001;
        @(posedge clk);
        // Assert reset while enable is high
        rst = 1'b1;
        @(posedge clk);
        // Check outputs are zero despite enable being high
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] sign not zero when reset asserted with enable high. Got %b", sign);
        end
        if (diff_2 !== 56'd0) begin
            $fatal(1, "FAIL: [REQ_RESET] diff_2 not zero when reset asserted with enable high. Got %h", diff_2);
        end
        if (exponent_2 !== 11'd0) begin
            $fatal(1, "FAIL: [REQ_RESET] exponent_2 not zero when reset asserted with enable high. Got %h", exponent_2);
        end
        // Deassert reset, keep enable high
        rst = 1'b0;
        @(posedge clk);
        // After reset deassertion, outputs should still be zero until next clock edge with enable
        // (The DUT may update on the next posedge after reset deassertion if enable is high)
        // We check that reset cleared the state, so outputs are zero immediately after reset deassertion
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] sign not zero after reset deassertion with enable high. Got %b", sign);
        end
        if (diff_2 !== 56'd0) begin
            $fatal(1, "FAIL: [REQ_RESET] diff_2 not zero after reset deassertion with enable high. Got %h", diff_2);
        end
        if (exponent_2 !== 11'd0) begin
            $fatal(1, "FAIL: [REQ_RESET] exponent_2 not zero after reset deassertion with enable high. Got %h", exponent_2);
        end
        // Disable enable for next tests
        enable = 1'b0;
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        opa    = 64'd0;
        opb    = 64'd0;
        fpu_op = 3'd0;

        // Wait a few cycles for initialization
        repeat(2) @(posedge clk);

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
