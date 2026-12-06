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

    // Internal state tracking
    int observed_pipeline_depth;
    int max_pipeline_depth;

    // Task to apply reset and wait for clean state
    task automatic apply_reset;
        rst = 1'b1;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;
        repeat (3) @(posedge clk);
        rst = 1'b0;
        repeat (3) @(posedge clk);
    endtask

    // Task to drive a new operation with proper setup/hold
    task automatic drive_operation(input logic op, input logic [1:0] rm, input logic [63:0] a, input logic [63:0] b);
        @(negedge clk);
        enable = 1'b1;
        fpu_op = op;
        rmode  = rm;
        opa    = a;
        opb    = b;
        @(negedge clk);
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;
    endtask

    // Task to check ready is low
    task automatic check_ready_low(input string scenario);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] %s: ready expected 0, got %b", scenario, ready);
        end
    endtask

    // Task to check ready is high
    task automatic check_ready_high(input string scenario);
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] %s: ready expected 1, got %b", scenario, ready);
        end
    endtask

    // Task to measure pipeline depth by observing ready assertion
    task automatic measure_pipeline_depth;
        int cnt;
        apply_reset();
        // Drive a simple operation
        drive_operation(1'b0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
        // Count cycles until ready asserts
        cnt = 0;
        while (ready !== 1'b1 && cnt < 1000) begin
            @(posedge clk);
            cnt++;
        end
        if (cnt >= 1000) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] measure_pipeline_depth: ready never asserted within 1000 cycles");
        end
        observed_pipeline_depth = cnt;
        // Wait for ready to deassert
        @(posedge clk);
        cnt = 0;
        while (ready !== 1'b0 && cnt < 100) begin
            @(posedge clk);
            cnt++;
        end
        if (cnt >= 100) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] measure_pipeline_depth: ready never deasserted");
        end
        max_pipeline_depth = observed_pipeline_depth + 5;
    endtask

    // -----------------------------------------------------------------------
    // Test: pipeline_advance
    // Description: When enable is asserted, the module must advance the pipeline
    // stages by incrementing the count register.
    // -----------------------------------------------------------------------
    task automatic test_pipeline_advance;
        int cycle_start;
        int ready_cycle;
        int ready_count;
        int first_ready_cycle;
        int second_ready_cycle;

        $display("TEST: pipeline_advance");
        apply_reset();

        // Drive first operation
        drive_operation(1'b0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
        cycle_start = 0;
        while (ready !== 1'b1 && cycle_start < 1000) begin
            @(posedge clk);
            cycle_start++;
        end
        if (cycle_start >= 1000) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance: ready never asserted after first operation");
        end
        ready_cycle = cycle_start;
        $display("  First operation ready after %0d cycles", ready_cycle);

        // Wait for ready to deassert
        @(posedge clk);
        while (ready !== 1'b0) @(posedge clk);

        // Drive second operation
        drive_operation(1'b0, 2'b00, 64'h4000000000000000, 64'h4000000000000000); // 2.0 + 2.0
        cycle_start = 0;
        while (ready !== 1'b1 && cycle_start < 1000) begin
            @(posedge clk);
            cycle_start++;
        end
        if (cycle_start >= 1000) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance: ready never asserted after second operation");
        end
        $display("  Second operation ready after %0d cycles", cycle_start);
        if (cycle_start != ready_cycle) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance: pipeline depth inconsistent (first=%0d, second=%0d)", ready_cycle, cycle_start);
        end

        // Test pipelining: drive operations on consecutive cycles
        apply_reset();
        // Drive first operation
        @(negedge clk);
        enable = 1'b1;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h3FF0000000000000;
        opb    = 64'h3FF0000000000000;
        @(negedge clk);
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;
        // Wait one cycle, then drive second operation
        @(posedge clk);
        @(negedge clk);
        enable = 1'b1;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h4000000000000000;
        opb    = 64'h4000000000000000;
        @(negedge clk);
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;

        // Wait for two ready assertions
        cycle_start = 0;
        ready_count = 0;
        first_ready_cycle = 0;
        second_ready_cycle = 0;
        while (ready_count < 2 && cycle_start < 2000) begin
            @(posedge clk);
            cycle_start++;
            if (ready === 1'b1 && ready_count == 0) begin
                first_ready_cycle = cycle_start;
                ready_count++;
                $display("  Pipelined: first ready at cycle %0d", first_ready_cycle);
            end else if (ready === 1'b1 && ready_count == 1) begin
                second_ready_cycle = cycle_start;
                ready_count++;
                $display("  Pipelined: second ready at cycle %0d", second_ready_cycle);
            end
        end
        if (ready_count < 2) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance: did not see two ready assertions in pipelined test");
        end
        if (second_ready_cycle != first_ready_cycle + 1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance: pipelined results not produced on consecutive cycles (first=%0d, second=%0d)", first_ready_cycle, second_ready_cycle);
        end
        $display("  pipeline_advance PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: pipeline_complete
    // Description: The ready signal must be asserted when the pipeline has
    // completed processing.
    // -----------------------------------------------------------------------
    task automatic test_pipeline_complete;
        int cnt;
        $display("TEST: pipeline_complete");
        apply_reset();

        drive_operation(1'b0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000);
        cnt = 0;
        while (ready !== 1'b1 && cnt < 1000) begin
            @(posedge clk);
            cnt++;
        end
        if (cnt >= 1000) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_complete: ready never asserted");
        end
        if (cnt != observed_pipeline_depth) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_complete: ready asserted at cycle %0d, expected %0d", cnt, observed_pipeline_depth);
        end
        $display("  pipeline_complete PASSED (ready at cycle %0d)", cnt);
    endtask

    // -----------------------------------------------------------------------
    // Test: pipeline_near_complete
    // Description: Verify that ready is not asserted prematurely.
    // -----------------------------------------------------------------------
    task automatic test_pipeline_near_complete;
        int cnt;
        int i;
        $display("TEST: pipeline_near_complete");
        apply_reset();

        drive_operation(1'b0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000);
        cnt = 0;
        for (i = 0; i < observed_pipeline_depth - 1; i++) begin
            @(posedge clk);
            cnt++;
            if (ready === 1'b1) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_near_complete: ready asserted prematurely at cycle %0d (expected at %0d)", cnt, observed_pipeline_depth);
            end
        end
        @(posedge clk);
        cnt++;
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_near_complete: ready not asserted at expected cycle %0d", cnt);
        end
        $display("  pipeline_near_complete PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: ready_asserted
    // Description: Verify that ready is asserted for exactly one cycle.
    // -----------------------------------------------------------------------
    task automatic test_ready_asserted;
        int cnt;
        int rep;
        $display("TEST: ready_asserted");
        apply_reset();

        drive_operation(1'b0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000);
        cnt = 0;
        while (ready !== 1'b1 && cnt < 1000) begin
            @(posedge clk);
            cnt++;
        end
        if (cnt >= 1000) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_asserted: ready never asserted");
        end
        @(posedge clk);
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_asserted: ready did not deassert after one cycle");
        end
        for (rep = 0; rep < 5; rep++) begin
            @(posedge clk);
            if (ready !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_asserted: ready asserted spuriously after completion");
            end
        end
        $display("  ready_asserted PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: ready_deasserted
    // Description: Verify that ready is deasserted after the result is
    // available, and remains low when no new operation is in progress.
    // -----------------------------------------------------------------------
    task automatic test_ready_deasserted;
        int rep;
        $display("TEST: ready_deasserted");
        apply_reset();

        check_ready_low("after reset");

        drive_operation(1'b0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000);
        while (ready !== 1'b1) @(posedge clk);
        @(posedge clk);
        check_ready_low("after operation completes");

        for (rep = 0; rep < 20; rep++) begin
            @(posedge clk);
            check_ready_low("idle after operation");
        end
        $display("  ready_deasserted PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: pipeline_disabled
    // Description: When enable is not asserted, the pipeline should not
    // advance, and ready should not assert.
    // -----------------------------------------------------------------------
    task automatic test_pipeline_disabled;
        int cnt;
        int i;
        int rep;
        $display("TEST: pipeline_disabled");
        apply_reset();

        // Ensure no operation is in flight
        repeat (max_pipeline_depth + 10) @(posedge clk);
        check_ready_low("before disabled test");

        // Keep enable low and check that ready never asserts
        enable = 1'b0;
        for (i = 0; i < 50; i++) begin
            @(posedge clk);
            if (ready === 1'b1) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_disabled: ready asserted when enable is low and no operation in flight");
            end
        end

        // Start an operation, then keep enable low for subsequent cycles
        apply_reset();
        drive_operation(1'b0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000);
        cnt = 0;
        while (ready !== 1'b1 && cnt < 1000) begin
            @(posedge clk);
            cnt++;
        end
        if (cnt >= 1000) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_disabled: operation did not complete after enable was asserted once");
        end
        @(posedge clk);
        check_ready_low("after operation completes in disabled test");
        for (rep = 0; rep < 10; rep++) begin
            @(posedge clk);
            check_ready_low("idle after operation in disabled test");
        end
        $display("  pipeline_disabled PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b1;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;
        observed_pipeline_depth = 0;
        max_pipeline_depth = 50;

        // Release reset
        repeat (5) @(posedge clk);
        rst = 1'b0;
        repeat (5) @(posedge clk);

        // Measure the pipeline depth
        $display("Measuring pipeline depth...");
        measure_pipeline_depth();
        $display("Observed pipeline depth: %0d", observed_pipeline_depth);

        if (observed_pipeline_depth < 1) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Invalid pipeline depth measured: %0d", observed_pipeline_depth);
        end

        // Run all tests
        test_pipeline_advance();
        test_pipeline_complete();
        test_pipeline_near_complete();
        test_ready_asserted();
        test_ready_deasserted();
        test_pipeline_disabled();

        // All tests passed
        $display("PASS: [REQ_PIPELINE_CONTROL]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #2000000;
        $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Simulation timeout");
    end

endmodule
