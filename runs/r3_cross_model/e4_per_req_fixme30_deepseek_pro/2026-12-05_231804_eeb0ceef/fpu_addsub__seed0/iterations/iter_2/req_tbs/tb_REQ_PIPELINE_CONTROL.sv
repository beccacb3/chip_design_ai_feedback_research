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

    // Test control variables
    int observed_pipeline_depth;
    int cycle_count;
    int timeout_cycles;

    // Maximum cycles to wait for ready before declaring failure
    localparam int MAX_PIPELINE_DEPTH = 100;
    // Timeout for waiting operations
    localparam int TIMEOUT = 200;

    // Task to apply reset and verify initial state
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
        // Allow one extra cycle for internal state to stabilize after reset
        @(posedge clk);
    endtask

    // Task to wait for N clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to check ready is asserted
    task automatic check_ready_asserted(input string scenario);
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] %s: ready should be 1 but is %b", scenario, ready);
        end
    endtask

    // Task to check ready is deasserted
    task automatic check_ready_deasserted(input string scenario);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] %s: ready should be 0 but is %b", scenario, ready);
        end
    endtask

    // Task to assert enable for one full clock cycle
    // Drives enable high at negedge to avoid race with posedge sampling
    task automatic pulse_enable();
        @(negedge clk);
        enable <= 1'b1;
        @(negedge clk);
        enable <= 1'b0;
    endtask

    // Task to measure pipeline depth by observing ready assertion
    // Returns the number of cycles from enable pulse to ready assertion
    task automatic measure_pipeline_depth(output int depth);
        int cnt;
        cnt = 0;
        // Pulse enable
        pulse_enable();
        // Wait for ready to assert, with timeout
        while (ready !== 1'b1 && cnt < TIMEOUT) begin
            @(posedge clk);
            cnt = cnt + 1;
        end
        if (cnt >= TIMEOUT) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] measure_pipeline_depth: ready did not assert within timeout");
        end
        depth = cnt;
    endtask

    // Task to verify ready stays deasserted for exactly N-1 cycles after enable,
    // then asserts on cycle N
    task automatic verify_pipeline_timing(input int expected_depth);
        int i;
        // Pulse enable
        pulse_enable();
        // Check ready is deasserted for expected_depth-1 cycles
        for (i = 1; i < expected_depth; i = i + 1) begin
            @(posedge clk);
            if (ready !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] verify_pipeline_timing: ready asserted early at cycle %0d (expected depth %0d)", i, expected_depth);
            end
        end
        // On cycle expected_depth, ready should assert
        @(posedge clk);
        check_ready_asserted($sformatf("verify_pipeline_timing: ready should assert at cycle %0d", expected_depth));
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        cycle_count = 0;
        observed_pipeline_depth = 0;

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
        wait_cycles(50);
        // After many cycles without enable, ready should still be 0
        check_ready_deasserted("pipeline_disabled: ready should remain 0 when enable is low");

        // ============================================
        // First, measure the actual pipeline depth
        // ============================================
        $display("Measuring pipeline depth...");
        apply_reset();
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0
        measure_pipeline_depth(observed_pipeline_depth);
        $display("Observed pipeline depth: %0d cycles", observed_pipeline_depth);

        // Verify the depth is reasonable
        if (observed_pipeline_depth < 1 || observed_pipeline_depth > MAX_PIPELINE_DEPTH) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Observed pipeline depth %0d is out of expected range [1:%0d]", observed_pipeline_depth, MAX_PIPELINE_DEPTH);
        end

        // ============================================
        // Scenario: pipeline_advance
        // Verify that ready stays deasserted during pipeline operation
        // and only asserts at completion
        // ============================================
        $display("Test: pipeline_advance");
        apply_reset();
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0
        verify_pipeline_timing(observed_pipeline_depth);

        // ============================================
        // Scenario: pipeline_near_complete
        // Check ready just before pipeline completion
        // ============================================
        $display("Test: pipeline_near_complete");
        apply_reset();
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0
        pulse_enable();
        // Wait until one cycle before expected completion
        if (observed_pipeline_depth > 1) begin
            wait_cycles(observed_pipeline_depth - 1);
            check_ready_deasserted("pipeline_near_complete: ready should be deasserted one cycle before completion");
            // Advance one more cycle to consume the ready assertion
            @(posedge clk);
            check_ready_asserted("pipeline_near_complete: ready should assert on completion cycle");
        end else begin
            // If depth is 1, ready asserts immediately
            @(posedge clk);
            check_ready_asserted("pipeline_near_complete: ready should assert immediately for depth=1");
        end

        // ============================================
        // Scenario: pipeline_complete and ready_asserted
        // Already verified in verify_pipeline_timing above.
        // Additional check: verify ready asserts at the correct cycle
        // ============================================
        $display("Test: pipeline_complete and ready_asserted");
        apply_reset();
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0
        verify_pipeline_timing(observed_pipeline_depth);

        // ============================================
        // Scenario: ready_deasserted
        // Check that ready deasserts after the result is available
        // ============================================
        $display("Test: ready_deasserted");
        apply_reset();
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0
        pulse_enable();
        // Wait for ready to assert
        wait_cycles(observed_pipeline_depth);
        check_ready_asserted("ready_deasserted: ready should be asserted at completion");
        // Check ready behavior after completion
        @(posedge clk);
        if (ready === 1'b1) begin
            // ready may be a level signal that stays high
            $display("INFO: ready remains high after completion (level signal). Testing deassertion via reset.");
            apply_reset();
            check_ready_deasserted("ready_deasserted: ready should be deasserted after reset");
        end else begin
            // ready deasserted after one cycle (pulse signal)
            check_ready_deasserted("ready_deasserted: ready should be deasserted after completion pulse");
        end

        // ============================================
        // Scenario: Multiple enable assertions (back-to-back operations)
        // Verify pipeline behavior with consecutive operations
        // ============================================
        $display("Test: multiple pipeline operations");
        apply_reset();
        check_ready_deasserted("after reset for multiple ops");

        // First operation
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0
        pulse_enable();
        // Wait for completion
        wait_cycles(observed_pipeline_depth);
        check_ready_asserted("first operation completion");

        // Second operation - enable again
        opa <= 64'h4008000000000000; // 3.0
        opb <= 64'h4010000000000000; // 4.0
        pulse_enable();
        // Check that ready deasserts when new operation starts
        @(posedge clk);
        check_ready_deasserted("ready deasserted when new pipeline operation starts");
        // Wait for second completion
        wait_cycles(observed_pipeline_depth - 1);
        check_ready_asserted("second operation completion");

        // ============================================
        // Scenario: Enable during active pipeline
        // Verify that asserting enable while pipeline is busy is handled correctly
        // ============================================
        $display("Test: enable during active pipeline");
        apply_reset();
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0

        // Start first operation
        pulse_enable();

        // Wait a few cycles (less than pipeline depth), then assert enable again
        wait_cycles(observed_pipeline_depth / 2);
        pulse_enable(); // Attempt to start new operation while first is in progress

        // Wait for the pipeline to produce a result
        // The second enable may be ignored or may restart the pipeline
        // We just verify that ready eventually asserts
        timeout_cycles = 0;
        while (ready !== 1'b1 && timeout_cycles < TIMEOUT) begin
            @(posedge clk);
            timeout_cycles = timeout_cycles + 1;
        end
        if (timeout_cycles >= TIMEOUT) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] enable during active pipeline: ready did not assert within timeout");
        end
        $display("INFO: ready asserted after %0d additional cycles (enable during active pipeline)", timeout_cycles);

        // ============================================
        // Scenario: Continuous enable
        // Verify behavior when enable is held high for multiple cycles
        // ============================================
        $display("Test: continuous enable");
        apply_reset();
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0

        @(negedge clk);
        enable <= 1'b1;
        // Hold enable high for 3 cycles
        wait_cycles(3);
        @(negedge clk);
        enable <= 1'b0;

        // Wait for ready to assert
        timeout_cycles = 0;
        while (ready !== 1'b1 && timeout_cycles < TIMEOUT) begin
            @(posedge clk);
            timeout_cycles = timeout_cycles + 1;
        end
        if (timeout_cycles >= TIMEOUT) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] continuous enable: ready did not assert within timeout");
        end
        check_ready_asserted("ready asserted after continuous enable");

        // ============================================
        // Scenario: Reset during pipeline operation
        // Verify that reset clears the pipeline and deasserts ready
        // ============================================
        $display("Test: reset during pipeline operation");
        apply_reset();
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0

        // Start an operation
        pulse_enable();
        // Wait partway through pipeline
        wait_cycles(observed_pipeline_depth / 2);
        // Assert reset
        rst <= 1'b1;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
        // After reset, ready should be deasserted
        check_ready_deasserted("reset during pipeline: ready should be deasserted after reset");

        // ============================================
        // Scenario: Verify ready does not assert spuriously after reset without enable
        // ============================================
        $display("Test: no spurious ready after reset");
        apply_reset();
        wait_cycles(observed_pipeline_depth * 2);
        check_ready_deasserted("no spurious ready: ready should remain deasserted without enable");

        // All tests passed
        $display("PASS: [REQ_PIPELINE_CONTROL]");
        $finish;
    end

    // Cycle counter for debugging
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cycle_count <= 0;
        end else begin
            cycle_count <= cycle_count + 1;
        end
    end

endmodule
