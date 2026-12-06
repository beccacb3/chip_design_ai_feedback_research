module tb_REQ_PIPELINE_CONTROL;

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

    // Internal expected state tracking
    // The specification says the pipeline advances when enable is asserted,
    // and ready is asserted when the pipeline completes processing after
    // the count reaches the appropriate value.
    // From the internal signal description, there is a 'count' register
    // that manages pipeline stages and controls the ready signal timing.
    // We need to determine the pipeline depth. The internal signals include
    // fpu_op_1, fpu_op_2, fpu_op_3, fpu_op_final, and rm_1 to rm_16.
    // The presence of rm_1 through rm_16 suggests a pipeline depth of 16 stages.
    // However, the ready signal is controlled by count and count_ready.
    // We'll assume a pipeline depth of 16 based on the rm_* signals.
    // The ready should assert after 16 cycles of enable being high.
    // We'll verify this behavior.

    // Test control
    initial begin
        // Initialize signals
        clk    = 0;
        rst    = 1;
        enable = 0;
        fpu_op = 0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;

        // Apply reset
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        // ------------------------------------------------------------
        // Test 1: pipeline_disabled
        // When enable is deasserted, the pipeline should not advance.
        // ready should remain low (or deasserted).
        // ------------------------------------------------------------
        $display("Test 1: pipeline_disabled");
        enable = 0;
        // Wait a few cycles and check ready is not asserted
        repeat(20) @(posedge clk);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_disabled: ready asserted when enable is low.");
        end
        $display("PASS: pipeline_disabled");

        // ------------------------------------------------------------
        // Test 2: pipeline_advance
        // Assert enable and verify that the pipeline advances.
        // We can't directly observe count, but we can observe ready
        // after the expected number of cycles.
        // We'll also check that ready is not asserted prematurely.
        // ------------------------------------------------------------
        $display("Test 2: pipeline_advance");
        // Reset to clear pipeline
        rst = 1;
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        enable = 1;
        // Check that ready is not asserted in the first few cycles
        // (pipeline depth is assumed to be 16 based on rm_1..rm_16)
        // We'll check at cycle 15 (just before expected ready)
        repeat(15) @(posedge clk);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance: ready asserted too early (cycle 15).");
        end
        // Next cycle should assert ready
        @(posedge clk);
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance: ready not asserted at expected cycle (16).");
        end
        $display("PASS: pipeline_advance");

        // ------------------------------------------------------------
        // Test 3: pipeline_complete
        // After ready is asserted, the pipeline has completed processing.
        // The result should be available and ready should stay high
        // as long as enable remains high (continuous pipeline).
        // ------------------------------------------------------------
        $display("Test 3: pipeline_complete");
        // ready is already high from previous test
        // Check that ready remains high while enable is high
        repeat(5) @(posedge clk);
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_complete: ready deasserted while enable still high.");
        end
        $display("PASS: pipeline_complete");

        // ------------------------------------------------------------
        // Test 4: pipeline_near_complete
        // Verify behavior near the completion boundary.
        // Deassert enable just before completion and check that
        // the pipeline still completes (if it was already started).
        // ------------------------------------------------------------
        $display("Test 4: pipeline_near_complete");
        // Reset pipeline
        rst = 1;
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        // Start pipeline
        enable = 1;
        repeat(14) @(posedge clk); // Advance 14 cycles
        // Deassert enable just before completion
        enable = 0;
        // The pipeline should still complete because the operation
        // was already in progress. Wait for the remaining cycles.
        repeat(2) @(posedge clk);
        // Check ready after expected completion (16 cycles from start)
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_near_complete: ready not asserted after pipeline started.");
        end
        // After completion, if enable is low, ready should eventually deassert
        // (next cycle it might still be high due to pipeline register)
        @(posedge clk);
        // Now ready should be low because no new operation was started
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_near_complete: ready not deasserted after completion with enable low.");
        end
        $display("PASS: pipeline_near_complete");

        // ------------------------------------------------------------
        // Test 5: ready_asserted
        // Verify that ready is asserted exactly when the pipeline completes.
        // We already tested this in pipeline_advance, but we'll do a more
        // thorough check with different enable patterns.
        // ------------------------------------------------------------
        $display("Test 5: ready_asserted");
        // Reset
        rst = 1;
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        // Start a new operation
        enable = 1;
        // Wait exactly 15 cycles, ready should be low
        repeat(15) @(posedge clk);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_asserted: ready high before completion.");
        end
        // 16th cycle: ready should assert
        @(posedge clk);
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_asserted: ready not asserted at completion.");
        end
        $display("PASS: ready_asserted");

        // ------------------------------------------------------------
        // Test 6: ready_deasserted
        // Verify that ready deasserts when enable is low and no new
        // operation is in the pipeline.
        // ------------------------------------------------------------
        $display("Test 6: ready_deasserted");
        // Currently ready is high, enable is high
        // Deassert enable
        enable = 0;
        // After deasserting enable, the pipeline should eventually drain
        // and ready should go low. Since we just completed an operation,
        // ready might stay high for one more cycle due to output register.
        // Wait a few cycles and check ready goes low.
        repeat(5) @(posedge clk);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_deasserted: ready still high after enable deasserted and pipeline drained.");
        end
        $display("PASS: ready_deasserted");

        // ------------------------------------------------------------
        // Test 7: Pipeline restart after drain
        // Verify that after draining, a new enable starts a fresh pipeline.
        // ------------------------------------------------------------
        $display("Test 7: pipeline_restart");
        // ready is low, enable is low
        // Assert enable and check timing again
        enable = 1;
        repeat(15) @(posedge clk);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_restart: ready asserted too early after restart.");
        end
        @(posedge clk);
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_restart: ready not asserted at expected cycle after restart.");
        end
        $display("PASS: pipeline_restart");

        // ------------------------------------------------------------
        // Test 8: Enable toggling during pipeline
        // Verify that toggling enable does not reset the pipeline
        // (the operation should still complete if it was started).
        // ------------------------------------------------------------
        $display("Test 8: enable_toggle_during_pipeline");
        // Reset
        rst = 1;
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        // Start pipeline
        enable = 1;
        repeat(5) @(posedge clk);
        // Toggle enable off and on
        enable = 0;
        repeat(2) @(posedge clk);
        enable = 1;
        // Continue waiting. The first operation should still complete
        // after 16 cycles from the initial enable.
        // We've already waited 5+2=7 cycles, need 9 more.
        repeat(8) @(posedge clk); // total 15 cycles from start
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] enable_toggle: ready asserted too early.");
        end
        @(posedge clk); // 16th cycle
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] enable_toggle: ready not asserted after toggle.");
        end
        $display("PASS: enable_toggle_during_pipeline");

        // ------------------------------------------------------------
        // Test 9: Reset during pipeline
        // Verify that reset clears the pipeline and ready goes low.
        // ------------------------------------------------------------
        $display("Test 9: reset_during_pipeline");
        // Start a new operation
        enable = 1;
        repeat(8) @(posedge clk);
        // Assert reset
        rst = 1;
        @(posedge clk);
        // Check ready is low after reset
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] reset_during_pipeline: ready not cleared by reset.");
        end
        // Release reset
        rst = 0;
        repeat(2) @(posedge clk);
        // Now start a new operation and verify it works
        enable = 1;
        repeat(15) @(posedge clk);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] reset_during_pipeline: ready asserted too early after reset.");
        end
        @(posedge clk);
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] reset_during_pipeline: ready not asserted after reset and new operation.");
        end
        $display("PASS: reset_during_pipeline");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
