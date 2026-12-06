module tb_REQ_EMPTY_FLAGS;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = (DP == 2)   ? 1 : 
                    (DP == 4)   ? 2 :
                    (DP == 8)   ? 3 :
                    (DP == 16)  ? 4 :
                    (DP == 32)  ? 5 :
                    (DP == 64)  ? 6 :
                    (DP == 128) ? 7 :
                    (DP == 256) ? 8 : 0;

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

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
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

    // Clock generation
    always #5 wr_clk = ~wr_clk;   // 100 MHz write clock
    always #7 rd_clk = ~rd_clk;   // ~71.4 MHz read clock

    // Expected state tracking
    reg [W-1:0] expected_fifo [0:DP-1];
    reg [AW:0]  expected_wr_ptr;
    reg [AW:0]  expected_rd_ptr;
    reg [AW:0]  expected_count;

    // Large timeout to accommodate clock domain crossing synchronization latency
    localparam TIMEOUT_CYCLES = 50000;

    // Task to reset both domains and wait for synchronization to settle
    task automatic reset_all();
        integer i;
        wr_reset_n = 1'b0;
        rd_reset_n = 1'b0;
        wr_en = 1'b0;
        rd_en = 1'b0;
        wr_data = '0;
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        expected_count = '0;
        // Hold reset for several cycles
        repeat(10) begin
            @(posedge wr_clk);
            @(posedge rd_clk);
        end
        wr_reset_n = 1'b1;
        rd_reset_n = 1'b1;
        // Wait for synchronization to settle across both clock domains.
        // The two-stage synchronizers plus Gray code conversion require
        // multiple cycles in each domain. Allow ample time.
        repeat(50) begin
            @(posedge wr_clk);
            @(posedge rd_clk);
        end
    endtask

    // Task to write one word and wait for write-side effects to settle
    task automatic write_word(input [W-1:0] data);
        @(posedge wr_clk);
        wr_en = 1'b1;
        wr_data = data;
        @(posedge wr_clk);
        wr_en = 1'b0;
        // Update expected state
        expected_fifo[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1'b1;
        expected_count = expected_count + 1'b1;
        // Allow write pointer to propagate through synchronizers to read domain
        repeat(10) @(posedge rd_clk);
    endtask

    // Task to read one word and wait for read-side effects to settle
    task automatic read_word(output [W-1:0] data);
        @(posedge rd_clk);
        rd_en = 1'b1;
        @(posedge rd_clk);
        rd_en = 1'b0;
        data = rd_data;
        // Update expected state
        expected_rd_ptr = expected_rd_ptr + 1'b1;
        expected_count = expected_count - 1'b1;
        // Allow read pointer to propagate through synchronizers to write domain
        repeat(10) @(posedge rd_clk);
    endtask

    // Task to wait for empty flag to be asserted
    task automatic wait_empty_asserted();
        integer timeout;
        timeout = 0;
        while (!empty && timeout < TIMEOUT_CYCLES) begin
            @(posedge rd_clk);
            timeout = timeout + 1;
        end
        if (timeout >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Timeout waiting for empty assertion");
        end
    endtask

    // Task to wait for empty flag to be deasserted
    task automatic wait_empty_deasserted();
        integer timeout;
        timeout = 0;
        while (empty && timeout < TIMEOUT_CYCLES) begin
            @(posedge rd_clk);
            timeout = timeout + 1;
        end
        if (timeout >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Timeout waiting for empty deassertion");
        end
    endtask

    // Task to wait for aempty flag to be asserted
    task automatic wait_aempty_asserted();
        integer timeout;
        timeout = 0;
        while (!aempty && timeout < TIMEOUT_CYCLES) begin
            @(posedge rd_clk);
            timeout = timeout + 1;
        end
        if (timeout >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Timeout waiting for aempty assertion");
        end
    endtask

    // Task to wait for aempty flag to be deasserted
    task automatic wait_aempty_deasserted();
        integer timeout;
        timeout = 0;
        while (aempty && timeout < TIMEOUT_CYCLES) begin
            @(posedge rd_clk);
            timeout = timeout + 1;
        end
        if (timeout >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Timeout waiting for aempty deassertion");
        end
    endtask

    // Task to check empty flag state
    task automatic check_empty(input logic expected_val, input string reason);
        if (empty !== expected_val) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty flag mismatch: expected %b, got %b. Reason: %s",
                   expected_val, empty, reason);
        end
    endtask

    // Task to check aempty flag state
    task automatic check_aempty(input logic expected_val, input string reason);
        if (aempty !== expected_val) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty flag mismatch: expected %b, got %b. Reason: %s",
                   expected_val, aempty, reason);
        end
    endtask

    // Task to check read data
    task automatic check_rd_data(input [W-1:0] expected_val, input string reason);
        if (rd_data !== expected_val) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] rd_data mismatch: expected %h, got %h. Reason: %s",
                   expected_val, rd_data, reason);
        end
    endtask

    // Main test sequence
    initial begin
        reg [W-1:0] rd_val;

        // Initialize clocks
        wr_clk = 1'b0;
        rd_clk = 1'b0;

        // Reset the DUT and wait for synchronization to settle
        reset_all();

        // After reset and synchronization, FIFO should be empty.
        // Use wait tasks to allow flags to propagate through synchronizers.
        wait_empty_asserted();
        check_empty(1'b1, "after reset, FIFO should be empty");

        wait_aempty_asserted();
        check_aempty(1'b1, "after reset, empty FIFO implies aempty");

        // ============================================
        // Test 1: empty_asserted
        // Verify empty flag is asserted when FIFO is empty
        // ============================================
        $display("Test 1: empty_asserted");

        // Write one word, then read it back to make FIFO empty again
        write_word(8'hAA);
        // After write, not empty
        wait_empty_deasserted();
        check_empty(1'b0, "after write, FIFO not empty");
        // count=1, aempty should be asserted (1 <= EMPTY_DP + 1 = 1)
        wait_aempty_asserted();
        check_aempty(1'b1, "after one write, count=1, aempty should be asserted");

        // Read the word back
        read_word(rd_val);
        check_rd_data(8'hAA, "read back written data");

        // Now FIFO should be empty
        wait_empty_asserted();
        check_empty(1'b1, "after reading all data, FIFO should be empty");
        wait_aempty_asserted();
        check_aempty(1'b1, "empty FIFO implies aempty");

        // ============================================
        // Test 2: empty_deasserted
        // Verify empty flag is deasserted when data is written
        // ============================================
        $display("Test 2: empty_deasserted");

        // FIFO is currently empty
        check_empty(1'b1, "before write, FIFO empty");

        // Write one word
        write_word(8'h55);

        // Wait for empty to deassert
        wait_empty_deasserted();
        check_empty(1'b0, "after write, empty should be deasserted");

        // Read it back to empty for next test
        read_word(rd_val);
        check_rd_data(8'h55, "read back data in empty_deasserted test");
        wait_empty_asserted();

        // ============================================
        // Test 3: almost_empty
        // Verify aempty is asserted when count <= EMPTY_DP + 1
        // EMPTY_DP = 0, so aempty when count <= 1
        // ============================================
        $display("Test 3: almost_empty");

        // FIFO is empty, aempty should be asserted
        wait_aempty_asserted();
        check_aempty(1'b1, "empty FIFO, aempty asserted");

        // Write one word -> count = 1, aempty should still be asserted
        write_word(8'h11);
        wait_aempty_asserted();
        check_aempty(1'b1, "count=1, aempty should be asserted (1 <= 1)");

        // Write second word -> count = 2, aempty should be deasserted
        write_word(8'h22);
        wait_aempty_deasserted();
        check_aempty(1'b0, "count=2, aempty should be deasserted (2 > 1)");

        // Read one word -> count = 1, aempty should be asserted again
        read_word(rd_val);
        check_rd_data(8'h11, "read first word in almost_empty test");
        wait_aempty_asserted();
        check_aempty(1'b1, "count=1, aempty should be re-asserted");

        // Read second word -> count = 0, aempty should remain asserted
        read_word(rd_val);
        check_rd_data(8'h22, "read second word in almost_empty test");
        wait_empty_asserted();
        wait_aempty_asserted();
        check_aempty(1'b1, "count=0, aempty should remain asserted");

        // ============================================
        // Test 4: not_almost_empty
        // Verify aempty is deasserted when count > EMPTY_DP + 1
        // ============================================
        $display("Test 4: not_almost_empty");

        // Fill FIFO with 3 words (DP=4, so max is 4, but we only need >1)
        write_word(8'h33);
        write_word(8'h44);
        write_word(8'h55);

        // count = 3, aempty should be deasserted
        wait_aempty_deasserted();
        check_aempty(1'b0, "count=3, aempty should be deasserted");

        // Read one word -> count = 2, aempty still deasserted
        read_word(rd_val);
        check_rd_data(8'h33, "read first word in not_almost_empty test");
        check_aempty(1'b0, "count=2, aempty should still be deasserted");

        // Read another word -> count = 1, aempty should assert
        read_word(rd_val);
        check_rd_data(8'h44, "read second word in not_almost_empty test");
        wait_aempty_asserted();
        check_aempty(1'b1, "count=1, aempty should be asserted");

        // Read last word -> count = 0, aempty remains asserted
        read_word(rd_val);
        check_rd_data(8'h55, "read third word in not_almost_empty test");
        wait_empty_asserted();
        wait_aempty_asserted();
        check_aempty(1'b1, "count=0, aempty remains asserted");

        // ============================================
        // Additional corner case: Write and read multiple times
        // to ensure flags track correctly through transitions
        // ============================================
        $display("Test 5: flag transitions with multiple operations");

        // Write 2 words
        write_word(8'hA1);
        write_word(8'hA2);
        wait_empty_deasserted();
        check_empty(1'b0, "after 2 writes, not empty");
        wait_aempty_deasserted();
        check_aempty(1'b0, "count=2, aempty deasserted");

        // Read 1 word -> count=1, aempty asserted
        read_word(rd_val);
        check_rd_data(8'hA1, "read A1");
        wait_aempty_asserted();
        check_aempty(1'b1, "count=1, aempty asserted");
        check_empty(1'b0, "count=1, not empty");

        // Write another word -> count=2, aempty deasserted
        write_word(8'hA3);
        wait_aempty_deasserted();
        check_aempty(1'b0, "count=2, aempty deasserted again");

        // Read 2 words -> count=0, empty and aempty asserted
        read_word(rd_val);
        check_rd_data(8'hA2, "read A2");
        read_word(rd_val);
        check_rd_data(8'hA3, "read A3");
        wait_empty_asserted();
        check_empty(1'b1, "count=0, empty asserted");
        wait_aempty_asserted();
        check_aempty(1'b1, "count=0, aempty asserted");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_EMPTY_FLAGS]");
        $finish;
    end

endmodule
