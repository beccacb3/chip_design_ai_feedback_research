module tb_REQ_POINTER_WRAPAROUND;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2; // DP=4 => AW=2

    // Testbench signals
    logic wr_clk;
    logic wr_reset_n;
    logic wr_en;
    logic [W-1:0] wr_data;
    logic full;
    logic afull;
    logic rd_clk;
    logic rd_reset_n;
    logic rd_en;
    logic empty;
    logic aempty;
    logic [W-1:0] rd_data;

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
    // Write clock: period 10ns
    always #5 wr_clk = ~wr_clk;
    // Read clock: period 12ns (slightly different to exercise async)
    always #6 rd_clk = ~rd_clk;

    // Expected data model
    logic [W-1:0] expected_data_q [$]; // queue to track expected data

    // Task: reset both domains
    task automatic reset_all();
        wr_clk = 0;
        rd_clk = 0;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = '0;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        // Clear expected queue
        expected_data_q.delete();
    endtask

    // Task: wait for synchronization across clock domains
    // After a read operation, the write domain needs time to see the updated
    // read pointer through the two-stage synchronizer. This task waits enough
    // write clock cycles for the synchronized pointer to propagate.
    task automatic wait_sync_wr();
        repeat(4) @(posedge wr_clk);
    endtask

    // Task: wait for synchronization across clock domains (read side)
    // After a write operation, the read domain needs time to see the updated
    // write pointer through the two-stage synchronizer.
    task automatic wait_sync_rd();
        repeat(4) @(posedge rd_clk);
    endtask

    // Task: write one word
    // Drives wr_en and wr_data before posedge wr_clk, then waits for
    // the write to be accepted (full=0) and deasserts wr_en after
    // one wr_clk cycle.
    task automatic write_word(input logic [W-1:0] data);
        // Wait until not full
        do begin
            @(posedge wr_clk);
        end while (full !== 1'b0);
        // Drive write data and enable before next posedge
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        wr_en = 0;
        // Update expected model after write is sampled
        expected_data_q.push_back(data);
    endtask

    // Task: read one word and check
    // Drives rd_en before posedge rd_clk when not empty, samples rd_data
    // on the same posedge (since RD_FAST=1 gives combinational data),
    // then deasserts rd_en.
    task automatic read_and_check();
        logic [W-1:0] expected;
        // Wait until not empty
        do begin
            @(posedge rd_clk);
        end while (empty !== 1'b0);
        // Drive read enable before next posedge
        rd_en = 1;
        @(posedge rd_clk);
        // Sample rd_data on this posedge (combinational path with RD_FAST=1)
        if (expected_data_q.size() == 0) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read when expected queue empty");
        end
        expected = expected_data_q.pop_front();
        if (rd_data !== expected) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch. Expected %0d, got %0d", expected, rd_data);
        end
        rd_en = 0;
    endtask

    // Task: check empty flag
    task automatic check_empty();
        wait_sync_rd();
        @(posedge rd_clk);
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Empty flag not asserted when FIFO should be empty");
        end
    endtask

    // Task: check full flag
    task automatic check_full();
        wait_sync_wr();
        @(posedge wr_clk);
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Full flag not asserted when FIFO should be full");
        end
    endtask

    // Task: check not full
    task automatic check_not_full();
        wait_sync_wr();
        @(posedge wr_clk);
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Full flag asserted when FIFO should not be full");
        end
    endtask

    // Task: check not empty
    task automatic check_not_empty();
        wait_sync_rd();
        @(posedge rd_clk);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Empty flag asserted when FIFO should not be empty");
        end
    endtask

    // Task: check afull asserted
    task automatic check_afull_asserted();
        wait_sync_wr();
        @(posedge wr_clk);
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull not asserted when FIFO has 3/4 entries");
        end
    endtask

    // Task: check aempty asserted
    task automatic check_aempty_asserted();
        wait_sync_rd();
        @(posedge rd_clk);
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] aempty not asserted when FIFO has 1/4 entries");
        end
    endtask

    // Task: fill FIFO completely (DP writes)
    task automatic fill_fifo();
        for (int i = 0; i < DP; i++) begin
            write_word(i);
        end
    endtask

    // Task: drain FIFO completely (DP reads)
    task automatic drain_fifo();
        for (int i = 0; i < DP; i++) begin
            read_and_check();
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_POINTER_WRAPAROUND tests...");

        // Initialize
        reset_all();

        // Check initial empty
        check_empty();

        // ------------------------------------------------------------
        // Scenario: write_count_normal
        // Write DP words, read DP words, no wraparound
        // ------------------------------------------------------------
        $display("Test: write_count_normal");
        fill_fifo();
        check_full();
        drain_fifo();
        check_empty();

        // ------------------------------------------------------------
        // Scenario: read_count_normal
        // Write DP words, read some, write more, read all
        // ------------------------------------------------------------
        $display("Test: read_count_normal");
        // Write 2 words
        write_word(8'hAA);
        write_word(8'hBB);
        // Read 1 word
        read_and_check(); // 0xAA
        // Write 2 more words
        write_word(8'hCC);
        write_word(8'hDD);
        // Now FIFO has 3 words: BB, CC, DD
        // Read all 3
        read_and_check(); // 0xBB
        read_and_check(); // 0xCC
        read_and_check(); // 0xDD
        check_empty();

        // ------------------------------------------------------------
        // Scenario: write_count_wrapped
        // Write DP words, read some, write more causing write pointer wraparound
        // ------------------------------------------------------------
        $display("Test: write_count_wrapped");
        // Fill FIFO
        fill_fifo(); // writes 0,1,2,3
        check_full();
        // Read 2 words
        read_and_check(); // 0
        read_and_check(); // 1
        // Now write 2 more words, this should cause write pointer to wrap
        write_word(8'h10);
        write_word(8'h11);
        // FIFO should be full again
        check_full();
        // Read remaining 4 words
        read_and_check(); // 2
        read_and_check(); // 3
        read_and_check(); // 0x10
        read_and_check(); // 0x11
        check_empty();

        // ------------------------------------------------------------
        // Scenario: read_count_wrapped
        // Write DP words, read all, write more, read causing read pointer wraparound
        // ------------------------------------------------------------
        $display("Test: read_count_wrapped");
        // Fill FIFO
        fill_fifo(); // writes 0,1,2,3
        check_full();
        // Read all 4
        drain_fifo();
        check_empty();
        // Write 2 words
        write_word(8'h20);
        write_word(8'h21);
        // Read 1 word
        read_and_check(); // 0x20
        // Write 2 more words
        write_word(8'h22);
        write_word(8'h23);
        // Now FIFO has 3 words: 0x21, 0x22, 0x23
        // Read all 3
        read_and_check(); // 0x21
        read_and_check(); // 0x22
        read_and_check(); // 0x23
        check_empty();

        // ------------------------------------------------------------
        // Additional corner: multiple wraparounds
        // ------------------------------------------------------------
        $display("Test: multiple wraparounds");
        // Write 3, read 2, write 3, read 4, etc.
        write_word(8'h30);
        write_word(8'h31);
        write_word(8'h32);
        read_and_check(); // 0x30
        read_and_check(); // 0x31
        write_word(8'h33);
        write_word(8'h34);
        write_word(8'h35);
        // FIFO: 0x32, 0x33, 0x34, 0x35 (full)
        check_full();
        read_and_check(); // 0x32
        read_and_check(); // 0x33
        read_and_check(); // 0x34
        read_and_check(); // 0x35
        check_empty();

        // ------------------------------------------------------------
        // Check almost full and almost empty behavior during wraparound
        // ------------------------------------------------------------
        $display("Test: afull/aempty during wraparound");
        // Fill FIFO
        fill_fifo(); // 0,1,2,3
        check_full();
        // Read 1 word
        read_and_check(); // 0
        // Now FIFO has 3 words, should be almost full (afull) if threshold is DP-1
        // Wait for synchronization: the read pointer update must propagate
        // through the two-stage synchronizer to the write domain before afull updates.
        check_afull_asserted();
        // Read 2 more words
        read_and_check(); // 1
        read_and_check(); // 2
        // Now FIFO has 1 word, should be almost empty (aempty)
        check_aempty_asserted();
        // Read last word
        read_and_check(); // 3
        check_empty();

        // ------------------------------------------------------------
        // Test full/empty flag consistency after wraparound
        // ------------------------------------------------------------
        $display("Test: full/empty consistency after wraparound");
        // Write 2, read 2, write 2, read 2 (wraparound both pointers)
        write_word(8'h40);
        write_word(8'h41);
        read_and_check(); // 0x40
        read_and_check(); // 0x41
        check_empty();
        write_word(8'h42);
        write_word(8'h43);
        read_and_check(); // 0x42
        read_and_check(); // 0x43
        check_empty();

        // All tests passed
        $display("PASS: [REQ_POINTER_WRAPAROUND]");
        $finish;
    end

endmodule
