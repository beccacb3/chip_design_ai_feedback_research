`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;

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

    // Clock generation
    always #5 clk = ~clk;

    // Test control
    initial begin
        // Initialize signals
        clk = 0;
        rst = 1;
        clr = 0;
        din = 0;
        we  = 0;
        re  = 0;

        // Wait for a few clock cycles to stabilize
        repeat(5) @(posedge clk);

        // Run the test scenarios
        test_reset_asserted();
        test_reset_asserted_with_we();
        test_reset_asserted_with_re();

        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check FIFO is in default state
    task automatic check_default_state(string scenario);
        // Check empty flag
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: empty flag is %b, expected 1", scenario, empty); end
        end
        // Check full flag
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: full flag is %b, expected 0", scenario, full); end
        end
    endtask

    // Task to perform a write operation
    // Drives we=1 before posedge clk so DUT samples it, then deasserts after
    task automatic do_write(input logic [DW:1] data);
        @(negedge clk);
        din = data;
        we  = 1;
        re  = 0;
        @(posedge clk);   // DUT samples we=1 here
        @(negedge clk);
        we  = 0;
    endtask

    // Task to perform a read operation
    // Drives re=1 before posedge clk so DUT samples it, then deasserts after
    task automatic do_read();
        @(negedge clk);
        re  = 1;
        we  = 0;
        @(posedge clk);   // DUT samples re=1 here
        @(negedge clk);
        re  = 0;
    endtask

    // Scenario 1: reset_asserted
    task automatic test_reset_asserted();
        string scenario = "reset_asserted";

        // First, write some data to make FIFO non-empty
        do_write(8'hAA);
        do_write(8'hBB);

        // Verify FIFO is not empty before reset
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: FIFO should not be empty before reset", scenario); end
        end

        // Assert reset (active low)
        @(negedge clk);
        rst = 0;
        @(posedge clk);
        // Check default state while reset is asserted
        check_default_state(scenario);

        // De-assert reset
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        // Check default state after reset de-assertion
        check_default_state(scenario);

        // Verify we can write after reset
        do_write(8'h55);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: FIFO should not be empty after write following reset", scenario); end
        end
    endtask

    // Scenario 2: reset_asserted_with_we
    task automatic test_reset_asserted_with_we();
        string scenario = "reset_asserted_with_we";

        // Write some data first
        do_write(8'h11);
        do_write(8'h22);

        // Assert reset while write enable is active
        @(negedge clk);
        we  = 1;
        din = 8'h33;
        rst = 0;
        @(posedge clk);
        // Check default state while reset is asserted with we active
        check_default_state(scenario);

        // De-assert reset
        @(negedge clk);
        rst = 1;
        we  = 0;
        @(posedge clk);
        // Check default state after reset
        check_default_state(scenario);

        // Verify FIFO is empty and can accept new data
        do_write(8'h44);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: FIFO should not be empty after write following reset with we", scenario); end
        end
    endtask

    // Scenario 3: reset_asserted_with_re
    task automatic test_reset_asserted_with_re();
        string scenario = "reset_asserted_with_re";

        // Write some data first
        do_write(8'h77);
        do_write(8'h88);

        // Assert reset while read enable is active
        @(negedge clk);
        re  = 1;
        rst = 0;
        @(posedge clk);
        // Check default state while reset is asserted with re active
        check_default_state(scenario);

        // De-assert reset
        @(negedge clk);
        rst = 1;
        re  = 0;
        @(posedge clk);
        // Check default state after reset
        check_default_state(scenario);

        // Verify FIFO is empty and can accept new data
        do_write(8'h99);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: FIFO should not be empty after write following reset with re", scenario); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_CLEAR_OPERATION =====
// Testbench for REQ_CLEAR_OPERATION
// Verifies that clr resets wp, rp, gb to 0, making FIFO empty and ready.
module tb_REQ_CLEAR_OPERATION;
    reg __req_done = 1'b0;

    // DUT parameters and signals
    localparam DW = 8;
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Instantiate DUT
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

    // Clock generation: 10 time units period
    always #5 clk = ~clk;

    // Task: Apply reset (active-low)
    task automatic apply_reset();
        rst = 1'b0;          // Assert reset
        repeat (2) @(posedge clk);
        rst = 1'b1;          // Deassert reset
        @(posedge clk);
    endtask

    // Task: Wait for a number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task: Write data to FIFO
    task automatic write_fifo(input logic [DW:1] data);
        we = 1'b1;
        din = data;
        @(posedge clk);
        we = 1'b0;
    endtask

    // Task: Read data from FIFO
    task automatic read_fifo(output logic [DW:1] data);
        re = 1'b1;
        @(posedge clk);
        re = 1'b0;
        data = dout;
    endtask

    // Task: Check empty flag
    task automatic check_empty(input logic expected, input string scenario);
        if (empty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: empty expected %b, got %b", scenario, expected, empty); end
        end
    endtask

    // Task: Check full flag
    task automatic check_full(input logic expected, input string scenario);
        if (full !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: full expected %b, got %b", scenario, expected, full); end
        end
    endtask

    // Task: Check dout value
    task automatic check_dout(input logic [DW:1] expected, input string scenario);
        if (dout !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: dout expected %h, got %h", scenario, expected, dout); end
        end
    endtask

    // Task: Assert clear and wait for DUT to update
    task automatic assert_clear();
        clr = 1'b1;
        @(posedge clk);
        clr = 1'b0;
        @(posedge clk);  // Wait for DUT outputs to reflect cleared state
    endtask

    // Task: Verify FIFO is in default state (empty, wp=0, rp=0, gb=0)
    // We can only observe empty flag and behavior. After clear, empty should be 1.
    // We also check that a write followed by a read works correctly, implying pointers reset.
    task automatic verify_clear_state(input string scenario);
        logic [DW:1] rd_data;
        // After clear, FIFO should be empty
        check_empty(1'b1, scenario);
        check_full(1'b0, scenario);
        // Write one value and read it back to confirm pointers are at 0
        write_fifo(8'hA5);
        check_empty(1'b0, scenario);
        read_fifo(rd_data);
        check_dout(8'hA5, scenario);
        check_empty(1'b1, scenario);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;          // Start with reset asserted (active-low)
        clr = 1'b0;
        din = '0;
        we = 1'b0;
        re = 1'b0;

        // Hold reset for a few cycles to ensure DUT initializes properly
        repeat (3) @(posedge clk);
        rst = 1'b1;          // Release reset
        @(posedge clk);

        // Verify post-reset state: FIFO should be empty
        check_empty(1'b1, "post_reset");
        check_full(1'b0, "post_reset");

        // =============================================
        // Scenario 1: clear_asserted
        // =============================================
        begin
            // Fill FIFO partially
            write_fifo(8'h11);
            write_fifo(8'h22);
            // Assert clear
            assert_clear();
            // Verify FIFO is cleared
            verify_clear_state("clear_asserted");
        end

        // =============================================
        // Scenario 2: clear_asserted_with_we
        // =============================================
        begin
            // Fill FIFO partially
            write_fifo(8'h33);
            write_fifo(8'h44);
            // Assert clear while we is also asserted
            we = 1'b1;
            din = 8'hFF;
            clr = 1'b1;
            @(posedge clk);
            clr = 1'b0;
            we = 1'b0;
            @(posedge clk);  // Wait for DUT outputs to reflect cleared state
            // Verify FIFO is cleared (clear should override write)
            verify_clear_state("clear_asserted_with_we");
        end

        // =============================================
        // Scenario 3: clear_asserted_with_re
        // =============================================
        begin
            // Fill FIFO partially
            write_fifo(8'h55);
            write_fifo(8'h66);
            // Assert clear while re is also asserted
            re = 1'b1;
            clr = 1'b1;
            @(posedge clk);
            clr = 1'b0;
            re = 1'b0;
            @(posedge clk);  // Wait for DUT outputs to reflect cleared state
            // Verify FIFO is cleared (clear should override read)
            verify_clear_state("clear_asserted_with_re");
        end

        // =============================================
        // Additional corner: clear when FIFO is full
        // =============================================
        begin
            // Fill FIFO completely
            write_fifo(8'h01);
            write_fifo(8'h02);
            write_fifo(8'h03);
            write_fifo(8'h04);
            check_full(1'b1, "full_before_clear_full");
            // Assert clear
            assert_clear();
            // Verify FIFO is cleared
            verify_clear_state("clear_when_full");
        end

        // =============================================
        // Additional corner: clear when FIFO is empty
        // =============================================
        begin
            // FIFO is already empty from previous test
            check_empty(1'b1, "empty_before_clear_empty");
            // Assert clear
            assert_clear();
            // Verify FIFO remains empty and functional
            verify_clear_state("clear_when_empty");
        end

        // =============================================
        // Additional corner: clear during consecutive cycles
        // =============================================
        begin
            write_fifo(8'h77);
            // Assert clear for two cycles
            clr = 1'b1;
            @(posedge clk);
            @(posedge clk);
            clr = 1'b0;
            @(posedge clk);  // Wait for DUT outputs to reflect cleared state
            verify_clear_state("clear_two_cycles");
        end

        // All tests passed
        $display("PASS: [REQ_CLEAR_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;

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
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Task to wait for specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to initialize DUT and expected state
    task automatic init_dut();
        // Start with stable values
        clk = 0;
        rst = 1;
        clr = 0;
        din = '0;
        we  = 0;
        re  = 0;

        // Apply reset synchronously
        @(posedge clk);
        rst = 0;  // Assert active-low reset
        @(posedge clk);
        @(posedge clk);
        rst = 1;  // De-assert reset
        @(posedge clk);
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Attempting to write when FIFO is full"); end
        end

        // Drive write on negedge to avoid races
        @(negedge clk);
        din = data;
        we  = 1;
        re  = 0;

        // Wait for DUT to sample on posedge
        @(posedge clk);

        // Update expected state AFTER the posedge where DUT samples
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01; // 2-bit wrap-around

        // Check if this write makes FIFO full
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b1;
        end

        // Wait a full cycle for outputs to settle
        wait_cycles(1);

        // Check full flag
        if (full !== expect_full_after) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Full flag mismatch. Expected %b, got %b",
                   expect_full_after, full); end
        end

        // Check empty flag (should never be empty after a write)
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Empty flag asserted after write operation"); end
        end

        // De-assert write enable
        @(negedge clk);
        we = 0;
        @(posedge clk);
        wait_cycles(1);
    endtask

    // Task to read and verify data
    task automatic read_check(input logic [DW:1] expected_data, input bit expect_empty_after);
        // Pre-read checks
        if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Attempting to read when FIFO is empty"); end
        end

        // Drive read on negedge to avoid races
        @(negedge clk);
        re = 1;
        we = 0;

        // Wait for DUT to sample on posedge
        @(posedge clk);

        // Update expected state AFTER the posedge where DUT samples
        expected_rp = expected_rp + 2'b01; // 2-bit wrap-around
        if (expected_rp == expected_wp) begin
            expected_gb = 1'b0;
        end

        // Wait a full cycle for outputs to settle
        wait_cycles(1);

        // Check data output
        if (dout !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Read data mismatch. Expected %h, got %h",
                   expected_data, dout); end
        end

        // Check empty flag
        if (empty !== expect_empty_after) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Empty flag mismatch. Expected %b, got %b",
                   expect_empty_after, empty); end
        end

        // Check full flag (should never be full after a read)
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Full flag asserted after read operation"); end
        end

        // De-assert read enable
        @(negedge clk);
        re = 0;
        @(posedge clk);
        wait_cycles(1);
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_WRITE_OPERATION tests...");

        // Initialize
        init_dut();

        // Verify initial empty state
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should be empty after reset"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should not be full after reset"); end
        end

        // Test 1: write_when_not_full - Write single data when FIFO is empty
        $display("Test 1: write_when_not_full");
        write_check(8'hA5, 1'b0); // Write A5, expect not full
        // Verify by reading back
        read_check(8'hA5, 1'b1); // Read A5, expect empty after

        // Test 2: write_to_first_slot - Verify first slot (wp=0) is written correctly
        $display("Test 2: write_to_first_slot");
        // FIFO should be empty now
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should be empty before first slot test"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should be full after 4 writes"); end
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
        write_check(8'hCC, 1'b0); // Should go to slot 2
        read_check(8'hCC, 1'b1); // Read CC back
        // Write 4 more to test wrap
        write_check(8'hD1, 1'b0); // wp=3
        write_check(8'hD2, 1'b0); // wp=0 (wrapped)
        write_check(8'hD3, 1'b0); // wp=1
        write_check(8'hD4, 1'b1); // wp=2, full
        // Read all back
        read_check(8'hD1, 1'b0);
        read_check(8'hD2, 1'b0);
        read_check(8'hD3, 1'b0);
        read_check(8'hD4, 1'b1);

        // Test 5: Write when full should be prevented
        $display("Test 5: Write when full prevention check");
        // Fill FIFO
        write_check(8'hE1, 1'b0);
        write_check(8'hE2, 1'b0);
        write_check(8'hE3, 1'b0);
        write_check(8'hE4, 1'b1);
        // Attempt write when full - should not change state
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should be full before write-when-full test"); end
        end
        // Try to write while full (we=1, but full=1 should prevent write)
        @(negedge clk);
        din = 8'hFF;
        we = 1;
        re = 0;
        @(posedge clk);
        wait_cycles(1);
        // Check that full remains asserted
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Full flag should remain asserted when writing to full FIFO"); end
        end
        // Check that empty is not asserted
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Empty flag should not be asserted when FIFO is full"); end
        end
        @(negedge clk);
        we = 0;
        @(posedge clk);
        wait_cycles(1);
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
        wait_cycles(1);
        // Check empty flag
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should be empty after clear"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should not be full after clear"); end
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
        wait_cycles(1);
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
        wait_cycles(1);
        // Check empty flag
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should be empty after reset"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should not be full after reset"); end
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
        wait_cycles(1);
        // Write after reset
        write_check(8'h63, 1'b0);
        read_check(8'h63, 1'b1);

        // Test 8: Write pointer increment verification (wp_p1 = wp + 1)
        $display("Test 8: Write pointer increment verification");
        // Empty FIFO
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] FIFO should be empty before pointer increment test"); end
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

        // Test 9: Concurrent write and read
        $display("Test 9: Write with simultaneous read enable");
        // Write one entry
        write_check(8'h81, 1'b0);
        // Now try to write and read simultaneously
        @(negedge clk);
        din = 8'h82;
        we = 1;
        re = 1;
        @(posedge clk);
        // Update expected state AFTER posedge
        expected_mem[expected_wp] = 8'h82;
        expected_wp = expected_wp + 2'b01;
        expected_rp = expected_rp + 2'b01;
        wait_cycles(1);
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Full flag should be 0 after simultaneous write/read"); end
        end
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Empty flag should be 0 after simultaneous write/read"); end
        end
        @(negedge clk);
        we = 0;
        re = 0;
        @(posedge clk);
        wait_cycles(1);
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;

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

    // Testbench expected state tracking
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
        // Assert active-low reset for at least two clock cycles
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;
        repeat (2) @(posedge clk);

        // De-assert reset
        rst = 1'b1;
        // Wait one full cycle for registers to update and outputs to settle
        @(posedge clk);

        // After reset, FIFO should be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] After reset, empty flag not asserted"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] After reset, full flag asserted"); end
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

    // Read one data word from the FIFO and return the data read.
    // The data is sampled on the same posedge where re is asserted,
    // before rp increments in the DUT.
    task automatic read_fifo(output logic [DW:1] data_out);
        logic [1:0] rp_before_read;
        // Wait until FIFO is not empty
        while (empty) @(posedge clk);
        // Capture the read pointer before the read edge
        rp_before_read = expected_rp;
        // Assert re and sample dout on the same edge
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        // Sample dout at the edge where re was sampled by DUT
        data_out = dout;
        re = 1'b0;
        // Update expected state after the read
        expected_rp = expected_rp + 2'b01;
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b0;
        end
        expected_full  = (expected_wp == expected_rp) && expected_gb;
        expected_empty = (expected_wp == expected_rp) && !expected_gb;
    endtask

    // Check DUT outputs against expected state
    task automatic check_outputs(input string scenario);
        if (full !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: full flag mismatch. Expected %b, got %b",
                   scenario, expected_full, full); end
        end
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: empty flag mismatch. Expected %b, got %b",
                   scenario, expected_empty, empty); end
        end
    endtask

    // -----------------------------------------------------------------------
    // Test scenarios
    // -----------------------------------------------------------------------

    // Scenario: read_when_not_empty
    task automatic test_read_when_not_empty();
        string scenario = "read_when_not_empty";
        logic [DW:1] read_data;
        $display("Running: %s", scenario);
        do_reset();

        // Write two data words
        write_fifo(8'hA5);
        write_fifo(8'h5A);

        // Read first word
        read_fifo(read_data);
        if (read_data !== 8'hA5) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: First read data mismatch. Expected %0h, got %0h",
                   scenario, 8'hA5, read_data); end
        end
        check_outputs(scenario);

        // Read second word
        read_fifo(read_data);
        if (read_data !== 8'h5A) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Second read data mismatch. Expected %0h, got %0h",
                   scenario, 8'h5A, read_data); end
        end
        check_outputs(scenario);

        // FIFO should now be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: FIFO not empty after reading all data", scenario); end
        end
        $display("PASS: %s", scenario);
    endtask

    // Scenario: read_from_first_slot
    task automatic test_read_from_first_slot();
        string scenario = "read_from_first_slot";
        logic [DW:1] read_data;
        $display("Running: %s", scenario);
        do_reset();

        // Write one word (goes to slot 0)
        write_fifo(8'h11);

        // Read it back
        read_fifo(read_data);
        if (read_data !== 8'h11) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Data from first slot mismatch. Expected %0h, got %0h",
                   scenario, 8'h11, read_data); end
        end
        check_outputs(scenario);

        // Verify rp incremented to 1
        if (expected_rp !== 2'b01) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Read pointer not incremented correctly. Expected 1, got %0d",
                   scenario, expected_rp); end
        end
        $display("PASS: %s", scenario);
    endtask

    // Scenario: read_from_last_slot
    task automatic test_read_from_last_slot();
        string scenario = "read_from_last_slot";
        logic [DW:1] read_data;
        $display("Running: %s", scenario);
        do_reset();

        // Fill FIFO completely
        write_fifo(8'hAA);
        write_fifo(8'hBB);
        write_fifo(8'hCC);
        write_fifo(8'hDD);

        // Read three words to advance rp to slot 3
        read_fifo(read_data); // slot 0
        read_fifo(read_data); // slot 1
        read_fifo(read_data); // slot 2

        // Now rp should be 3, wp=0, gb=0. Slot 3 still contains 0xDD.
        // Read from slot 3
        read_fifo(read_data);
        if (read_data !== 8'hDD) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Data from last slot mismatch. Expected %0h, got %0h",
                   scenario, 8'hDD, read_data); end
        end
        check_outputs(scenario);

        // Verify rp wrapped to 0
        if (expected_rp !== 2'b00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Read pointer did not wrap to 0. Got %0d",
                   scenario, expected_rp); end
        end
        $display("PASS: %s", scenario);
    endtask

    // Scenario: read_when_full
    task automatic test_read_when_full();
        string scenario = "read_when_full";
        logic [DW:1] read_data;
        $display("Running: %s", scenario);
        do_reset();

        // Fill FIFO completely
        write_fifo(8'h01);
        write_fifo(8'h02);
        write_fifo(8'h03);
        write_fifo(8'h04);

        // Verify full
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: FIFO not full after 4 writes", scenario); end
        end

        // Read one word while full
        read_fifo(read_data);
        if (read_data !== 8'h01) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Read when full data mismatch. Expected %0h, got %0h",
                   scenario, 8'h01, read_data); end
        end
        check_outputs(scenario);

        // After one read, should not be full
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Full flag not cleared after read from full", scenario); end
        end
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Empty flag asserted after read from full", scenario); end
        end

        // Read remaining three words
        read_fifo(read_data);
        read_fifo(read_data);
        read_fifo(read_data);

        // Should be empty now
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: FIFO not empty after reading all data", scenario); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_FULL_FLAG =====
module tb_REQ_FULL_FLAG;
    reg __req_done = 1'b0;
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

    // Clock generation
    always #5 clk = ~clk;

    // Expected state tracking
    logic [DW:1] expected_mem [0:3];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic        expected_gb;
    logic        expected_full;
    logic        expected_empty;

    // Test data
    logic [DW:1] test_data [0:15];
    integer i;

    // Initialize test data
    initial begin
        for (i = 0; i < 16; i++) begin
            test_data[i] = i + 8'h10;
        end
    end

    // Task to reset the DUT and expected state
    task automatic reset_fifo();
        // Assert active-low reset for multiple cycles to ensure proper initialization
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;
        repeat (3) @(posedge clk);
        // Release reset
        rst = 1'b1;
        @(posedge clk);
        // Allow outputs to settle after reset release
        @(negedge clk);
        // Initialize expected state
        expected_wp   = 2'b00;
        expected_rp   = 2'b00;
        expected_gb   = 1'b0;
        expected_full = 1'b0;
        expected_empty = 1'b1;
        for (i = 0; i < 4; i++) begin
            expected_mem[i] = '0;
        end
    endtask

    // Task to clear the DUT and expected state
    task automatic clear_fifo();
        clr = 1'b1;
        @(posedge clk);
        clr = 1'b0;
        @(posedge clk);
        // Allow outputs to settle
        @(negedge clk);
        // Initialize expected state
        expected_wp   = 2'b00;
        expected_rp   = 2'b00;
        expected_gb   = 1'b0;
        expected_full = 1'b0;
        expected_empty = 1'b1;
        for (i = 0; i < 4; i++) begin
            expected_mem[i] = '0;
        end
    endtask

    // Task to perform a write operation and update expected state
    task automatic write_fifo(input logic [DW:1] data);
        // Check that FIFO is not full before writing
        if (expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Attempted to write to a full FIFO in testbench"); end
        end
        // Drive write on negedge to avoid races, sample on next posedge
        @(negedge clk);
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        @(posedge clk);
        we  = 1'b0;
        // Update expected state
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        // Check if this write makes the FIFO full
        if (expected_wp == expected_rp) begin
            expected_gb   = 1'b1;
            expected_full = 1'b1;
        end
        expected_empty = 1'b0;
    endtask

    // Task to perform a read operation and update expected state
    task automatic read_fifo();
        // Check that FIFO is not empty before reading
        if (expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Attempted to read from an empty FIFO in testbench"); end
        end
        // Drive read on negedge to avoid races, sample on next posedge
        @(negedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        re = 1'b0;
        // Update expected state
        expected_rp = expected_rp + 2'b01;
        // Check if this read makes the FIFO empty
        if (expected_wp == expected_rp) begin
            expected_gb    = 1'b0;
            expected_empty = 1'b1;
        end
        expected_full = 1'b0;
    endtask

    // Task to check full flag
    task automatic check_full_flag();
        // Add small delay to avoid delta-cycle races with DUT combinational outputs
        #1;
        if (full !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag mismatch. DUT full=%b, Expected full=%b", full, expected_full); end
        end
    endtask

    // Task to check empty flag
    task automatic check_empty_flag();
        // Add small delay to avoid delta-cycle races with DUT combinational outputs
        #1;
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Empty flag mismatch. DUT empty=%b, Expected empty=%b", empty, expected_empty); end
        end
    endtask

    // Task to check that write is ignored when full
    task automatic check_write_ignored_when_full(input logic [DW:1] data);
        logic [DW:1] prev_dout;
        logic        prev_full;
        logic        prev_empty;
        // Capture state before attempted write
        @(negedge clk);
        #1;
        prev_dout  = dout;
        prev_full  = full;
        prev_empty = empty;
        // Attempt write
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        @(posedge clk);
        we  = 1'b0;
        @(negedge clk);
        #1;
        // Check that full remains asserted
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag deasserted after write attempt to full FIFO"); end
        end
        // Check that empty remains deasserted
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Empty flag asserted after write attempt to full FIFO"); end
        end
        // Check that dout is unchanged (read pointer should not have moved)
        if (dout !== prev_dout) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] dout changed after write attempt to full FIFO"); end
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst = 1'b1; // Start with reset inactive to avoid x-propagation at time 0
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;

        // Apply reset
        reset_fifo();
        check_full_flag();
        check_empty_flag();

        // Test 1: Fill FIFO and verify full flag assertion
        $display("Test 1: Fill FIFO and verify full flag assertion");
        for (i = 0; i < 4; i++) begin
            write_fifo(test_data[i]);
            check_full_flag();
            check_empty_flag();
        end
        // After 4 writes, FIFO should be full
        if (expected_full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Expected full flag to be set after 4 writes"); end
        end
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] DUT full flag not set after 4 writes"); end
        end

        // Test 2: Attempt write to full FIFO (fifo_full_with_write_attempt)
        $display("Test 2: Attempt write to full FIFO");
        check_write_ignored_when_full(test_data[4]);

        // Test 3: Read one element, verify full deasserts
        $display("Test 3: Read one element, verify full deasserts");
        read_fifo();
        check_full_flag();
        check_empty_flag();
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag not deasserted after read from full FIFO"); end
        end

        // Test 4: Write one element, verify full asserts again
        $display("Test 4: Write one element, verify full asserts again");
        write_fifo(test_data[5]);
        check_full_flag();
        check_empty_flag();
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag not asserted after write to fill FIFO again"); end
        end

        // Test 5: Clear FIFO and verify full deasserts
        $display("Test 5: Clear FIFO and verify full deasserts");
        clear_fifo();
        check_full_flag();
        check_empty_flag();
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag not deasserted after clear"); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Empty flag not asserted after clear"); end
        end

        // Test 6: Reset and refill to verify full flag after reset
        $display("Test 6: Reset and refill to verify full flag after reset");
        reset_fifo();
        check_full_flag();
        check_empty_flag();
        for (i = 0; i < 4; i++) begin
            write_fifo(test_data[i+6]);
            check_full_flag();
            check_empty_flag();
        end
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag not asserted after refill post-reset"); end
        end

        // Test 7: Read all elements, verify full stays deasserted
        $display("Test 7: Read all elements, verify full stays deasserted");
        for (i = 0; i < 4; i++) begin
            read_fifo();
            check_full_flag();
            check_empty_flag();
            if (full !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag asserted during readout"); end
            end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Empty flag not asserted after reading all elements"); end
        end

        // Test 8: Write-read-write sequence to verify full flag transitions
        $display("Test 8: Write-read-write sequence to verify full flag transitions");
        clear_fifo();
        // Write 2
        write_fifo(test_data[10]);
        write_fifo(test_data[11]);
        check_full_flag();
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag asserted prematurely after 2 writes"); end
        end
        // Read 1
        read_fifo();
        check_full_flag();
        // Write 2 more (should become full)
        write_fifo(test_data[12]);
        write_fifo(test_data[13]);
        check_full_flag();
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag not asserted after write sequence"); end
        end

        // Test 9: Multiple write attempts to full FIFO
        $display("Test 9: Multiple write attempts to full FIFO");
        for (i = 0; i < 3; i++) begin
            check_write_ignored_when_full(test_data[14+i]);
        end

        // Test 10: Verify full flag after clear during full state
        $display("Test 10: Verify full flag after clear during full state");
        clear_fifo();
        check_full_flag();
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag not deasserted after clear from full state"); end
        end

        $display("ALL TESTS PASSED");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_EMPTY_FLAG =====
module tb_REQ_EMPTY_FLAG;
    reg __req_done = 1'b0;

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

    // Testbench control
    logic [DW:1] expected_data [0:3];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic        expected_gb;
    logic        expected_empty;
    logic        expected_full;
    int          fifo_count; // number of valid entries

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

    // Clock generation
    always #5 clk = ~clk;

    // Task to apply reset
    task automatic apply_reset();
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;
        @(posedge clk);
        @(posedge clk);
        rst = 1'b1;
        @(posedge clk);
        // Initialize expected state after reset
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        fifo_count     = 0;
    endtask

    // Task to apply clear
    task automatic apply_clear();
        @(posedge clk);
        clr = 1'b1;
        @(posedge clk);
        clr = 1'b0;
        @(posedge clk);
        // Initialize expected state after clear
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        fifo_count     = 0;
    endtask

    // Task to perform a write operation
    // Returns after the write has been sampled by the DUT and outputs are stable
    task automatic do_write(input logic [DW:1] data);
        @(posedge clk);
        we  = 1'b1;
        re  = 1'b0;
        din = data;
        @(posedge clk);
        we  = 1'b0;
        // Update expected state immediately (models what DUT will do on this edge)
        expected_data[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        if (expected_wp == expected_rp)
            expected_gb = 1'b1;
        fifo_count = fifo_count + 1;
        expected_empty = 1'b0;
        expected_full  = (fifo_count == 4) ? 1'b1 : 1'b0;
        // Wait one more cycle for DUT outputs to settle after the write edge
        @(posedge clk);
    endtask

    // Task to perform a read operation
    // Returns after the read has been sampled by the DUT and outputs are stable
    task automatic do_read();
        @(posedge clk);
        re  = 1'b1;
        we  = 1'b0;
        @(posedge clk);
        re  = 1'b0;
        // Update expected state immediately (models what DUT will do on this edge)
        expected_rp = expected_rp + 2'b01;
        if (expected_gb == 1'b1)
            expected_gb = 1'b0;
        fifo_count = fifo_count - 1;
        expected_full  = 1'b0;
        expected_empty = (fifo_count == 0) ? 1'b1 : 1'b0;
        // Wait one more cycle for DUT outputs to settle after the read edge
        @(posedge clk);
    endtask

    // Task to check empty flag
    task automatic check_empty();
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Empty flag mismatch. Expected %b, got %b at time %t",
                   expected_empty, empty, $time); end
        end
    endtask

    // Task to check full flag
    task automatic check_full();
        if (full !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Full flag mismatch. Expected %b, got %b at time %t",
                   expected_full, full, $time); end
        end
    endtask

    // Task to check dout after read
    task automatic check_dout(input logic [DW:1] expected_val);
        if (dout !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Data output mismatch. Expected %h, got %h at time %t",
                   expected_val, dout, $time); end
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        // Apply reset first
        apply_reset();
        check_empty();

        // ------------------------------------------------------------
        // Scenario 1: fifo_is_empty
        // Verify that after reset, the FIFO is empty.
        // Also verify that after writing and reading back all entries,
        // the FIFO becomes empty again.
        // ------------------------------------------------------------
        $display("Running scenario: fifo_is_empty");

        // Check empty after reset (already done)
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO not empty after reset."); end
        end

        // Write one entry, then read it back. FIFO should become empty.
        do_write(8'hA5);
        check_empty(); // should be 0 (not empty)
        do_read();
        check_dout(8'hA5);
        check_empty(); // should be 1 (empty)
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO not empty after writing and reading one entry."); end
        end

        // Write four entries, then read all four. FIFO should become empty.
        for (int i = 0; i < 4; i++) begin
            do_write(8'h10 + i);
        end
        check_empty(); // should be 0 (not empty)
        for (int i = 0; i < 4; i++) begin
            do_read();
            check_dout(8'h10 + i);
        end
        check_empty(); // should be 1 (empty)
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO not empty after writing and reading four entries."); end
        end

        // Verify that after clear, FIFO is empty
        do_write(8'hFF);
        apply_clear();
        check_empty();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO not empty after clear."); end
        end

        // ------------------------------------------------------------
        // Scenario 2: fifo_empty_with_read_attempt
        // Verify that reading from an empty FIFO does not corrupt the
        // empty flag or the internal state, and that the empty flag
        // remains asserted.
        // ------------------------------------------------------------
        $display("Running scenario: fifo_empty_with_read_attempt");

        // Ensure FIFO is empty
        apply_reset();
        check_empty();

        // Attempt a read while empty
        @(posedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        re = 1'b0;
        @(posedge clk);
        // According to spec, read when empty should be ignored.
        // Expected state should remain unchanged (empty).
        check_empty();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Empty flag deasserted after read attempt on empty FIFO."); end
        end

        // Write one entry, read it, then attempt another read.
        do_write(8'h3C);
        do_read();
        check_dout(8'h3C);
        check_empty(); // should be 1

        // Attempt read on empty FIFO again
        @(posedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        re = 1'b0;
        @(posedge clk);
        check_empty();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Empty flag deasserted after second read attempt on empty FIFO."); end
        end

        // Verify that after the invalid read, a subsequent write/read cycle works correctly
        do_write(8'h5A);
        check_empty(); // should be 0
        do_read();
        check_dout(8'h5A);
        check_empty(); // should be 1
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO not empty after recovery from invalid read."); end
        end

        // ------------------------------------------------------------
        // Additional corner: Verify empty flag behavior when gray bit is cleared on read
        // Write until full, then read until empty, checking empty at each step.
        // ------------------------------------------------------------
        $display("Running additional corner: full to empty transition");

        apply_reset();
        // Write 4 entries
        for (int i = 0; i < 4; i++) begin
            do_write(8'hA0 + i);
        end
        check_full();
        check_empty(); // should be 0

        // Read 4 entries, checking empty flag after each read
        for (int i = 0; i < 4; i++) begin
            do_read();
            check_dout(8'hA0 + i);
            if (i < 3) begin
                if (empty !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Empty flag asserted prematurely during readout."); end
                end
            end else begin
                if (empty !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Empty flag not asserted after reading last entry."); end
                end
            end
        end

        // All checks passed
        $display("PASS: [REQ_EMPTY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_GRAY_BIT_MANAGEMENT =====
module tb_REQ_GRAY_BIT_MANAGEMENT;
    reg __req_done = 1'b0;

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

    // Clock generation: 10 time units period
    always #5 clk = ~clk;

    // Task to apply reset (active-low)
    // Holds rst low for 2 full clock cycles, then deasserts away from posedge
    task automatic apply_reset();
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;
        repeat (2) @(posedge clk);
        // Deassert reset on negedge to avoid race with DUT sampling
        @(negedge clk);
        rst = 1'b1;
        @(posedge clk);
    endtask

    // Task to apply clear
    task automatic apply_clear();
        @(negedge clk);
        clr = 1'b1;
        @(posedge clk);
        @(negedge clk);
        clr = 1'b0;
        @(posedge clk);
    endtask

    // Task to write a single data word
    task automatic write_word(input logic [DW:1] data);
        @(negedge clk);
        we  = 1'b1;
        re  = 1'b0;
        din = data;
        @(posedge clk);
        @(negedge clk);
        we  = 1'b0;
        din = '0;
        @(posedge clk);
    endtask

    // Task to read a single data word
    task automatic read_word();
        @(negedge clk);
        we  = 1'b0;
        re  = 1'b1;
        @(posedge clk);
        @(negedge clk);
        re  = 1'b0;
        @(posedge clk);
    endtask

    // Task to perform a simultaneous write and read
    task automatic write_and_read(input logic [DW:1] data);
        @(negedge clk);
        we  = 1'b1;
        re  = 1'b1;
        din = data;
        @(posedge clk);
        @(negedge clk);
        we  = 1'b0;
        re  = 1'b0;
        din = '0;
        @(posedge clk);
    endtask

    // Helper function to check full/empty flags
    function automatic void check_flags(input logic exp_full, input logic exp_empty);
        if (full !== exp_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] full flag mismatch. Expected %b, got %b", exp_full, full); end
        end
        if (empty !== exp_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] empty flag mismatch. Expected %b, got %b", exp_empty, empty); end
        end
    endfunction

    // Main test sequence
    initial begin
        // Initialize all inputs: start with reset asserted (active-low)
        clk = 1'b0;
        rst = 1'b0;  // Assert reset immediately
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;

        // Hold reset asserted for a few cycles, then release
        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 1'b1;
        @(posedge clk);

        // After reset, FIFO should be empty
        check_flags(1'b0, 1'b1);

        // ============================================================
        // Scenario: gray_bit_cleared_on_reset
        // ============================================================
        // Fill FIFO completely to set gray bit (full condition)
        write_word(8'hA1);
        write_word(8'hA2);
        write_word(8'hA3);
        write_word(8'hA4);
        // Now FIFO should be full
        check_flags(1'b1, 1'b0);

        // Apply reset
        apply_reset();
        // After reset, FIFO should be empty (gray bit cleared)
        check_flags(1'b0, 1'b1);

        // ============================================================
        // Scenario: gray_bit_cleared_on_clear
        // ============================================================
        // Fill FIFO completely again
        write_word(8'hB1);
        write_word(8'hB2);
        write_word(8'hB3);
        write_word(8'hB4);
        // Now FIFO should be full
        check_flags(1'b1, 1'b0);

        // Apply clear
        apply_clear();
        // After clear, FIFO should be empty (gray bit cleared)
        check_flags(1'b0, 1'b1);

        // ============================================================
        // Scenario: gray_bit_cleared_on_read
        // ============================================================
        // Fill FIFO completely to set gray bit
        write_word(8'hC1);
        write_word(8'hC2);
        write_word(8'hC3);
        write_word(8'hC4);
        // Now FIFO should be full
        check_flags(1'b1, 1'b0);

        // Read one word: this should clear the gray bit
        // (wp != rp after read, so not full, not empty)
        read_word();
        check_flags(1'b0, 1'b0);

        // Read remaining three words to empty the FIFO
        read_word();
        read_word();
        read_word();
        // Now FIFO should be empty (gray bit should be 0)
        check_flags(1'b0, 1'b1);

        // ============================================================
        // Additional check: gray bit behavior during wrap-around
        // ============================================================
        // Write 4 words, read 2, write 2 more to test wrap-around
        // and verify gray bit is set correctly on full condition
        write_word(8'hD1);
        write_word(8'hD2);
        write_word(8'hD3);
        write_word(8'hD4);
        check_flags(1'b1, 1'b0); // full

        read_word();
        read_word();
        check_flags(1'b0, 1'b0); // not full, not empty

        write_word(8'hD5);
        write_word(8'hD6);
        // Should be full again (gray bit set)
        check_flags(1'b1, 1'b0);

        // Read all to empty
        read_word();
        read_word();
        read_word();
        read_word();
        check_flags(1'b0, 1'b1); // empty

        // ============================================================
        // Additional check: simultaneous write/read when full
        // ============================================================
        // Fill FIFO
        write_word(8'hE1);
        write_word(8'hE2);
        write_word(8'hE3);
        write_word(8'hE4);
        check_flags(1'b1, 1'b0); // full

        // Simultaneous write and read when full:
        // After this operation, FIFO should still be full
        // (one out, one in, pointers advance but stay equal, gray bit remains set)
        write_and_read(8'hE5);
        check_flags(1'b1, 1'b0); // still full

        // Read all to empty
        read_word();
        read_word();
        read_word();
        read_word();
        check_flags(1'b0, 1'b1); // empty

        // ============================================================
        // Additional check: simultaneous write/read when empty
        // ============================================================
        // FIFO is empty now
        // Simultaneous write and read when empty:
        // After this operation, FIFO should still be empty
        // (one in, one out, pointers advance but stay equal, gray bit remains 0)
        write_and_read(8'hF1);
        check_flags(1'b0, 1'b1); // still empty

        // All checks passed
        $display("PASS: [REQ_GRAY_BIT_MANAGEMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module fifo4_combined_tb;
    tb_REQ_ASYNC_RESET u_REQ_ASYNC_RESET();
    tb_REQ_CLEAR_OPERATION u_REQ_CLEAR_OPERATION();
    tb_REQ_WRITE_OPERATION u_REQ_WRITE_OPERATION();
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_FULL_FLAG u_REQ_FULL_FLAG();
    tb_REQ_EMPTY_FLAG u_REQ_EMPTY_FLAG();
    tb_REQ_GRAY_BIT_MANAGEMENT u_REQ_GRAY_BIT_MANAGEMENT();

    initial begin
        wait (u_REQ_ASYNC_RESET.__req_done && u_REQ_CLEAR_OPERATION.__req_done && u_REQ_WRITE_OPERATION.__req_done && u_REQ_READ_OPERATION.__req_done && u_REQ_FULL_FLAG.__req_done && u_REQ_EMPTY_FLAG.__req_done && u_REQ_GRAY_BIT_MANAGEMENT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
