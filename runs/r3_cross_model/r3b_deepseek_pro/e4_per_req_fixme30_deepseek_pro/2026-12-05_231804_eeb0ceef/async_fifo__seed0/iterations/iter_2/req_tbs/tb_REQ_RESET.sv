// Testbench for REQ_RESET requirement
// Verifies active-low reset behavior for write and read domains
module tb_REQ_RESET;

    // DUT parameters
    parameter W = 8;
    parameter DP = 4;
    parameter WR_FAST = 1;
    parameter RD_FAST = 1;
    parameter FULL_DP = DP;
    parameter EMPTY_DP = 0;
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
    always #5 wr_clk = ~wr_clk;   // 100 MHz write clock
    always #7 rd_clk = ~rd_clk;   // ~71.4 MHz read clock (asymmetric for async testing)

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

    // Task: Apply global reset to both domains and wait for stabilization
    task automatic apply_global_reset();
        begin
            wr_clk = 0;
            rd_clk = 0;
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 8'h00;

            // Hold both domains in reset for several cycles
            repeat(10) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // Release both resets simultaneously away from clock edges
            @(negedge wr_clk);
            @(negedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;

            // Wait for reset propagation and synchronization to settle
            repeat(20) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end
        end
    endtask

    // Task: Write a single data item into the FIFO
    task automatic write_data(input [W-1:0] data);
        begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask

    // Task: Read a single data item from the FIFO
    task automatic read_data(output [W-1:0] data);
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;
            // Wait for read data to settle
            repeat(3) @(posedge rd_clk);
            data = rd_data;
        end
    endtask

    // Task: Wait for cross-domain synchronization
    task automatic wait_sync(input int cycles);
        int i;
        begin
            for (i = 0; i < cycles; i = i + 1) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end
        end
    endtask

    // Task: Drain the FIFO by reading until empty
    task automatic drain_fifo();
        reg [W-1:0] dummy;
        begin
            while (empty !== 1'b1) begin
                read_data(dummy);
            end
        end
    endtask

    // Task: Verify aempty asserts when FIFO has few entries
    // Writes entries, then reads until aempty asserts, verifying threshold behavior
    task automatic verify_aempty_behavior();
        reg [W-1:0] rd_val;
        int i;
        begin
            $display("[REQ_RESET] Verifying aempty threshold behavior...");

            // Start from known empty state
            apply_global_reset();

            // Write DP-1 entries to fill almost completely
            for (i = 0; i < DP-1; i = i + 1) begin
                write_data(8'h10 + i);
                repeat(2) @(posedge wr_clk);
            end

            // Wait for synchronization
            wait_sync(15);

            // FIFO should not be empty, and aempty should be 0 (many entries)
            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 0 with %0d entries, got %b", DP-1, empty);
            end

            // Read entries until aempty asserts or FIFO becomes empty
            // aempty should assert when few entries remain (typically 1 or 2)
            while (empty !== 1'b1 && aempty !== 1'b1) begin
                read_data(rd_val);
                wait_sync(3);
            end

            // Verify aempty asserted before empty
            if (aempty !== 1'b1 && empty === 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] aempty did not assert before empty during drain");
            end

            $display("[REQ_RESET] aempty threshold behavior verified");
        end
    endtask

    // Task: Verify afull asserts when FIFO is nearly full
    task automatic verify_afull_behavior();
        reg [W-1:0] rd_val;
        int i;
        begin
            $display("[REQ_RESET] Verifying afull threshold behavior...");

            // Start from known empty state
            apply_global_reset();

            // Write entries until afull asserts or FIFO becomes full
            i = 0;
            while (full !== 1'b1 && afull !== 1'b1 && i < DP) begin
                write_data(8'h20 + i);
                i = i + 1;
                wait_sync(5);
            end

            // Verify afull asserted before full (or at same time)
            if (afull !== 1'b1 && full === 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] afull did not assert before full during fill");
            end

            $display("[REQ_RESET] afull threshold behavior verified");
        end
    endtask

    // Task: Test write reset behavior
    task automatic check_write_reset();
        reg [W-1:0] rd_val;
        begin
            $display("[REQ_RESET] Testing write reset behavior...");

            // Start from a known state: global reset first
            apply_global_reset();

            // Verify post-global-reset state: empty must be 1, full must be 0
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] full should be 0 after global reset, got %b", full);
            end
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after global reset, got %b", empty);
            end

            // Now apply write-only reset while read domain stays active
            @(negedge wr_clk);
            wr_reset_n = 0;

            // Hold write domain in reset for several cycles
            repeat(5) @(posedge wr_clk);

            // During write reset, full should be 0 (write pointer reset)
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] full should be 0 during write reset, got %b", full);
            end

            // Try to write during reset - should be ignored
            wr_en = 1;
            wr_data = 8'hAA;
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_en = 0;

            // Release write reset away from clock edge
            @(negedge wr_clk);
            wr_reset_n = 1;

            // Wait for reset propagation and synchronization
            wait_sync(20);

            // After write reset release, full should still be 0
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] full should be 0 after write reset release, got %b", full);
            end

            // Verify FIFO is functional: write and read back
            write_data(8'h5A);
            wait_sync(15);

            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 0 after write following write reset, got %b", empty);
            end

            read_data(rd_val);
            if (rd_val !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_RESET] read data mismatch after write reset: expected 0x5A, got 0x%02X", rd_val);
            end

            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after read following write reset, got %b", empty);
            end

            $display("[REQ_RESET] Write reset test passed");
        end
    endtask

    // Task: Test read reset behavior
    task automatic check_read_reset();
        reg [W-1:0] rd_val;
        begin
            $display("[REQ_RESET] Testing read reset behavior...");

            // Start from a known state: global reset first
            apply_global_reset();

            // Verify post-global-reset state
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after global reset, got %b", empty);
            end

            // Now apply read-only reset while write domain stays active
            @(negedge rd_clk);
            rd_reset_n = 0;

            // Hold read domain in reset for several cycles
            repeat(5) @(posedge rd_clk);

            // During read reset, empty should be 1 (read pointer reset)
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 during read reset, got %b", empty);
            end

            // Try to read during reset - should be ignored
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;

            // Release read reset away from clock edge
            @(negedge rd_clk);
            rd_reset_n = 1;

            // Wait for reset propagation and synchronization
            wait_sync(20);

            // After read reset release, empty should still be 1
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after read reset release, got %b", empty);
            end

            // Verify FIFO is functional: write and read back
            write_data(8'hA5);
            wait_sync(15);

            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 0 after write following read reset, got %b", empty);
            end

            read_data(rd_val);
            if (rd_val !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_RESET] read data mismatch after read reset: expected 0xA5, got 0x%02X", rd_val);
            end

            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after read following read reset, got %b", empty);
            end

            $display("[REQ_RESET] Read reset test passed");
        end
    endtask

    // Task: Test both domains reset simultaneously, then released
    task automatic check_both_reset_release();
        reg [W-1:0] rd_val;
        begin
            $display("[REQ_RESET] Testing both domains reset and release...");

            // Apply global reset
            apply_global_reset();

            // Check outputs after global reset: empty=1, full=0
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] full should be 0 after both reset release, got %b", full);
            end
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after both reset release, got %b", empty);
            end

            // Verify FIFO is functional after reset by writing and reading
            write_data(8'h5A);
            wait_sync(15);

            // Check that FIFO is not empty
            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 0 after write following reset, got %b", empty);
            end

            // Read the data back
            read_data(rd_val);

            // Check read data
            if (rd_val !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_RESET] read data mismatch after reset: expected 0x5A, got 0x%02X", rd_val);
            end

            // Check FIFO is empty again
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after read following reset, got %b", empty);
            end

            $display("[REQ_RESET] Both reset release test passed");
        end
    endtask

    // Task: Test write pointer reset while read domain active
    task automatic check_write_ptr_reset();
        reg [W-1:0] rd_val;
        int i;
        begin
            $display("[REQ_RESET] Testing write pointer reset with read domain active...");

            // Start with global reset to initialize both domains
            apply_global_reset();

            // Write two data items
            for (i = 0; i < 2; i = i + 1) begin
                write_data(8'h10 + i);
                repeat(2) @(posedge wr_clk);
            end

            // Wait for synchronization
            wait_sync(15);

            // Verify not empty
            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 0 after writes, got %b", empty);
            end

            // Now reset only write domain
            @(negedge wr_clk);
            wr_reset_n = 0;
            repeat(5) @(posedge wr_clk);

            // During write reset, full should be 0
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] full should be 0 during write-only reset, got %b", full);
            end

            // Release write reset
            @(negedge wr_clk);
            wr_reset_n = 1;

            // Wait for synchronization
            wait_sync(20);

            // After write reset, the write pointer is reset to 0
            // Drain the FIFO by reading until empty
            drain_fifo();

            // Now write fresh data and verify it can be read correctly
            write_data(8'h99);
            wait_sync(15);

            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 0 after write following write reset, got %b", empty);
            end

            read_data(rd_val);
            if (rd_val !== 8'h99) begin
                $fatal(1, "FAIL: [REQ_RESET] read data mismatch after write reset: expected 0x99, got 0x%02X", rd_val);
            end

            $display("[REQ_RESET] Write pointer reset test passed");
        end
    endtask

    // Task: Test read pointer reset while write domain active
    task automatic check_read_ptr_reset();
        reg [W-1:0] rd_val;
        int i;
        begin
            $display("[REQ_RESET] Testing read pointer reset with write domain active...");

            // Start with global reset to initialize both domains
            apply_global_reset();

            // Write two data items
            for (i = 0; i < 2; i = i + 1) begin
                write_data(8'h20 + i);
                repeat(2) @(posedge wr_clk);
            end

            // Wait for synchronization
            wait_sync(15);

            // Read one item to advance read pointer
            read_data(rd_val);
            if (rd_val !== 8'h20) begin
                $fatal(1, "FAIL: [REQ_RESET] first read data mismatch: expected 0x20, got 0x%02X", rd_val);
            end

            // Now reset only read domain
            @(negedge rd_clk);
            rd_reset_n = 0;
            repeat(5) @(posedge rd_clk);

            // During read reset, empty should be 1
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 during read-only reset, got %b", empty);
            end

            // Release read reset
            @(negedge rd_clk);
            rd_reset_n = 1;

            // Wait for synchronization
            wait_sync(20);

            // After read reset, the read pointer is reset to 0
            // Drain the FIFO by reading until empty
            drain_fifo();

            // Now write fresh data and verify it can be read correctly
            write_data(8'hDD);
            wait_sync(15);

            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 0 after write following read reset, got %b", empty);
            end

            read_data(rd_val);
            if (rd_val !== 8'hDD) begin
                $fatal(1, "FAIL: [REQ_RESET] read data mismatch after read reset: expected 0xDD, got 0x%02X", rd_val);
            end

            $display("[REQ_RESET] Read pointer reset test passed");
        end
    endtask

    // Task: Test synchronization registers are reset
    task automatic check_sync_registers_reset();
        reg [W-1:0] rd_val;
        int i;
        begin
            $display("[REQ_RESET] Testing synchronization register reset...");

            // Apply global reset
            apply_global_reset();

            // Write one entry and read it back to verify pointers are synchronized
            write_data(8'h33);
            wait_sync(15);

            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 0 after write, got %b", empty);
            end

            read_data(rd_val);
            if (rd_val !== 8'h33) begin
                $fatal(1, "FAIL: [REQ_RESET] read data mismatch: expected 0x33, got 0x%02X", rd_val);
            end

            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after read, got %b", empty);
            end

            // Now apply global reset again and verify clean state
            apply_global_reset();

            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] full should be 0 after second global reset, got %b", full);
            end
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after second global reset, got %b", empty);
            end

            // Verify functional again
            write_data(8'h77);
            wait_sync(15);
            read_data(rd_val);
            if (rd_val !== 8'h77) begin
                $fatal(1, "FAIL: [REQ_RESET] read data mismatch after second reset: expected 0x77, got 0x%02X", rd_val);
            end

            $display("[REQ_RESET] Synchronization register reset test passed");
        end
    endtask

    // Main test sequence
    initial begin
        $display("========================================");
        $display("Starting REQ_RESET testbench");
        $display("========================================");

        // Initialize signals
        wr_clk = 0;
        rd_clk = 0;
        wr_reset_n = 1;
        rd_reset_n = 1;
        wr_en = 0;
        rd_en = 0;
        wr_data = 8'h00;

        // Run all reset tests
        check_write_reset();
        check_read_reset();
        check_both_reset_release();
        check_write_ptr_reset();
        check_read_ptr_reset();
        check_sync_registers_reset();

        // Verify aempty and afull threshold behaviors
        verify_aempty_behavior();
        verify_afull_behavior();

        $display("========================================");
        $display("PASS: [REQ_RESET]");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

endmodule
