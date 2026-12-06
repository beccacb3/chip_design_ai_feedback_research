// Testbench for REQ_RESET requirement
// Verifies active-low reset behavior for write and read domains
module tb_REQ_RESET;

    // DUT parameters
    parameter W = 8;
    parameter DP = 4;
    parameter WR_FAST = 1;
    parameter RD_FAST = 1;
    parameter AW = 2;  // DP=4 => AW=2

    // Testbench signals
    reg             wr_clk;
    reg             wr_reset_n;
    reg             wr_en;
    reg  [W-1:0]    wr_data;
    wire            full;
    wire            afull;
    reg             rd_clk;
    reg             rd_reset_n;
    reg             rd_en;
    wire            empty;
    wire            aempty;
    wire [W-1:0]    rd_data;

    // Clock generation
    // Write clock: 100MHz (10ns period)
    always #5 wr_clk = ~wr_clk;
    // Read clock: 75MHz (13.33ns period) - asynchronous
    always #6.667 rd_clk = ~rd_clk;

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST)
    ) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );

    // Task: Apply write reset
    task automatic apply_write_reset();
        @(negedge wr_clk);
        wr_reset_n = 1'b0;
        wr_en = 1'b0;
        wr_data = {W{1'b0}};
        @(negedge wr_clk);
        @(negedge wr_clk);
    endtask

    // Task: Release write reset
    task automatic release_write_reset();
        @(negedge wr_clk);
        wr_reset_n = 1'b1;
        @(negedge wr_clk);
        @(negedge wr_clk);
    endtask

    // Task: Apply read reset
    task automatic apply_read_reset();
        @(negedge rd_clk);
        rd_reset_n = 1'b0;
        rd_en = 1'b0;
        @(negedge rd_clk);
        @(negedge rd_clk);
    endtask

    // Task: Release read reset
    task automatic release_read_reset();
        @(negedge rd_clk);
        rd_reset_n = 1'b1;
        @(negedge rd_clk);
        @(negedge rd_clk);
    endtask

    // Task: Write one word into FIFO
    task automatic write_word(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1'b1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 1'b0;
        wr_data = {W{1'b0}};
    endtask

    // Task: Read one word from FIFO
    task automatic read_word();
        @(negedge rd_clk);
        rd_en = 1'b1;
        @(negedge rd_clk);
        rd_en = 1'b0;
    endtask

    // Task: Wait for specified number of write clock cycles
    task automatic wait_wr_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(negedge wr_clk);
        end
    endtask

    // Task: Wait for specified number of read clock cycles
    task automatic wait_rd_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(negedge rd_clk);
        end
    endtask

    // Task: Check write domain reset state
    task automatic check_write_reset_state();
        // After write reset, full should be 0 (not full)
        // afull should be 0 (not almost full)
        // Write pointer should be at 0, so FIFO should be empty from write perspective
        @(negedge wr_clk);
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] After write reset, full should be 0, got %b", full);
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] After write reset, afull should be 0, got %b", afull);
        end
    endtask

    // Task: Check read domain reset state
    task automatic check_read_reset_state();
        // After read reset, empty should be 1 (empty)
        // aempty should be 1 (almost empty)
        // rd_data should be 0
        @(negedge rd_clk);
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] After read reset, empty should be 1, got %b", empty);
        end
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] After read reset, aempty should be 1, got %b", aempty);
        end
        if (rd_data !== {W{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_RESET] After read reset, rd_data should be 0, got %h", rd_data);
        end
    endtask

    // Task: Check both domains after both resets released
    task automatic check_both_released_state();
        // After both resets released, FIFO should be empty
        // full=0, empty=1, afull=0, aempty=1
        @(negedge wr_clk);
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] After both resets released, full should be 0, got %b", full);
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] After both resets released, afull should be 0, got %b", afull);
        end
        @(negedge rd_clk);
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] After both resets released, empty should be 1, got %b", empty);
        end
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] After both resets released, aempty should be 1, got %b", aempty);
        end
    endtask

    // Task: Verify FIFO functional after reset
    task automatic verify_post_reset_functionality();
        integer i;
        reg [W-1:0] test_data;
        reg [W-1:0] read_data_val;

        // Write 3 words
        for (i = 0; i < 3; i++) begin
            test_data = i + 8'hA0;
            write_word(test_data);
        end

        // Check not empty after writes
        wait_rd_cycles(5);
        @(negedge rd_clk);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] After writing 3 words, empty should be 0, got %b", empty);
        end

        // Read back 3 words
        for (i = 0; i < 3; i++) begin
            read_word();
            wait_rd_cycles(2);
            @(negedge rd_clk);
            read_data_val = rd_data;
            if (read_data_val !== (i + 8'hA0)) begin
                $fatal(1, "FAIL: [REQ_RESET] Read data mismatch: expected %h, got %h", i + 8'hA0, read_data_val);
            end
        end

        // Check empty after reads
        wait_rd_cycles(5);
        @(negedge rd_clk);
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] After reading all words, empty should be 1, got %b", empty);
        end
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        // Initialize clocks
        wr_clk = 1'b0;
        rd_clk = 1'b0;

        // Initialize control signals
        wr_reset_n = 1'b1;
        wr_en = 1'b0;
        wr_data = {W{1'b0}};
        rd_reset_n = 1'b1;
        rd_en = 1'b0;

        // Wait for initial stabilization
        wait_wr_cycles(5);
        wait_rd_cycles(5);

        $display("=== Test 1: Write reset only ===");
        // Apply write reset while read is active
        apply_write_reset();
        check_write_reset_state();
        // Release write reset
        release_write_reset();
        $display("PASS: Write reset test completed");

        $display("=== Test 2: Read reset only ===");
        // Apply read reset while write is active
        apply_read_reset();
        check_read_reset_state();
        // Release read reset
        release_read_reset();
        $display("PASS: Read reset test completed");

        $display("=== Test 3: Both resets simultaneously ===");
        // Apply both resets
        @(negedge wr_clk);
        wr_reset_n = 1'b0;
        @(negedge rd_clk);
        rd_reset_n = 1'b0;
        wait_wr_cycles(3);
        wait_rd_cycles(3);

        // Check states while both in reset
        check_write_reset_state();
        check_read_reset_state();

        // Release both resets
        @(negedge wr_clk);
        wr_reset_n = 1'b1;
        @(negedge rd_clk);
        rd_reset_n = 1'b1;
        wait_wr_cycles(5);
        wait_rd_cycles(5);

        // Check states after both released
        check_both_released_state();
        $display("PASS: Both resets test completed");

        $display("=== Test 4: Write reset, then read reset (staggered) ===");
        // Apply write reset first
        apply_write_reset();
        wait_rd_cycles(3);
        // Apply read reset while write is in reset
        apply_read_reset();
        wait_wr_cycles(3);
        wait_rd_cycles(3);

        // Check states
        check_write_reset_state();
        check_read_reset_state();

        // Release write reset first
        release_write_reset();
        wait_rd_cycles(5);
        // Release read reset
        release_read_reset();
        wait_wr_cycles(5);
        wait_rd_cycles(5);

        // Check final state
        check_both_released_state();
        $display("PASS: Staggered reset test completed");

        $display("=== Test 5: Read reset, then write reset (staggered) ===");
        // Apply read reset first
        apply_read_reset();
        wait_wr_cycles(3);
        // Apply write reset while read is in reset
        apply_write_reset();
        wait_wr_cycles(3);
        wait_rd_cycles(3);

        // Check states
        check_write_reset_state();
        check_read_reset_state();

        // Release read reset first
        release_read_reset();
        wait_wr_cycles(5);
        // Release write reset
        release_write_reset();
        wait_wr_cycles(5);
        wait_rd_cycles(5);

        // Check final state
        check_both_released_state();
        $display("PASS: Staggered reset (read first) test completed");

        $display("=== Test 6: Functional verification after reset ===");
        // Ensure clean state
        apply_write_reset();
        apply_read_reset();
        wait_wr_cycles(3);
        wait_rd_cycles(3);
        release_write_reset();
        release_read_reset();
        wait_wr_cycles(5);
        wait_rd_cycles(5);

        // Verify FIFO works correctly after reset
        verify_post_reset_functionality();
        $display("PASS: Post-reset functionality test completed");

        $display("=== Test 7: Reset during active operations ===");
        // Write some data
        write_word(8'h55);
        write_word(8'hAA);
        wait_rd_cycles(3);

        // Apply write reset during operation
        apply_write_reset();
        check_write_reset_state();

        // Release write reset
        release_write_reset();
        wait_wr_cycles(5);
        wait_rd_cycles(5);

        // Apply read reset during operation
        apply_read_reset();
        check_read_reset_state();

        // Release read reset
        release_read_reset();
        wait_wr_cycles(5);
        wait_rd_cycles(5);

        // Verify FIFO still functional
        verify_post_reset_functionality();
        $display("PASS: Reset during operations test completed");

        $display("=== Test 8: Multiple reset assertions ===");
        // Assert and deassert write reset multiple times
        repeat (3) begin
            apply_write_reset();
            check_write_reset_state();
            release_write_reset();
            wait_wr_cycles(3);
        end

        // Assert and deassert read reset multiple times
        repeat (3) begin
            apply_read_reset();
            check_read_reset_state();
            release_read_reset();
            wait_rd_cycles(3);
        end

        // Verify final state
        check_both_released_state();
        $display("PASS: Multiple reset assertions test completed");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
