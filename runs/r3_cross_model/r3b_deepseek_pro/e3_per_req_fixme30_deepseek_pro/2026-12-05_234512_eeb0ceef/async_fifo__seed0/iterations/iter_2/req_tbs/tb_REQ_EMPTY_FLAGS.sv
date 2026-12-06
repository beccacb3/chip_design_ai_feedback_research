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
    always #5 wr_clk = ~wr_clk;  // 100 MHz write clock
    always #7 rd_clk = ~rd_clk;  // ~71.4 MHz read clock

    // Expected state tracking
    localparam MAX_FIFO = DP;
    logic [W-1:0] expected_data [0:MAX_FIFO-1];
    int wr_idx;   // Write index for expected data
    int rd_idx;   // Read index for expected data
    int fifo_count;

    // Task to initialize the testbench
    task automatic init;
        integer i;
        wr_clk = 0;
        rd_clk = 0;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        wr_data = 0;
        rd_en = 0;
        fifo_count = 0;
        wr_idx = 0;
        rd_idx = 0;
        for (i = 0; i < MAX_FIFO; i++) begin
            expected_data[i] = 0;
        end
        // Apply reset
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat(3) @(posedge wr_clk);
        repeat(3) @(posedge rd_clk);
    endtask

    // Task to write one data word
    task automatic write_word(input logic [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        // Update expected state
        expected_data[wr_idx] = data;
        wr_idx = (wr_idx + 1) % MAX_FIFO;
        fifo_count++;
    endtask

    // Task to read one data word
    task automatic read_word;
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        // Update expected state
        if (fifo_count > 0) begin
            rd_idx = (rd_idx + 1) % MAX_FIFO;
            fifo_count--;
        end
    endtask

    // Task to check empty flag
    task automatic check_empty(input logic expected);
        @(negedge rd_clk);
        if (empty !== expected) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty flag mismatch. Expected %b, got %b", expected, empty);
        end
    endtask

    // Task to check aempty flag
    task automatic check_aempty(input logic expected);
        @(negedge rd_clk);
        if (aempty !== expected) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty flag mismatch. Expected %b, got %b", expected, aempty);
        end
    endtask

    // Task to check both empty and aempty flags
    task automatic check_flags(input logic exp_empty, input logic exp_aempty);
        @(negedge rd_clk);
        if (empty !== exp_empty) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty flag mismatch. Expected %b, got %b", exp_empty, empty);
        end
        if (aempty !== exp_aempty) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty flag mismatch. Expected %b, got %b", exp_aempty, aempty);
        end
    endtask

    // Task to wait for synchronization (allow pointers to sync across domains)
    task automatic wait_sync;
        repeat(10) @(posedge rd_clk);
        repeat(10) @(posedge wr_clk);
    endtask

    // Main test sequence
    initial begin
        init();

        // After reset, FIFO is empty. aempty should be 0 because
        // "almost empty" means few entries remain, not zero entries.
        $display("Test 1: Check empty and aempty after reset");
        check_flags(1'b1, 1'b0);

        // Test scenario: empty_asserted
        // Verify empty flag is asserted when FIFO is empty.
        $display("Test 2: empty_asserted - Verify empty flag is asserted when FIFO is empty");
        // FIFO is already empty from reset
        check_empty(1'b1);
        // Write one word, then read it back to ensure empty is asserted again
        write_word(8'hAA);
        wait_sync();
        check_empty(1'b0);  // Should not be empty after write
        read_word();
        wait_sync();
        check_empty(1'b1);  // Should be empty after reading the only word

        // Test scenario: empty_deasserted
        // Verify empty flag is deasserted when data is written.
        $display("Test 3: empty_deasserted - Verify empty flag is deasserted when data is written");
        // FIFO is empty
        check_empty(1'b1);
        // Write one word
        write_word(8'hBB);
        wait_sync();
        // Empty should be deasserted
        check_empty(1'b0);

        // Test scenario: almost_empty
        // Verify aempty flag is asserted when FIFO has few entries (1 or 2 for DP=4).
        $display("Test 4: almost_empty - Verify aempty flag is asserted when FIFO has few entries");
        // FIFO has 1 entry (from previous write) — should be almost empty
        check_aempty(1'b1);
        
        // Write a second word, should still be almost empty (2 entries in DP=4)
        write_word(8'hCC);
        wait_sync();
        check_aempty(1'b1);
        
        // Write a third word, should no longer be almost empty (3 entries in DP=4)
        write_word(8'hDD);
        wait_sync();
        check_aempty(1'b0);

        // Test scenario: not_almost_empty
        // Verify aempty flag is deasserted when FIFO has enough entries.
        $display("Test 5: not_almost_empty - Verify aempty flag is deasserted when FIFO has enough entries");
        // FIFO has 3 entries, aempty should be deasserted
        check_aempty(1'b0);
        
        // Read one word, should go back to almost empty (2 entries)
        read_word();
        wait_sync();
        check_aempty(1'b1);
        
        // Read another word, should still be almost empty (1 entry)
        read_word();
        wait_sync();
        check_aempty(1'b1);
        
        // Read the last word, should be empty and aempty deasserted
        read_word();
        wait_sync();
        check_flags(1'b1, 1'b0);

        // Additional corner case: Write and read multiple times to verify flags
        $display("Test 6: Verify flags during multiple write/read cycles");
        // Fill FIFO partially and check flags
        write_word(8'h11);
        write_word(8'h22);
        wait_sync();
        check_flags(1'b0, 1'b1);  // 2 entries, not empty, almost empty
        
        write_word(8'h33);
        wait_sync();
        check_flags(1'b0, 1'b0);  // 3 entries, not empty, not almost empty
        
        write_word(8'h44);
        wait_sync();
        check_flags(1'b0, 1'b0);  // 4 entries (full), not empty, not almost empty
        
        // Read back and verify flags transition correctly
        read_word();
        wait_sync();
        check_flags(1'b0, 1'b0);  // 3 entries
        
        read_word();
        wait_sync();
        check_flags(1'b0, 1'b1);  // 2 entries, almost empty
        
        read_word();
        wait_sync();
        check_flags(1'b0, 1'b1);  // 1 entry, almost empty
        
        read_word();
        wait_sync();
        check_flags(1'b1, 1'b0);  // 0 entries, empty, not almost empty

        // Test rapid write/read to ensure flags update correctly
        $display("Test 7: Rapid write/read sequence");
        // Write one word
        write_word(8'h55);
        wait_sync();
        check_flags(1'b0, 1'b1);  // 1 entry
        
        // Read it immediately
        read_word();
        wait_sync();
        check_flags(1'b1, 1'b0);  // 0 entries
        
        // Write two words
        write_word(8'h66);
        write_word(8'h77);
        wait_sync();
        check_flags(1'b0, 1'b1);  // 2 entries
        
        // Read one, should still be almost empty
        read_word();
        wait_sync();
        check_flags(1'b0, 1'b1);  // 1 entry
        
        // Read the last one
        read_word();
        wait_sync();
        check_flags(1'b1, 1'b0);  // 0 entries

        $display("PASS: [REQ_EMPTY_FLAGS]");
        $finish;
    end

endmodule
