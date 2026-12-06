module tb_REQ_READ;
    timeunit 1ns;
    timeprecision 1ns;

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
    always #5 wr_clk = ~wr_clk; // 100 MHz write clock
    always #7 rd_clk = ~rd_clk; // ~71.4 MHz read clock (asymmetric for async testing)

    // Expected data model using array with head/tail pointers
    localparam MAX_QUEUE = 256;
    logic [W-1:0] expected_data_q [0:MAX_QUEUE-1];
    int queue_head;  // index of next item to read
    int queue_tail;  // index where next item will be written
    int queue_count; // number of items in queue

    // Queue helper functions
    function automatic int queue_size;
        return queue_count;
    endfunction

    function automatic void queue_push(input logic [W-1:0] data);
        if (queue_count >= MAX_QUEUE) begin
            $fatal(1, "FAIL: [REQ_READ] Expected queue overflow");
        end
        expected_data_q[queue_tail] = data;
        queue_tail = (queue_tail + 1) % MAX_QUEUE;
        queue_count++;
    endfunction

    function automatic logic [W-1:0] queue_pop;
        logic [W-1:0] data;
        if (queue_count == 0) begin
            $fatal(1, "FAIL: [REQ_READ] Expected queue underflow");
        end
        data = expected_data_q[queue_head];
        queue_head = (queue_head + 1) % MAX_QUEUE;
        queue_count--;
        return data;
    endfunction

    function automatic logic [W-1:0] queue_peek(input int index);
        int actual_index;
        if (index >= queue_count) begin
            $fatal(1, "FAIL: [REQ_READ] Queue peek index out of bounds");
        end
        actual_index = (queue_head + index) % MAX_QUEUE;
        return expected_data_q[actual_index];
    endfunction

    function automatic void queue_clear;
        queue_head = 0;
        queue_tail = 0;
        queue_count = 0;
    endfunction

    // Task to reset both domains
    task automatic reset_all;
        wr_clk = 0;
        rd_clk = 0;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = '0;
        queue_clear();

        // Apply reset for several cycles in both domains
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        // Wait for reset deassertion to propagate
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
    endtask

    // Task to write one data item and wait for synchronization
    task automatic write_data(input logic [W-1:0] data);
        // Wait until FIFO is not full
        while (full) @(posedge wr_clk);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = '0;
        // Update expected model
        queue_push(data);
        // Wait for write pointer to synchronize to read domain
        // Two-stage synchronizer needs at least 2 rd_clk cycles + margin
        repeat(4) @(posedge rd_clk);
    endtask

    // Task to wait until data is available in read domain
    task automatic wait_read_available;
        int timeout;
        timeout = 100;
        while (empty && timeout > 0) begin
            @(posedge rd_clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_READ] Timeout waiting for data in read domain");
        end
    endtask

    // Task to read one data item and check
    task automatic read_and_check;
        logic [W-1:0] expected;
        // Wait until FIFO is not empty
        wait_read_available();
        if (queue_size() == 0) begin
            $fatal(1, "FAIL: [REQ_READ] Read when expected queue empty");
        end
        expected = queue_pop();
        // Drive rd_en on negedge to avoid races
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        // Sample rd_data on posedge after read enable was asserted
        // For RD_FAST=1, data is combinational and available during the read cycle
        @(posedge rd_clk);
        #1;
        if (rd_data !== expected) begin
            $fatal(1, "FAIL: [REQ_READ] Read data mismatch. Expected %0h, got %0h", expected, rd_data);
        end
    endtask

    // Task to check empty and aempty
    task automatic check_empty_aempty;
        int qsize;
        // Wait for status signals to settle after synchronization
        repeat(2) @(posedge rd_clk);
        #1;
        qsize = queue_size();
        if (qsize == 0) begin
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ] empty should be 1 when FIFO empty, got %0b", empty);
            end
            if (aempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ] aempty should be 1 when FIFO empty, got %0b", aempty);
            end
        end else if (qsize == 1) begin
            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ] empty should be 0 when 1 item in FIFO, got %0b", empty);
            end
            if (aempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ] aempty should be 1 when 1 item in FIFO, got %0b", aempty);
            end
        end else begin
            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ] empty should be 0 when FIFO not empty, got %0b", empty);
            end
            if (aempty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ] aempty should be 0 when >1 items in FIFO, got %0b", aempty);
            end
        end
    endtask

    // Task to check full and afull
    task automatic check_full_afull;
        int qsize;
        // Wait for status signals to settle after synchronization
        repeat(2) @(posedge wr_clk);
        #1;
        qsize = queue_size();
        if (qsize == DP) begin
            if (full !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ] full should be 1 when FIFO full, got %0b", full);
            end
            if (afull !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ] afull should be 1 when FIFO full, got %0b", afull);
            end
        end else if (qsize == DP-1) begin
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ] full should be 0 when 1 slot free, got %0b", full);
            end
            if (afull !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ] afull should be 1 when 1 slot free, got %0b", afull);
            end
        end else begin
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ] full should be 0 when FIFO not full, got %0b", full);
            end
            if (afull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ] afull should be 0 when >1 slots free, got %0b", afull);
            end
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting async_fifo testbench for REQ_READ...");
        reset_all();

        // Test 1: Read disabled - no read should occur
        $display("Test 1: Read disabled");
        write_data(8'hAA);
        // Try to read with rd_en=0
        @(negedge rd_clk);
        rd_en = 0;
        @(posedge rd_clk);
        #1;
        if (queue_size() != 1) begin
            $fatal(1, "FAIL: [REQ_READ] Read disabled should not remove data");
        end
        check_empty_aempty();

        // Test 2: Read enabled - normal read
        $display("Test 2: Read enabled");
        read_and_check();
        check_empty_aempty();

        // Test 3: Read zero (read when empty should not happen, but check behavior)
        $display("Test 3: Read zero (empty FIFO)");
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        @(posedge rd_clk);
        #1;
        // After reading empty, empty should stay high
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ] empty should remain 1 after reading empty FIFO");
        end
        // Queue should still be empty
        if (queue_size() != 0) begin
            $fatal(1, "FAIL: [REQ_READ] Expected queue should be empty after reading empty FIFO");
        end

        // Test 4: Read nonzero - fill and read multiple
        $display("Test 4: Read nonzero (multiple items)");
        for (int i = 0; i < DP; i++) begin
            write_data(i);
        end
        check_full_afull();
        for (int i = 0; i < DP; i++) begin
            read_and_check();
        end
        check_empty_aempty();

        // Test 5: Read last address (wrap-around test)
        $display("Test 5: Read last address (wrap-around)");
        // Fill FIFO completely
        for (int i = 0; i < DP; i++) begin
            write_data(8'h10 + i);
        end
        check_full_afull();
        // Read all but last
        for (int i = 0; i < DP-1; i++) begin
            read_and_check();
        end
        // Now read the last address
        read_and_check();
        check_empty_aempty();

        // Test 6: Write and read interleaved with wrap-around
        $display("Test 6: Interleaved write/read with wrap-around");
        // Write 2, read 1, write 2, read 3, etc.
        write_data(8'h20);
        write_data(8'h21);
        read_and_check(); // read 0x20
        write_data(8'h22);
        write_data(8'h23);
        read_and_check(); // read 0x21
        read_and_check(); // read 0x22
        read_and_check(); // read 0x23
        check_empty_aempty();

        // Test 7: Almost full and almost empty thresholds
        $display("Test 7: Almost full/empty thresholds");
        // Fill to DP-1 (almost full)
        for (int i = 0; i < DP-1; i++) begin
            write_data(8'h30 + i);
        end
        check_full_afull(); // afull should be 1, full should be 0
        // Write one more to make full
        write_data(8'h40);
        check_full_afull(); // both full and afull should be 1
        // Read one to go back to almost full
        read_and_check();
        check_full_afull(); // afull=1, full=0
        // Read until 1 left (almost empty)
        for (int i = 0; i < DP-2; i++) begin
            read_and_check();
        end
        check_empty_aempty(); // aempty=1, empty=0
        // Read last
        read_and_check();
        check_empty_aempty(); // both empty and aempty=1

        // Test 8: Continuous read/write with different data patterns
        $display("Test 8: Data integrity with various patterns");
        for (int pattern = 0; pattern < 4; pattern++) begin
            logic [W-1:0] base;
            base = pattern << 6;
            // Write 3 items
            for (int i = 0; i < 3; i++) begin
                write_data(base + i);
            end
            // Read 3 items
            for (int i = 0; i < 3; i++) begin
                read_and_check();
            end
        end

        // Test 9: Reset during operation
        $display("Test 9: Reset during operation");
        write_data(8'h50);
        write_data(8'h51);
        // Apply reset
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat(3) @(posedge wr_clk);
        repeat(3) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        // Clear expected model
        queue_clear();
        // Check empty after reset
        check_empty_aempty();
        // Write and read after reset
        write_data(8'h52);
        read_and_check();
        check_empty_aempty();

        // Test 10: Back-to-back writes and reads
        $display("Test 10: Back-to-back operations");
        // Write two back-to-back
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'h60;
        @(negedge wr_clk);
        wr_data = 8'h61;
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = '0;
        queue_push(8'h60);
        queue_push(8'h61);
        // Wait for synchronization
        repeat(4) @(posedge rd_clk);
        // Read two back-to-back
        wait_read_available();
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        // Sample first read data
        @(posedge rd_clk);
        #1;
        if (queue_size() < 2) begin
            $fatal(1, "FAIL: [REQ_READ] Not enough data for back-to-back read");
        end
        if (rd_data !== queue_peek(0)) begin
            $fatal(1, "FAIL: [REQ_READ] Back-to-back read first data mismatch. Expected %0h, got %0h",
                   queue_peek(0), rd_data);
        end
        // Second read data will be on next cycle (rd_en still high)
        @(negedge rd_clk);
        rd_en = 0;
        @(posedge rd_clk);
        #1;
        if (rd_data !== queue_peek(1)) begin
            $fatal(1, "FAIL: [REQ_READ] Back-to-back read second data mismatch. Expected %0h, got %0h",
                   queue_peek(1), rd_data);
        end
        // Remove both items from expected queue
        queue_pop();
        queue_pop();

        $display("PASS: [REQ_READ]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_READ] Testbench timeout");
    end

endmodule
