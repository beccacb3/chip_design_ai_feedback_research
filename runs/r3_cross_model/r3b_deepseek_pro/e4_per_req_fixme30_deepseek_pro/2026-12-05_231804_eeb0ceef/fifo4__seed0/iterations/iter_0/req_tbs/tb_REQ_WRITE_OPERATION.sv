module tb_REQ_WRITE_OPERATION;

    // DUT parameters
    localparam DW = 8;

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

    // DUT instantiation
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Expected state tracking
    logic [DW:1] expected_mem [0:3];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic        expected_gb;

    // Clock generation
    always #5 clk = ~clk;

    // Task to initialize DUT and expected state
    task automatic init_dut();
        clk = 0;
        rst = 1;
        clr = 0;
        din = '0;
        we  = 0;
        re  = 0;
        // Apply reset
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        // Initialize expected state
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        for (int i = 0; i < 4; i++) begin
            expected_mem[i] = '0;
        end
    endtask

    // Task to perform a write operation and check results
    task automatic write_check(input logic [DW:1] data, input bit expect_full_after);
        // Pre-write checks
        if (full) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Attempting to write when FIFO is full");
        end

        // Drive write
        @(negedge clk);
        din = data;
        we  = 1;
        re  = 0;

        // Update expected state
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01; // 2-bit wrap-around

        // Check if this write makes FIFO full
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b1;
        end

        // Wait for DUT to sample
        @(posedge clk);
        #1; // Small delay to allow outputs to settle

        // Check full flag
        if (full !== expect_full_after) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Full flag mismatch. Expected %b, got %b",
                   expect_full_after, full);
        end

        // Check empty flag (should never be empty after a write)
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Empty flag asserted after write operation");
        end

        // De-assert write enable
        @(negedge clk);
        we = 0;
        @(posedge clk);
    endtask

    // Task to read and verify data
    task automatic read_check(input logic [DW:1] expected_data, input bit expect_empty_after);
        // Pre-read checks
        if (empty) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Attempting to read when FIFO is empty");
        end

        // Drive read
        @(negedge clk);
        re = 1;
        we = 0;

        // Update expected state
        expected_rp = expected_rp + 2'b01; // 2-bit wrap-around
        if (expected_rp == expected_wp) begin
            expected_gb = 1'b0;
        end

        // Wait for DUT to sample
        @(posedge clk);
        #1; // Small delay to allow outputs to settle

        // Check data output
        if (dout !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Read data mismatch. Expected %h, got %h",
                   expected_data, dout);
        end

        // Check empty flag
        if (empty !== expect_empty_after) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Empty flag mismatch. Expected %b, got %b",
                   expect_empty_after, empty);
        end

        // Check full flag (should never be full after a read)
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Full flag asserted after read operation");
        end

        // De-assert read enable
        @(negedge clk);
        re = 0;
        @(posedge clk);
    endtask

    // Task to verify memory contents through reads
    task automatic verify_memory_contents();
        logic [1:0] read_count;
        read_count = 0;
        // Read all entries until empty
        while (!empty) begin
            read_check(expected_mem[expected_rp], (expected_rp + 2'b01 == expected_wp) && !expected_gb);
            read_count++;
        end
        if (read_count == 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO is empty, cannot verify memory contents");
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_WRITE_OPERATION tests...");

        // Initialize
        init_dut();

        // Test 1: write_when_not_full - Write single data when FIFO is empty
        $display("Test 1: write_when_not_full");
        write_check(8'hA5, 1'b0); // Write A5, expect not full
        // Verify by reading back
        read_check(8'hA5, 1'b1); // Read A5, expect empty after

        // Test 2: write_to_first_slot - Verify first slot (wp=0) is written correctly
        $display("Test 2: write_to_first_slot");
        // FIFO should be empty now
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should be empty before first slot test");
        end
        write_check(8'h11, 1'b0); // Write to slot 0
        read_check(8'h11, 1'b1);  // Read back and verify

        // Test 3: write_to_last_slot - Fill FIFO and verify last slot (wp=3)
        $display("Test 3: write_to_last_slot");
        // Write 4 entries to fill FIFO
        write_check(8'h01, 1'b0); // Slot 0
        write_check(8'h02, 1'b0); // Slot 1
        write_check(8'h03, 1'b0); // Slot 2
        write_check(8'h04, 1'b1); // Slot 3 - should become full

        // Verify full flag
        if (!full) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should be full after 4 writes");
        end

        // Read back all entries to verify order and values
        read_check(8'h01, 1'b0); // Slot 0
        read_check(8'h02, 1'b0); // Slot 1
        read_check(8'h03, 1'b0); // Slot 2
        read_check(8'h04, 1'b1); // Slot 3 - should become empty

        // Test 4: Write pointer wrap-around verification
        $display("Test 4: Write pointer wrap-around");
        // Write 2 entries
        write_check(8'hAA, 1'b0); // Slot 0
        write_check(8'hBB, 1'b0); // Slot 1
        // Read 2 entries to empty
        read_check(8'hAA, 1'b0);
        read_check(8'hBB, 1'b1);
        // Now wp should have wrapped, write again to verify
        write_check(8'hCC, 1'b0); // Should go to slot 2 (wp wrapped from 2 to 2? No, wp was 2 after writes, then reads didn't change wp)
        // Actually, let's track properly: after init, wp=0, rp=0
        // Write AA: wp=1, rp=0
        // Write BB: wp=2, rp=0
        // Read AA: wp=2, rp=1
        // Read BB: wp=2, rp=2, empty
        // Write CC: wp=3, rp=2
        read_check(8'hCC, 1'b0); // Read CC back
        // Now wp=3, rp=3, empty
        // Write 4 more to test wrap
        write_check(8'hD1, 1'b0); // wp=0 (wrapped from 3 to 0)
        write_check(8'hD2, 1'b0); // wp=1
        write_check(8'hD3, 1'b0); // wp=2
        write_check(8'hD4, 1'b1); // wp=3, full
        // Read all back
        read_check(8'hD1, 1'b0);
        read_check(8'hD2, 1'b0);
        read_check(8'hD3, 1'b0);
        read_check(8'hD4, 1'b1);

        // Test 5: Write when full should be prevented (implicitly tested by full flag)
        $display("Test 5: Write when full prevention check");
        // Fill FIFO
        write_check(8'hE1, 1'b0);
        write_check(8'hE2, 1'b0);
        write_check(8'hE3, 1'b0);
        write_check(8'hE4, 1'b1);
        // Attempt write when full - should not change state
        if (!full) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should be full before write-when-full test");
        end
        // Try to write while full (we=1, but full=1 should prevent write)
        @(negedge clk);
        din = 8'hFF;
        we = 1;
        re = 0;
        @(posedge clk);
        #1;
        // Check that full remains asserted
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Full flag should remain asserted when writing to full FIFO");
        end
        // Check that empty is not asserted
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Empty flag should not be asserted when FIFO is full");
        end
        @(negedge clk);
        we = 0;
        @(posedge clk);
        // Read back to verify no corruption
        read_check(8'hE1, 1'b0);
        read_check(8'hE2, 1'b0);
        read_check(8'hE3, 1'b0);
        read_check(8'hE4, 1'b1);

        // Test 6: Clear functionality and write after clear
        $display("Test 6: Clear and write after clear");
        // Write some data
        write_check(8'h51, 1'b0);
        write_check(8'h52, 1'b0);
        // Assert clear
        @(negedge clk);
        clr = 1;
        @(posedge clk);
        #1;
        // Check empty flag
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should be empty after clear");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should not be full after clear");
        end
        @(negedge clk);
        clr = 0;
        // Update expected state after clear
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        for (int i = 0; i < 4; i++) begin
            expected_mem[i] = '0;
        end
        @(posedge clk);
        // Write after clear
        write_check(8'h53, 1'b0);
        read_check(8'h53, 1'b1);

        // Test 7: Reset functionality and write after reset
        $display("Test 7: Reset and write after reset");
        // Write some data
        write_check(8'h61, 1'b0);
        write_check(8'h62, 1'b0);
        // Assert reset
        @(negedge clk);
        rst = 0;
        @(posedge clk);
        #1;
        // Check empty flag
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should be empty after reset");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should not be full after reset");
        end
        @(negedge clk);
        rst = 1;
        // Update expected state after reset
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        for (int i = 0; i < 4; i++) begin
            expected_mem[i] = '0;
        end
        @(posedge clk);
        // Write after reset
        write_check(8'h63, 1'b0);
        read_check(8'h63, 1'b1);

        // Test 8: Write pointer increment verification (wp_p1 = wp + 1)
        $display("Test 8: Write pointer increment verification");
        // Empty FIFO
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should be empty before pointer increment test");
        end
        // Write 4 entries and track wp
        write_check(8'h71, 1'b0); // wp: 0->1
        write_check(8'h72, 1'b0); // wp: 1->2
        write_check(8'h73, 1'b0); // wp: 2->3
        write_check(8'h74, 1'b1); // wp: 3->0, full
        // Read all back to verify correct order (implicitly checks wp increment)
        read_check(8'h71, 1'b0);
        read_check(8'h72, 1'b0);
        read_check(8'h73, 1'b0);
        read_check(8'h74, 1'b1);

        // Test 9: Concurrent write and read (write dominates? spec says write when we=1 and not full)
        // Actually, spec doesn't specify concurrent behavior, but we can test write while re is also asserted
        $display("Test 9: Write with simultaneous read enable");
        // Write one entry
        write_check(8'h81, 1'b0);
        // Now try to write and read simultaneously
        @(negedge clk);
        din = 8'h82;
        we = 1;
        re = 1;
        // Expected: write should happen (wp increments), read should happen (rp increments)
        // Update expected state
        expected_mem[expected_wp] = 8'h82;
        expected_wp = expected_wp + 2'b01;
        expected_rp = expected_rp + 2'b01;
        // Since wp and rp both increment, they remain equal if they were equal before?
        // Before: wp=1, rp=0, gb=0
        // After write: wp=2, rp=0
        // After read: wp=2, rp=1
        // So not full, not empty
        @(posedge clk);
        #1;
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Full flag should be 0 after simultaneous write/read");
        end
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Empty flag should be 0 after simultaneous write/read");
        end
        @(negedge clk);
        we = 0;
        re = 0;
        @(posedge clk);
        // Read remaining entries
        read_check(8'h82, 1'b1); // Should read the newly written data

        // Test 10: Write data width boundary values
        $display("Test 10: Write data width boundary values");
        write_check({DW{1'b1}}, 1'b0);  // All ones
        write_check({DW{1'b0}}, 1'b0);  // All zeros
        write_check(8'hAA, 1'b0);       // Alternating pattern
        write_check(8'h55, 1'b1);       // Alternating pattern
        read_check({DW{1'b1}}, 1'b0);
        read_check({DW{1'b0}}, 1'b0);
        read_check(8'hAA, 1'b0);
        read_check(8'h55, 1'b1);

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

endmodule
