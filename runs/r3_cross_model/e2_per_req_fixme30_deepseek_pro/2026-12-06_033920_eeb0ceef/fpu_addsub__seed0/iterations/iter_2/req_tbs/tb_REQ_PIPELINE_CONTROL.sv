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

    // Measured pipeline depth (cycles from enable assertion to ready assertion)
    integer pipeline_depth;
    integer cycle_count;
    integer i;

    // Task: Apply reset and wait for stabilization
    task automatic apply_reset();
        rst = 1;
        enable = 0;
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);
    endtask

    // Task: Measure pipeline depth dynamically
    // Returns the number of cycles from enable assertion to ready assertion
    task automatic measure_pipeline_depth(output integer depth);
        integer cnt;
        begin
            apply_reset();
            enable = 1;
            cnt = 0;
            // Wait for ready to assert, with a timeout
            while (ready !== 1'b1 && cnt < 100) begin
                @(posedge clk);
                cnt = cnt + 1;
            end
            if (cnt >= 100) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] measure_pipeline_depth: ready never asserted within timeout.");
            end
            depth = cnt;
            $display("Measured pipeline depth: %0d cycles", depth);
        end
    endtask

    // Task: Wait for exactly N posedge clock cycles
    task automatic wait_cycles(input integer n);
        integer j;
        for (j = 0; j < n; j = j + 1) begin
            @(posedge clk);
        end
    endtask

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
        // First, measure the actual pipeline depth from the DUT
        // ------------------------------------------------------------
        measure_pipeline_depth(pipeline_depth);

        if (pipeline_depth < 1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Invalid pipeline depth measured.");
        end

        // ------------------------------------------------------------
        // Test 1: pipeline_disabled
        // When enable is deasserted, the pipeline should not advance.
        // ready should remain low (or deasserted).
        // ------------------------------------------------------------
        $display("Test 1: pipeline_disabled");
        apply_reset();
        enable = 0;
        // Wait many cycles and check ready is not asserted
        wait_cycles(pipeline_depth + 10);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_disabled: ready asserted when enable is low.");
        end
        $display("PASS: pipeline_disabled");

        // ------------------------------------------------------------
        // Test 2: pipeline_advance
        // Assert enable and verify that the pipeline advances.
        // ready should assert exactly after pipeline_depth cycles.
        // ------------------------------------------------------------
        $display("Test 2: pipeline_advance");
        apply_reset();

        enable = 1;
        // Check that ready is not asserted in the cycles before completion
        wait_cycles(pipeline_depth - 1);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance: ready asserted too early (cycle %0d).", pipeline_depth - 1);
        end
        // Next cycle should assert ready
        @(posedge clk);
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance: ready not asserted at expected cycle (%0d).", pipeline_depth);
        end
        $display("PASS: pipeline_advance");

        // ------------------------------------------------------------
        // Test 3: pipeline_complete
        // After ready is asserted, the pipeline has completed processing.
        // ready should stay high as long as enable remains high
        // (continuous pipeline operation).
        // ------------------------------------------------------------
        $display("Test 3: pipeline_complete");
        // ready is already high from previous test, enable is still high
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_complete: ready not high at start of test.");
        end
        // Check that ready remains high while enable is high
        wait_cycles(5);
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_complete: ready deasserted while enable still high.");
        end
        $display("PASS: pipeline_complete");

        // ------------------------------------------------------------
        // Test 4: pipeline_near_complete
        // Deassert enable just before completion. The specification states
        // the pipeline advances only when enable is asserted. If enable is
        // deasserted mid-pipeline, the pipeline may stall and ready may
        // never assert. Verify that ready does NOT assert after enable
        // is removed before completion, and that the pipeline can be
        // restarted with a fresh enable.
        // ------------------------------------------------------------
        $display("Test 4: pipeline_near_complete");
        apply_reset();

        // Start pipeline
        enable = 1;
        wait_cycles(pipeline_depth - 2); // Advance to just before completion
        // Deassert enable
        enable = 0;
        // Wait several cycles; ready should NOT assert since enable was removed
        wait_cycles(5);
        if (ready === 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_near_complete: ready asserted after enable deasserted mid-pipeline.");
        end
        // Now re-assert enable to start a fresh operation
        enable = 1;
        // Wait for the new operation to complete
        cycle_count = 0;
        while (ready !== 1'b1 && cycle_count < 100) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end
        if (cycle_count >= 100) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_near_complete: ready never asserted after re-enabling.");
        end
        // Verify the pipeline depth is consistent after restart
        if (cycle_count != pipeline_depth) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_near_complete: pipeline depth changed after restart (%0d vs %0d).", cycle_count, pipeline_depth);
        end
        $display("PASS: pipeline_near_complete");

        // ------------------------------------------------------------
        // Test 5: ready_asserted
        // Verify that ready is asserted exactly when the pipeline completes.
        // More thorough check with a fresh operation.
        // ------------------------------------------------------------
        $display("Test 5: ready_asserted");
        apply_reset();

        // Start a new operation
        enable = 1;
        // Wait exactly pipeline_depth-1 cycles, ready should be low
        wait_cycles(pipeline_depth - 1);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_asserted: ready high before completion.");
        end
        // pipeline_depth-th cycle: ready should assert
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
        // and ready should go low.
        wait_cycles(pipeline_depth + 5);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_deasserted: ready still high after enable deasserted and pipeline drained.");
        end
        $display("PASS: ready_deasserted");

        // ------------------------------------------------------------
        // Test 7: Pipeline restart after drain
        // Verify that after draining, a new enable starts a fresh pipeline
        // with the same timing.
        // ------------------------------------------------------------
        $display("Test 7: pipeline_restart");
        // ready is low, enable is low
        // Assert enable and check timing again
        enable = 1;
        wait_cycles(pipeline_depth - 1);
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
        // Verify that toggling enable off then on during pipeline operation
        // may reset or restart the pipeline. The specification requires
        // enable to be asserted for the pipeline to advance. If enable
        // is toggled, the pipeline may restart. Verify that after toggling,
        // a result eventually appears with consistent timing from the
        // re-assertion of enable.
        // ------------------------------------------------------------
        $display("Test 8: enable_toggle_during_pipeline");
        apply_reset();

        // Start pipeline
        enable = 1;
        wait_cycles(pipeline_depth / 2); // Advance halfway
        // Toggle enable off and on
        enable = 0;
        wait_cycles(2);
        enable = 1;
        // The pipeline may have restarted. Wait for ready from the new start.
        cycle_count = 0;
        while (ready !== 1'b1 && cycle_count < 100) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end
        if (cycle_count >= 100) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] enable_toggle: ready never asserted after toggle.");
        end
        // The depth from re-enable should be consistent with pipeline_depth
        // (allow some tolerance for the toggle timing)
        if (cycle_count > pipeline_depth + 2) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] enable_toggle: pipeline depth after toggle (%0d) exceeds expected max (%0d).", cycle_count, pipeline_depth + 2);
        end
        $display("PASS: enable_toggle_during_pipeline");

        // ------------------------------------------------------------
        // Test 9: Reset during pipeline
        // Verify that reset clears the pipeline and ready goes low.
        // After reset, a new operation should work correctly.
        // ------------------------------------------------------------
        $display("Test 9: reset_during_pipeline");
        apply_reset();

        // Start a new operation
        enable = 1;
        wait_cycles(pipeline_depth / 2); // Advance halfway
        // Assert reset
        rst = 1;
        @(posedge clk);
        // Check ready is low after reset
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] reset_during_pipeline: ready not cleared by reset.");
        end
        // Release reset
        rst = 0;
        wait_cycles(2);
        // Now start a new operation and verify it works with the same timing
        enable = 1;
        wait_cycles(pipeline_depth - 1);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] reset_during_pipeline: ready asserted too early after reset.");
        end
        @(posedge clk);
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] reset_during_pipeline: ready not asserted after reset and new operation.");
        end
        $display("PASS: reset_during_pipeline");

        // ------------------------------------------------------------
        // Test 10: Consistent pipeline depth across multiple operations
        // Verify that the pipeline depth is consistent.
        // ------------------------------------------------------------
        $display("Test 10: consistent_pipeline_depth");
        apply_reset();

        // Measure depth again and compare
        enable = 1;
        cycle_count = 0;
        while (ready !== 1'b1 && cycle_count < 100) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end
        if (cycle_count != pipeline_depth) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] consistent_pipeline_depth: depth changed from %0d to %0d.", pipeline_depth, cycle_count);
        end
        $display("PASS: consistent_pipeline_depth");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_PIPELINE_CONTROL]");
        $finish;
    end

endmodule
