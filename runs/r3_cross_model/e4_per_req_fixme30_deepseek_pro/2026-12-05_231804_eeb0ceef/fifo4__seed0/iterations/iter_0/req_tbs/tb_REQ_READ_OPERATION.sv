module tb_REQ_READ_OPERATION;

    // DUT parameters and local constants
    localparam DW = 8;
    localparam FIFO_DEPTH = 4;

    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Testbench control
    logic [DW:1] expected_dout;
    logic [DW:1] expected_mem [0:FIFO_DEPTH-1];
    logic [1:0]  expected_rp;
    logic [1:0]  expected_wp;
    logic        expected_gb;
    logic        expected_full;
    logic        expected_empty;

    // Clock generation
    always #5 clk = ~clk;

    // DUT instantiation
    fifo4 #(.dw(DW)) dut (
        .clk   (clk),
        .rst   (rst),
        .clr   (clr),
        .din   (din),
        .we    (we),
        .dout  (dout),
        .re    (re),
        .full  (full),
        .empty (empty)
    );

    // -----------------------------------------------------------------------
    // Helper tasks
    // -----------------------------------------------------------------------

    // Apply reset and verify initial state
    task automatic do_reset();
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;
        @(posedge clk);
        rst = 1'b1;
        @(posedge clk);
        // After reset, FIFO should be empty
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] After reset, empty flag not asserted");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] After reset, full flag asserted");
        end
        // Initialize expected state
        expected_rp    = 2'b00;
        expected_wp    = 2'b00;
        expected_gb    = 1'b0;
        expected_full  = 1'b0;
        expected_empty = 1'b1;
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            expected_mem[i] = '0;
        end
    endtask

    // Write one data word into the FIFO (blocking until write completes)
    task automatic write_fifo(input logic [DW:1] data);
        // Wait until FIFO is not full
        while (full) @(posedge clk);
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        @(posedge clk);
        we  = 1'b0;
        // Update expected state
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b1;
        end
        expected_full  = (expected_wp == expected_rp) && expected_gb;
        expected_empty = 1'b0;
    endtask

    // Read one data word from the FIFO (blocking until read completes)
    task automatic read_fifo();
        // Wait until FIFO is not empty
        while (empty) @(posedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        re = 1'b0;
        // Update expected state
        expected_rp = expected_rp + 2'b01;
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b0;
        end
        expected_full  = (expected_wp == expected_rp) && expected_gb;
        expected_empty = (expected_wp == expected_rp) && !expected_gb;
    endtask

    // Check DUT outputs against expected state
    task automatic check_outputs(input string scenario);
        // Check dout only when not empty (dout is undefined when empty)
        if (!empty) begin
            if (dout !== expected_mem[expected_rp]) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: dout mismatch. Expected %0h, got %0h",
                       scenario, expected_mem[expected_rp], dout);
            end
        end
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: full flag mismatch. Expected %b, got %b",
                   scenario, expected_full, full);
        end
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: empty flag mismatch. Expected %b, got %b",
                   scenario, expected_empty, empty);
        end
    endtask

    // -----------------------------------------------------------------------
    // Test scenarios
    // -----------------------------------------------------------------------

    // Scenario: read_when_not_empty
    task automatic test_read_when_not_empty();
        string scenario = "read_when_not_empty";
        $display("Running: %s", scenario);
        do_reset();

        // Write two data words
        write_fifo(8'hA5);
        write_fifo(8'h5A);

        // Read first word
        expected_dout = expected_mem[expected_rp];
        read_fifo();
        @(posedge clk); // Allow output to settle
        if (dout !== expected_dout) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: First read data mismatch. Expected %0h, got %0h",
                   scenario, expected_dout, dout);
        end
        check_outputs(scenario);

        // Read second word
        expected_dout = expected_mem[expected_rp];
        read_fifo();
        @(posedge clk);
        if (dout !== expected_dout) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Second read data mismatch. Expected %0h, got %0h",
                   scenario, expected_dout, dout);
        end
        check_outputs(scenario);

        // FIFO should now be empty
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: FIFO not empty after reading all data", scenario);
        end
        $display("PASS: %s", scenario);
    endtask

    // Scenario: read_from_first_slot
    task automatic test_read_from_first_slot();
        string scenario = "read_from_first_slot";
        $display("Running: %s", scenario);
        do_reset();

        // Write one word (goes to slot 0)
        write_fifo(8'h11);

        // Read it back
        expected_dout = expected_mem[2'b00]; // rp is 0
        read_fifo();
        @(posedge clk);
        if (dout !== expected_dout) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Data from first slot mismatch. Expected %0h, got %0h",
                   scenario, expected_dout, dout);
        end
        check_outputs(scenario);

        // Verify rp incremented to 1
        if (expected_rp !== 2'b01) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Read pointer not incremented correctly. Expected 1, got %0d",
                   scenario, expected_rp);
        end
        $display("PASS: %s", scenario);
    endtask

    // Scenario: read_from_last_slot
    task automatic test_read_from_last_slot();
        string scenario = "read_from_last_slot";
        $display("Running: %s", scenario);
        do_reset();

        // Fill FIFO completely
        write_fifo(8'hAA);
        write_fifo(8'hBB);
        write_fifo(8'hCC);
        write_fifo(8'hDD);

        // Read three words to advance rp to slot 3
        read_fifo(); // slot 0
        read_fifo(); // slot 1
        read_fifo(); // slot 2
        // Now rp should be 3, wp should be 0, gb=1 (full)
        // Write one more to fill slot 3 (wp was 0, now becomes 1)
        // Actually after 3 reads: rp=3, wp=0, gb=1 (full)
        // We need to read from slot 3. But first, let's write to fill the empty slot.
        // Wait, after 3 reads from a full FIFO: rp=3, wp=0, gb=1 (still full because wp==rp and gb=1)
        // Actually, after 3 reads: rp increments 0->1->2->3. wp stays at 0. gb was set when wp caught rp.
        // When we read, gb is cleared if wp != rp. After first read: rp=1, wp=0, gb=0.
        // So after 3 reads: rp=3, wp=0, gb=0. Not full, not empty.
        // We need to read from slot 3. Let's write one more to make wp=1, then read slot 3.
        // But the scenario says "read_from_last_slot" - we want to read from the highest address (3).
        // Let's just ensure rp points to 3 and there is data there.

        // After 3 reads, rp=3, wp=0, gb=0. Slot 3 still contains 0xDD.
        // Read from slot 3
        expected_dout = expected_mem[2'b11]; // slot 3
        read_fifo();
        @(posedge clk);
        if (dout !== expected_dout) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Data from last slot mismatch. Expected %0h, got %0h",
                   scenario, expected_dout, dout);
        end
        check_outputs(scenario);

        // Verify rp wrapped to 0
        if (expected_rp !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Read pointer did not wrap to 0. Got %0d",
                   scenario, expected_rp);
        end
        $display("PASS: %s", scenario);
    endtask

    // Scenario: read_when_full
    task automatic test_read_when_full();
        string scenario = "read_when_full";
        $display("Running: %s", scenario);
        do_reset();

        // Fill FIFO completely
        write_fifo(8'h01);
        write_fifo(8'h02);
        write_fifo(8'h03);
        write_fifo(8'h04);

        // Verify full
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: FIFO not full after 4 writes", scenario);
        end

        // Read one word while full
        expected_dout = expected_mem[expected_rp];
        read_fifo();
        @(posedge clk);
        if (dout !== expected_dout) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Read when full data mismatch. Expected %0h, got %0h",
                   scenario, expected_dout, dout);
        end
        check_outputs(scenario);

        // After one read, should not be full
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Full flag not cleared after read from full", scenario);
        end
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Empty flag asserted after read from full", scenario);
        end

        // Read remaining three words
        read_fifo();
        read_fifo();
        read_fifo();

        // Should be empty now
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: FIFO not empty after reading all data", scenario);
        end
        $display("PASS: %s", scenario);
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        rst = 1'b0;
        clr = 1'b0;
        din = '0;
        we  = 1'b0;
        re  = 1'b0;

        // Initialize expected state arrays
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            expected_mem[i] = '0;
        end

        // Run all scenarios
        test_read_when_not_empty();
        test_read_from_first_slot();
        test_read_from_last_slot();
        test_read_when_full();

        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule
