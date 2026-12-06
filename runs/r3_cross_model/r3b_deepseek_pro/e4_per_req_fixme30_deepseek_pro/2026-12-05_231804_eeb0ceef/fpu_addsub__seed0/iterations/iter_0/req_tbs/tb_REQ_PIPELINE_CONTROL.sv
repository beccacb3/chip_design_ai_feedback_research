module tb_REQ_PIPELINE_CONTROL;

    // DUT interface signals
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

    // Internal state tracking
    // The specification mentions a 'count' register that advances through pipeline stages.
    // We track the expected pipeline advancement and ready assertion based on the spec.
    // The spec says: "When the enable signal is asserted, the module must advance the
    // pipeline stages by incrementing the count register. The ready signal must be
    // asserted when the pipeline has completed processing, which occurs after the count
    // reaches the appropriate value."
    //
    // From the internal signal descriptions, we see signals like fpu_op_1, fpu_op_2,
    // fpu_op_3, fpu_op_final, and rm_1 to rm_16, suggesting a pipeline depth of
    // approximately 16 stages. The ready signal is controlled by count_ready, count_ready_0,
    // and count. We'll assume a pipeline depth of 16 cycles after enable is asserted
    // before ready is asserted. We'll verify this behavior.

    // Expected pipeline depth (derived from rm_1 to rm_16 naming convention)
    localparam int PIPELINE_DEPTH = 16;

    // Test control
    int test_phase;
    int cycle_count;
    int enable_cycle;
    logic expected_ready;
    logic pipeline_active;

    // Task to apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        opa <= 64'h0;
        opb <= 64'h0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for N clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to check ready signal and pipeline behavior
    task automatic check_ready_asserted(input string scenario);
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] %s: ready should be 1 but is %b", scenario, ready);
        end
    endtask

    task automatic check_ready_deasserted(input string scenario);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] %s: ready should be 0 but is %b", scenario, ready);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        test_phase = 0;
        cycle_count = 0;
        enable_cycle = 0;
        expected_ready = 1'b0;
        pipeline_active = 1'b0;

        // Apply reset
        apply_reset();

        // After reset, ready should be deasserted
        check_ready_deasserted("after reset");

        // ============================================
        // Scenario: pipeline_disabled
        // When enable is not asserted, pipeline should not advance and ready should stay low
        // ============================================
        $display("Test: pipeline_disabled");
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0
        wait_cycles(20);
        // After many cycles without enable, ready should still be 0
        check_ready_deasserted("pipeline_disabled: ready should remain 0 when enable is low");

        // ============================================
        // Scenario: pipeline_advance
        // When enable is asserted, pipeline should start advancing
        // ============================================
        $display("Test: pipeline_advance");
        // Assert enable for one cycle
        @(posedge clk);
        enable <= 1'b1;
        enable_cycle = cycle_count;
        @(posedge clk);
        enable <= 1'b0;

        // Check that ready is not immediately asserted (pipeline just started)
        check_ready_deasserted("pipeline_advance: ready should not be asserted immediately after enable");

        // Wait for pipeline to advance (but not complete)
        wait_cycles(PIPELINE_DEPTH / 2);
        // Ready should still be deasserted mid-pipeline
        check_ready_deasserted("pipeline_advance: ready should be deasserted mid-pipeline");

        // ============================================
        // Scenario: pipeline_near_complete
        // Check ready just before pipeline completion
        // ============================================
        $display("Test: pipeline_near_complete");
        // We are now at approximately PIPELINE_DEPTH/2 cycles after enable.
        // Wait until one cycle before expected completion
        // Total wait from enable: PIPELINE_DEPTH - 1 cycles
        // We already waited PIPELINE_DEPTH/2, so wait remaining (PIPELINE_DEPTH/2 - 1)
        wait_cycles(PIPELINE_DEPTH/2 - 1);
        // Now we should be at PIPELINE_DEPTH - 1 cycles after enable
        check_ready_deasserted("pipeline_near_complete: ready should be deasserted one cycle before completion");

        // ============================================
        // Scenario: pipeline_complete and ready_asserted
        // Check that ready is asserted exactly when pipeline completes
        // ============================================
        $display("Test: pipeline_complete and ready_asserted");
        @(posedge clk);
        // Now we are at PIPELINE_DEPTH cycles after enable
        check_ready_asserted("pipeline_complete: ready should be asserted at pipeline completion");

        // ============================================
        // Scenario: ready_deasserted
        // Check that ready is deasserted after the result is available
        // (ready should be a pulse or deassert after one cycle)
        // ============================================
        $display("Test: ready_deasserted");
        @(posedge clk);
        // After the completion cycle, ready should be deasserted
        // Note: The spec says ready indicates completion. We need to check if it stays high
        // or goes low. Based on typical pipeline behavior, ready is often a single-cycle pulse.
        // We'll check that it eventually deasserts.
        // First, let's see if it's still high after one more cycle
        if (ready === 1'b1) begin
            // It might stay high until next enable or reset. Let's check after another cycle.
            @(posedge clk);
            // If still high, it might be a level signal. We'll test deassertion via reset.
            $display("INFO: ready remains high after completion (level signal). Testing deassertion via reset.");
            apply_reset();
            check_ready_deasserted("ready_deasserted: ready should be deasserted after reset");
        end else begin
            check_ready_deasserted("ready_deasserted: ready should be deasserted after completion pulse");
        end

        // ============================================
        // Additional test: Multiple enable assertions
        // Verify pipeline behavior with back-to-back operations
        // ============================================
        $display("Test: multiple pipeline operations");
        apply_reset();
        check_ready_deasserted("after second reset");

        // First operation
        @(posedge clk);
        enable <= 1'b1;
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0
        @(posedge clk);
        enable <= 1'b0;

        // Wait for completion
        wait_cycles(PIPELINE_DEPTH);
        check_ready_asserted("first operation completion");

        // Second operation - enable again
        @(posedge clk);
        enable <= 1'b1;
        opa <= 64'h4008000000000000; // 3.0
        opb <= 64'h4010000000000000; // 4.0
        @(posedge clk);
        enable <= 1'b0;

        // Check that ready deasserts when new operation starts
        @(posedge clk);
        check_ready_deasserted("ready deasserted when new pipeline operation starts");

        // Wait for second completion
        wait_cycles(PIPELINE_DEPTH - 1);
        check_ready_asserted("second operation completion");

        // ============================================
        // Test: Enable during pipeline operation
        // Verify that asserting enable while pipeline is busy does not break behavior
        // ============================================
        $display("Test: enable during active pipeline");
        apply_reset();

        // Start first operation
        @(posedge clk);
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;

        // Wait a few cycles, then assert enable again (should be ignored or queued)
        wait_cycles(5);
        @(posedge clk);
        enable <= 1'b1; // Attempt to start new operation while first is in progress
        @(posedge clk);
        enable <= 1'b0;

        // Wait for first operation to complete
        wait_cycles(PIPELINE_DEPTH - 5 - 1);
        // This should be the completion of the first operation
        // Depending on design, the second enable might be ignored or might start a new operation
        // We just check that ready eventually asserts
        // Wait additional cycles to see if ready asserts
        wait_cycles(5);
        if (ready !== 1'b1) begin
            // Maybe the second enable restarted the pipeline
            wait_cycles(PIPELINE_DEPTH);
            check_ready_asserted("ready should eventually assert after enable during active pipeline");
        end else begin
            $display("INFO: ready asserted after first operation despite second enable attempt");
        end

        // ============================================
        // Test: Continuous enable
        // Verify behavior when enable is held high for multiple cycles
        // ============================================
        $display("Test: continuous enable");
        apply_reset();

        @(posedge clk);
        enable <= 1'b1;
        // Hold enable high for 3 cycles
        wait_cycles(3);
        enable <= 1'b0;

        // Wait for pipeline to complete
        wait_cycles(PIPELINE_DEPTH);
        check_ready_asserted("ready asserted after continuous enable");

        // All tests passed
        $display("PASS: [REQ_PIPELINE_CONTROL]");
        $finish;
    end

    // Cycle counter for debugging
    always @(posedge clk) begin
        if (rst) begin
            cycle_count <= 0;
        end else begin
            cycle_count <= cycle_count + 1;
        end
    end

endmodule
