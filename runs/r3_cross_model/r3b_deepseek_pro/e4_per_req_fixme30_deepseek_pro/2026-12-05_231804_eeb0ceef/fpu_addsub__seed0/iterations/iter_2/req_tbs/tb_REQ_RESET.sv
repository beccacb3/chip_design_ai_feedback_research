module tb_REQ_RESET;

    // DUT signals
    logic        clk;
    logic        rst;
    logic        enable;
    logic        fpu_op;
    logic [1:0]  rmode;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [63:0] out;
    logic        ready;

    // DUT instantiation
    fpu_addsub dut (
        .clk    (clk),
        .rst    (rst),
        .enable (enable),
        .fpu_op (fpu_op),
        .rmode  (rmode),
        .opa    (opa),
        .opb    (opb),
        .out    (out),
        .ready  (ready)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Task to check that outputs are in reset state (zero)
    task automatic check_reset_outputs();
        if (out !== 64'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] out is %h, expected 64'h0 during reset", out);
        end
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] ready is %b, expected 1'b0 during reset", ready);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs to known values before driving
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;

        // Wait a few clock cycles with inputs stable before first reset
        repeat(3) @(posedge clk);

        // ------------------------------------------------------------
        // Scenario 1: reset_asserted
        // Assert reset and verify outputs go to zero while reset is held
        // ------------------------------------------------------------
        @(negedge clk);
        rst = 1'b1;
        // Wait several cycles with reset asserted to allow internal state to settle
        repeat(5) @(posedge clk);
        check_reset_outputs();

        // Release reset
        @(negedge clk);
        rst = 1'b0;
        // Wait for reset release to propagate
        repeat(3) @(posedge clk);

        // ------------------------------------------------------------
        // Scenario 2: reset_with_enable
        // Start an operation, let it propagate into the pipeline, then
        // assert reset mid-operation and verify outputs return to zero
        // ------------------------------------------------------------
        @(negedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0;  // addition
        rmode  <= 2'b00; // round to nearest even
        opa    <= 64'h3FF0000000000000; // 1.0
        opb    <= 64'h4000000000000000; // 2.0

        // Hold enable high for one full posedge so DUT samples it
        @(posedge clk);
        // Now the operation is latched into the pipeline stage 1
        // Deassert enable on the next negedge
        @(negedge clk);
        enable <= 1'b0;

        // Let the operation advance further into the pipeline (one more cycle)
        @(posedge clk);

        // Assert reset while the pipeline is actively processing
        @(negedge clk);
        rst = 1'b1;
        // Hold reset for several cycles to flush the pipeline
        repeat(5) @(posedge clk);
        check_reset_outputs();

        // Release reset
        @(negedge clk);
        rst = 1'b0;
        repeat(3) @(posedge clk);

        // ------------------------------------------------------------
        // Scenario 3: reset_without_enable
        // With enable low and no operation pending, assert reset and
        // verify outputs go to zero
        // ------------------------------------------------------------
        @(negedge clk);
        rst = 1'b1;
        repeat(5) @(posedge clk);
        check_reset_outputs();

        // Release reset
        @(negedge clk);
        rst = 1'b0;
        repeat(3) @(posedge clk);

        // All scenarios passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
