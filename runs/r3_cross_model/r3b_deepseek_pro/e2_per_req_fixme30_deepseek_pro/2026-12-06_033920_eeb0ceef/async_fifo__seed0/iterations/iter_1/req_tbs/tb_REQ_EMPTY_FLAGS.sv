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
    logic [W-1:0] expected_data [0:DP-1];  // Array to track expected data
    int wr_idx;   // Write index into expected_data
    int rd_idx;   // Read index into expected_data
    int fifo_count;  // Expected number of elements in FIFO

    // Task to reset both domains
    task automatic reset_all;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        fifo_count = 0;
        wr_idx = 0;
        rd_idx = 0;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
    endtask

    // Task to write one word
    task automatic write_word(input logic [W-1:0] data);
        @(posedge wr_clk);
        wr_en <= 1;
        wr_data <= data;
        @(posedge wr_clk);
        wr_en <= 0;
        expected_data[wr_idx] = data;
        wr_idx = (wr_idx + 1) % DP;
        fifo_count++;
    endtask

    // Task to read one word
    task automatic read_word;
        @(posedge rd_clk);
        rd_en <= 1;
        @(posedge rd_clk);
        rd_en <= 0;
        if (fifo_count > 0) begin
            rd_idx = (rd_idx + 1) % DP;
            fifo_count--;
        end
    endtask

    // Task to check empty flag
    task automatic check_empty(logic expected);
        // Wait for synchronization to settle (2-stage synchronizer + margin)
        repeat (4) @(posedge rd_clk);
        if (empty !== expected) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty flag mismatch. Expected %b, got %b", expected, empty);
        end
    endtask

    // Task to check aempty flag
    task automatic check_aempty(logic expected);
        // Wait for synchronization to settle
        repeat (4) @(posedge rd_clk);
        if (aempty !== expected) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty flag mismatch. Expected %b, got %b", expected, aempty);
        end
    endtask

    // Task to check both empty and aempty flags
    task automatic check_empty_flags(logic expected_empty, logic expected_aempty);
        check_empty(expected_empty);
        check_aempty(expected_aempty);
    endtask

    // Task to verify read data
    task automatic check_read_data(input logic [W-1:0] expected);
        @(posedge rd_clk);
        if (rd_data !== expected) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Read data mismatch. Expected %h, got %h", expected, rd_data);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clocks
        wr_clk = 0;
        rd_clk = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        fifo_count = 0;
        wr_idx = 0;
        rd_idx = 0;

        // Reset the DUT
        reset_all();

        // ============================================
        // Test 1: empty_asserted - After reset, FIFO should be empty
        // ============================================
        $display("Test 1: empty_asserted - Checking empty after reset");
        check_empty_flags(1'b1, 1'b1);  // empty=1, aempty=1

        // ============================================
        // Test 2: empty_deasserted - Write one word, empty should deassert
        // ============================================
        $display("Test 2: empty_deasserted - Write one word, check empty deasserts");
        write_word(8'hA5);
        check_empty_flags(1'b0, 1'b1);  // empty=0, aempty=1 (1 element, almost empty)

        // ============================================
        // Test 3: almost_empty - Write second word, aempty should deassert
        // ============================================
        $display("Test 3: almost_empty - Write second word, check aempty deasserts");
        write_word(8'h5A);
        check_empty_flags(1'b0, 1'b0);  // empty=0, aempty=0 (2 elements, not almost empty)

        // ============================================
        // Test 4: not_almost_empty - Fill FIFO completely, verify flags
        // ============================================
        $display("Test 4: not_almost_empty - Fill FIFO, verify flags remain deasserted");
        write_word(8'h11);
        write_word(8'h22);
        // FIFO is now full (4 elements)
        check_empty_flags(1'b0, 1'b0);  // empty=0, aempty=0

        // ============================================
        // Test 5: Read until almost empty again
        // ============================================
        $display("Test 5: Read until almost empty");
        read_word();  // 3 elements left
        check_empty_flags(1'b0, 1'b0);  // empty=0, aempty=0
        check_read_data(8'hA5);

        read_word();  // 2 elements left
        check_empty_flags(1'b0, 1'b0);  // empty=0, aempty=0
        check_read_data(8'h5A);

        read_word();  // 1 element left
        check_empty_flags(1'b0, 1'b1);  // empty=0, aempty=1 (almost empty)
        check_read_data(8'h11);

        // ============================================
        // Test 6: Read last word, empty should assert
        // ============================================
        $display("Test 6: Read last word, check empty asserts");
        read_word();  // 0 elements left
        check_empty_flags(1'b1, 1'b1);  // empty=1, aempty=1
        check_read_data(8'h22);

        // ============================================
        // Test 7: Write-read-write sequence to verify flag transitions
        // ============================================
        $display("Test 7: Write-read-write sequence");
        write_word(8'h33);  // 1 element
        check_empty_flags(1'b0, 1'b1);  // empty=0, aempty=1

        write_word(8'h44);  // 2 elements
        check_empty_flags(1'b0, 1'b0);  // empty=0, aempty=0

        read_word();  // 1 element
        check_empty_flags(1'b0, 1'b1);  // empty=0, aempty=1
        check_read_data(8'h33);

        write_word(8'h55);  // 2 elements
        check_empty_flags(1'b0, 1'b0);  // empty=0, aempty=0

        read_word();  // 1 element
        check_empty_flags(1'b0, 1'b1);  // empty=0, aempty=1
        check_read_data(8'h44);

        read_word();  // 0 elements
        check_empty_flags(1'b1, 1'b1);  // empty=1, aempty=1
        check_read_data(8'h55);

        // ============================================
        // Test 8: Verify empty flag prevents read (read while empty)
        // ============================================
        $display("Test 8: Read while empty - verify empty stays asserted");
        // Attempt a read while empty (rd_en asserted but FIFO empty)
        @(posedge rd_clk);
        rd_en <= 1;
        @(posedge rd_clk);
        rd_en <= 0;
        // Empty should remain asserted
        check_empty_flags(1'b1, 1'b1);

        // ============================================
        // Test 9: Rapid write/read toggling near empty boundary
        // ============================================
        $display("Test 9: Rapid toggling near empty boundary");
        write_word(8'h66);  // 1 element
        check_empty_flags(1'b0, 1'b1);

        read_word();  // 0 elements
        check_empty_flags(1'b1, 1'b1);
        check_read_data(8'h66);

        write_word(8'h77);  // 1 element
        check_empty_flags(1'b0, 1'b1);

        write_word(8'h88);  // 2 elements
        check_empty_flags(1'b0, 1'b0);

        read_word();  // 1 element
        check_empty_flags(1'b0, 1'b1);
        check_read_data(8'h77);

        read_word();  // 0 elements
        check_empty_flags(1'b1, 1'b1);
        check_read_data(8'h88);

        // ============================================
        // Test 10: Reset during operation, verify empty flags after reset
        // ============================================
        $display("Test 10: Reset during operation");
        write_word(8'h99);
        write_word(8'hAA);
        check_empty_flags(1'b0, 1'b0);  // 2 elements

        // Apply reset
        reset_all();
        check_empty_flags(1'b1, 1'b1);  // Should be empty after reset

        // All tests passed
        $display("PASS: [REQ_EMPTY_FLAGS]");
        $finish;
    end

endmodule
