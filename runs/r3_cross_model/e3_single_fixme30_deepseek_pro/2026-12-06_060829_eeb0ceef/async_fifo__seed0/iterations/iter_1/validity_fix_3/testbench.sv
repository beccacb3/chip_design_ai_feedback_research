// Self-checking testbench for async_fifo
// Covers all requirement groups: REQ_RESET, REQ_WRITE, REQ_READ, REQ_FULL_FLAGS,
// REQ_EMPTY_FLAGS, REQ_CLOCK_DOMAIN_SYNC, REQ_POINTER_WRAPAROUND, REQ_INDEPENDENT_OPERATION

`timescale 1ns / 1ps

module tb_async_fifo;

    // DUT parameters (matching specification defaults)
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

    // Testbench-local constants
    localparam CLK_PERIOD_WR = 10;
    localparam CLK_PERIOD_RD = 13;  // Different period to exercise async behavior
    localparam SYNC_DELAY = 10;     // Allow time for synchronization across domains

    // DUT signals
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

    // Expected state tracking
    logic [W-1:0] expected_mem [0:DP-1];
    logic [AW:0] expected_wr_ptr;   // Extra bit for full/empty detection
    logic [AW:0] expected_rd_ptr;
    logic [W-1:0] expected_rd_data;
    logic expected_full;
    logic expected_empty;
    logic expected_afull;
    logic expected_aempty;

    // Test control
    integer test_num;
    integer i;
    integer k;

    // Instantiate DUT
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
    initial begin
        wr_clk = 0;
        forever #(CLK_PERIOD_WR/2) wr_clk = ~wr_clk;
    end

    initial begin
        rd_clk = 0;
        forever #(CLK_PERIOD_RD/2) rd_clk = ~rd_clk;
    end

    // Helper functions
    function automatic [AW:0] binary_to_gray(input [AW:0] bin);
        binary_to_gray = bin ^ (bin >> 1);
    endfunction

    function automatic [AW:0] gray_to_binary(input [AW:0] gray);
        integer j;
        logic [AW:0] temp;
        temp = gray;
        for (j = AW-1; j >= 0; j = j - 1) begin
            temp[j] = temp[j+1] ^ gray[j];
        end
        gray_to_binary = temp;
    endfunction

    // Update expected state after write
    task automatic update_expected_write;
        input logic [W-1:0] data;
        expected_mem[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1'b1;
    endtask

    // Update expected state after read
    task automatic update_expected_read;
        expected_rd_data = expected_mem[expected_rd_ptr[AW-1:0]];
        expected_rd_ptr = expected_rd_ptr + 1'b1;
    endtask

    // Calculate expected flags
    task automatic calc_expected_flags;
        logic [AW:0] wr_cnt;
        logic [AW:0] wr_ptr_tmp;
        logic [AW:0] rd_ptr_tmp;
        
        wr_ptr_tmp = expected_wr_ptr;
        rd_ptr_tmp = expected_rd_ptr;
        
        // Calculate occupancy using extra MSB for wraparound detection
        if (wr_ptr_tmp[AW] == rd_ptr_tmp[AW]) begin
            wr_cnt = wr_ptr_tmp - rd_ptr_tmp;
        end else begin
            wr_cnt = (DP + wr_ptr_tmp[AW-1:0]) - rd_ptr_tmp[AW-1:0];
        end
        
        // Full/empty flags
        expected_full = (wr_cnt == DP);
        expected_empty = (wr_cnt == 0);
        
        // Almost full/empty (thresholds: afull when count >= DP-1, aempty when count <= 1)
        expected_afull = (wr_cnt >= (DP - 1));
        expected_aempty = (wr_cnt <= 1);
    endtask

    // Wait for synchronization to settle
    task automatic wait_sync;
        repeat(SYNC_DELAY) @(posedge wr_clk);
        repeat(SYNC_DELAY) @(posedge rd_clk);
    endtask

    // Reset DUT and expected state
    task automatic reset_dut;
        integer k;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        repeat(5) @(posedg wr_clk);
        repeat(5) @(posedg rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat(5) @(posedg wr_clk);
        repeat(5) @(posedg rd_clk);
        
        // Initialize expected state
        for (k = 0; k < DP; k = k + 1) begin
            expected_mem[k] = 0;
        end
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_rd_data = 0;
        expected_full = 0;
        expected_empty = 1;
        expected_afull = 0;
        expected_aempty = 1;
    endtask

    // Check DUT outputs against expected
    task automatic check_outputs;
        input string check_name;
        // Check empty flag
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL [%0s]: empty mismatch. Expected %0b, got %0b", check_name, expected_empty, empty);
        end
        // Check full flag
        if (full !== expected_full) begin
            $fatal(1, "FAIL [%0s]: full mismatch. Expected %0b, got %0b", check_name, expected_full, full);
        end
        // Check almost empty
        if (aempty !== expected_aempty) begin
            $fatal(1, "FAIL [%0s]: aempty mismatch. Expected %0b, got %0b", check_name, expected_aempty, aempty);
        end
        // Check almost full
        if (afull !== expected_afull) begin
            $fatal(1, "FAIL [%0s]: afull mismatch. Expected %0b, got %0b", check_name, expected_afull, afull);
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting async_fifo testbench...");
        test_num = 0;
        
        // =============================================
        // [REQ_RESET] Test reset behavior
        // =============================================
        $display("Test %0d: [REQ_RESET] Reset initialization", test_num);
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        repeat(10) @(posedge wr_clk);
        repeat(10) @(posedge rd_clk);
        
        // Release reset and wait for stabilization
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        
        // Wait for synchronization to complete before checking flags
        wait_sync();
        
        // After reset release and synchronization, FIFO should be empty
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL [REQ_RESET]: FIFO not empty after reset");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL [REQ_RESET]: FIFO full after reset");
        end
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL [REQ_RESET]: aempty not asserted after reset");
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL [REQ_RESET]: afull asserted after reset");
        end
        
        // Initialize expected state
        for (i = 0; i < DP; i = i + 1) begin
            expected_mem[i] = 0;
        end
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_rd_data = 0;
        expected_full = 0;
        expected_empty = 1;
        expected_afull = 0;
        expected_aempty = 1;
        
        check_outputs("REQ_RESET_after_release");
        $display("Test %0d PASSED", test_num);
        test_num = test_num + 1;        
        // =============================================
        // [REQ_WRITE] Test write operations
        // =============================================
        $display("Test %0d: [REQ_WRITE] Write operations", test_num);
        
        // Write zero data
        wr_data = 8'h00;
        wr_en = 1;
        @(posedge wr_clk);
        wr_en = 0;
        update_expected_write(8'h00);
        calc_expected_flags();
        wait_sync();
        check_outputs("REQ_WRITE_write_zero");
        
        // Write non-zero data
        wr_data = 8'hAA;
        wr_en = 1;
        @(posedge wr_clk);
        wr_en = 0;
        update_expected_write(8'hAA);
        calc_expected_flags();
        wait_sync();
        check_outputs("REQ_WRITE_write_nonzero");
        
        // Write disabled (should not change state)
        wr_data = 8'hFF;
        wr_en = 0;
        @(posedge wr_clk);
        // Expected state unchanged
        wait_sync();
        check_outputs("REQ_WRITE_write_disabled");
        
        $display("Test %0d PASSED", test_num);
        test_num = test_num + 1;        
        // =============================================
        // [REQ_READ] Test read operations
        // =============================================
        $display("Test %0d: [REQ_READ] Read operations", test_num);
        
        // Read first written data (0x00)
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        update_expected_read();
        calc_expected_flags();
        wait_sync();
        if (rd_data != expected_rd_data) begin
            $fatal(1, "FAIL [REQ_READ]: Read data mismatch. Expected %0h, got %0h", expected_rd_data, rd_data);
        end
        check_outputs("REQ_READ_read_first");
        
        // Read second written data (0xAA)
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        update_expected_read();
        calc_expected_flags();
        wait_sync();
        if (rd_data != expected_rd_data) begin
            $fatal(1, "FAIL [REQ_READ]: Read data mismatch. Expected %0h, got %0h", expected_rd_data, rd_data);
        end
        check_outputs("REQ_READ_read_second");
        
        // Read disabled (should not change state)
        rd_en = 0;
        @(posedge rd_clk);
        wait_sync();
        check_outputs("REQ_READ_read_disabled");
        
        $display("Test %0d PASSED", test_num);
        test_num = test_num + 1;        
        // =============================================
        // [REQ_FULL_FLAGS] Test full and almost-full flags
        // =============================================
        $display("Test %0d: [REQ_FULL_FLAGS] Full and almost-full flags", test_num);
        
        // Reset to start fresh
        reset_dut();
        wait_sync();
        
        // Fill FIFO to almost full (DP-1 = 3 entries)
        for (i = 0; i < DP-1; i = i + 1) begin
            wr_data = 8'(i + 1);
            wr_en = 1;
            @(posedge wr_clk);
            wr_en = 0;
            update_expected_write(8'(i + 1));
        end
        calc_expected_flags();
        wait_sync();
        check_outputs("REQ_FULL_FLAGS_almost_full");
        if (afull != 1'b1) begin
            $fatal(1, "FAIL [REQ_FULL_FLAGS]: afull not asserted when count = DP-1");
        end
        if (full != 1'b0) begin
            $fatal(1, "FAIL [REQ_FULL_FLAGS]: full asserted prematurely");
        end
        
        // Fill last entry to make full
        wr_data = 8'hFF;
        wr_en = 1;
        @(posedge wr_clk);
        wr_en = 0;
        update_expected_write(8'hFF);
        calc_expected_flags();
        wait_sync();
        check_outputs("REQ_FULL_FLAGS_full");
        if (full != 1'b1) begin
            $fatal(1, "FAIL [REQ_FULL_FLAGS]: full not asserted when FIFO full");
        end
        
        // Read one entry to deassert full
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        update_expected_read();
        calc_expected_flags();
        wait_sync();
        check_outputs("REQ_FULL_FLAGS_full_deasserted");
        if (full != 1'b0) begin
            $fatal(1, "FAIL [REQ_FULL_FLAGS]: full not deasserted after read");
        end
        
        $display("Test %0d PASSED", test_num);
        test_num = test_num + 1;        
        // =============================================
        // [REQ_EMPTY_FLAGS] Test empty and almost-empty flags
        // =============================================
        $display("Test %0d: [REQ_EMPTY_FLAGS] Empty and almost-empty flags", test_num);
        
        // Reset
        reset_dut();
        wait_sync();
        
        // Write one entry, then read to almost empty
        wr_data = 8'h55;
        wr_en = 1;
        @(posedge wr_clk);
        wr_en = 0;
        update_expected_write(8'h55);
        calc_expected_flags();
        wait_sync();
        
        // Read that entry - should become empty
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        update_expected_read();
        calc_expected_flags();
        wait_sync();
        check_outputs("REQ_EMPTY_FLAGS_empty");
        if (empty != 1'b1) begin
            $fatal(1, "FAIL [REQ_EMPTY_FLAGS]: empty not asserted when FIFO empty");
        end
        if (aempty != 1'b1) begin
            $fatal(1, "FAIL [REQ_EMPTY_FLAGS]: aempty not asserted when empty");
        end
        
        // Write two entries to test almost empty
        wr_data = 8'h11;
        wr_en = 1;
        @(posedge wr_clk);
        wr_en = 0;
        update_expected_write(8'h11);
        calc_expected_flags();
        wait_sync();
        
        wr_data = 8'h22;
        wr_en = 1;
        @(posedge wr_clk);
        wr_en = 0;
        update_expected_write(8'h22);
        calc_expected_flags();
        wait_sync();
        
        // Read one - should be almost empty (1 entry left)
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        update_expected_read();
        calc_expected_flags();
        wait_sync();
        check_outputs("REQ_EMPTY_FLAGS_almost_empty");
        if (aempty != 1'b1) begin
            $fatal(1, "FAIL [REQ_EMPTY_FLAGS]: aempty not asserted with 1 entry");
        end
        if (empty != 1'b0) begin
            $fatal(1, "FAIL [REQ_EMPTY_FLAGS]: empty asserted prematurely");
        end
        
        $display("Test %0d PASSED", test_num);
        test_num = test_num + 1;        
        // =============================================
        // [REQ_CLOCK_DOMAIN_SYNC] Test clock domain synchronization
        // =============================================
        $display("Test %0d: [REQ_CLOCK_DOMAIN_SYNC] Clock domain synchronization", test_num);
        
        reset_dut();
        wait_sync();
        
        // Write in write domain, verify read domain sees data after sync
        wr_data = 8'hAB;
        wr_en = 1;
        @(posedge wr_clk);
        wr_en = 0;
        update_expected_write(8'hAB);
        calc_expected_flags();
        
        // Wait for synchronization
        wait_sync();
        
        // Read in read domain
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        update_expected_read();
        calc_expected_flags();
        wait_sync();
        
        if (rd_data != 8'hAB) begin
            $fatal(1, "FAIL [REQ_CLOCK_DOMAIN_SYNC]: Data not synchronized correctly. Expected %0h, got %0h", 8'hAB, rd_data);
        end
        check_outputs("REQ_CLOCK_DOMAIN_SYNC");
        
        $display("Test %0d PASSED", test_num);
        test_num = test_num + 1;
        
        // ============================================
        // [REQ_POINTER_WRAPAROUND] Test pointer wraparound
        // ============================================
        $display("Test %0d: [REQ_POINTER_WRAPAROUND] Pointer wraparound", test_num);
        
        reset_dut();
        wait_sync();
        
        // Fill FIFO completely
        for (i = 0; i < DP; i = i + 1) begin
            wr_data = 8'(i);
            wr_en = 1;
            @(posedge wr_clk);
            wr_en = 0;
            update_expected_write(8'(i));
        end
        calc_expected_flags();
        wait_sync();
        check_outputs("REQ_POINTER_WRAPAROUND_full");
        
        // Read all entries
        for (i = 0; i < DP; i = i + 1) begin
            rd_en = 1;
            @(posedge rd_clk);
            rd_en = 0;
            update_expected_read();
            if (rd_data != 8'(i)) begin
                $fatal(1, "FAIL [REQ_POINTER_WRAPAROUND]: Read data mismatch at index %0d. Expected %0h, got %0h", i, 8'(i), rd_data);
            end
        end
        calc_expected_flags();
        wait_sync();
        check_outputs("REQ_POINTER_WRAPAROUND_empty");
        
        // Write again to test wraparound
        wr_data = 8'hDE;
        wr_en = 1;
        @(posedge wr_clk);
        wr_en = 0;
        update_expected_write(8'hDE);
        calc_expected_flags();
        wait_sync();
        
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        update_expected_read();
        calc_expected_flags();
        wait_sync();
        if (rd_data != 8'hDE) begin
            $fatal(1, "FAIL [REQ_POINTER_WRAPAROUND]: Wraparound data mismatch. Expected %0h, got %0h", 8'hDE, rd_data);
        end
        
        $display("Test %0d PASSED", test_num);
        test_num = test_num + 1;        
        // =============================================
        // [REQ_INDEPENDENT_OPERATION] Test independent read/write operations
        // =============================================
        $display("Test %0d: [REQ_INDEPENDENT_OPERATION] Independent operations", test_num);
        
        reset_dut();
        wait_sync();
        
        // Perform interleaved write and read operations deterministically
        // Write 2, read 1, write 2, read 2, write 1, read 2
        // This exercises concurrent-like behavior without thread races
        
        // Write 2 entries
        for (i = 0; i < 2; i = i + 1) begin
            wr_data = 8'(i + 10);
            wr_en = 1;
            @(posedge wr_clk);
            wr_en = 0;
            update_expected_write(8'(i + 10));
        end
        calc_expected_flags();
        wait_sync();
        check_outputs("REQ_INDEPENDENT_OPERATION_step1");
        
        // Read 1 entry
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        update_expected_read();
        calc_expected_flags();
        wait_sync();
        if (rd_data != 8'h0A) begin
            $fatal(1, "FAIL [REQ_INDEPENDENT_OPERATION]: Step1 read mismatch. Expected %0h, got %0h", 8'h0A, rd_data);
        end
        check_outputs("REQ_INDEPENDENT_OPERATION_step2");
        
        // Write 2 more entries
        for (i = 2; i < 4; i = i + 1) begin
            wr_data = 8'(i + 10);
            wr_en = 1;
            @(posedge wr_clk);
            wr_en = 0;
            update_expected_write(8'(i + 10));
        end
        calc_expected_flags();
        wait_sync();
        check_outputs("REQ_INDEPENDENT_OPERATION_step3");
        
        // Read 2 entries
        for (i = 0; i < 2; i = i + 1) begin
            rd_en = 1;
            @(posedge rd_clk);
            rd_en = 0;
            update_expected_read();
            calc_expected_flags();
            wait_sync();
            if (rd_data != 8'(i + 11)) begin
                $fatal(1, "FAIL [REQ_INDEPENDENT_OPERATION]: Step3 read mismatch at %0d. Expected %0h, got %0h", i, 8'(i + 11), rd_data);
            end
        end
        check_outputs("REQ_INDEPENDENT_OPERATION_step4");
        
        // Write 1 more entry
        wr_data = 8'h1E;
        wr_en = 1;
        @(posedge wr_clk);
        wr_en = 0;
        update_expected_write(8'h1E);
        calc_expected_flags();
        wait_sync();
        check_outputs("REQ_INDEPENDENT_OPERATION_step5");
        
        // Read remaining 2 entries
        for (i = 0; i < 2; i = i + 1) begin
            rd_en = 1;
            @(posedge rd_clk);
            rd_en = 0;
            update_expected_read();
            calc_expected_flags();
            wait_sync();
            if (i == 0) begin
                if (rd_data != 8'h0D) begin
                    $fatal(1, "FAIL [REQ_INDEPENDENT_OPERATION]: Step5 read mismatch. Expected %0h, got %0h", 8'h0D, rd_data);
                end
            end else begin
                if (rd_data != 8'h1E) begin
                    $fatal(1, "FAIL [REQ_INDEPENDENT_OPERATION]: Step5 read mismatch. Expected %0h, got %0h", 8'h1E, rd_data);
                end
            end
        end
        calc_expected_flags();
        wait_sync();
        check_outputs("REQ_INDEPENDENT_OPERATION_step6");
        
        $display("Test %0d PASSED", test_num);
        test_num = test_num + 1;
        
        // ============================================
        // Additional corner cases
        // ============================================
        $display("Test %0d: Corner cases", test_num);
        
        // Test write when full (should be ignored)
        reset_dut();
        wait_sync();
        
        // Fill FIFO
        for (i = 0; i < DP; i = i + 1) begin
            wr_data = 8'(i);
            wr_en = 1;
            @(posedge wr_clk);
            wr_en = 0;
            update_expected_write(8'(i));
        end
        calc_expected_flags();
        wait_sync();
        
        // Attempt write when full
        wr_data = 8'hFF;
        wr_en = 1;
        @(posedge wr_clk);
        wr_en = 0;
        // Expected state should not change
        wait_sync();
        check_outputs("corner_write_full");
        
        // Test read when empty (should be ignored)
        reset_dut();
        wait_sync();
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        wait_sync();
        check_outputs("corner_read_empty");
        
        // Test last address write/read
        reset_dut();
        wait_sync();
        // Write to all addresses
        for (i = 0; i < DP; i = i + 1) begin
            wr_data = 8'(i + 10);
            wr_en = 1;
            @(posedge wr_clk);
            wr_en = 0;
            update_expected_write(8'(i + 10));
        end
        calc_expected_flags();
        wait_sync();
        
        // Read from all addresses
        for (i = 0; i < DP; i = i + 1) begin
            rd_en = 1;
            @(posedge rd_clk);
            rd_en = 0;
            update_expected_read();
            if (rd_data != 8'(i + 10)) begin
                $fatal(1, "FAIL [corner]: Last address read mismatch. Expected %0h, got %0h", 8'(i + 10), rd_data);
            end
        end
        
        $display("Test %0d PASSED", test_num);
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Timeout - tests did not complete");
    end

endmodule
