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

    // Task: Apply write reset and check write domain outputs
    task automatic check_write_reset();
        integer i;
        reg [W-1:0] dummy_data;
        begin
            $display("[REQ_RESET] Testing write reset behavior...");

            // Initialize clocks
            wr_clk = 0;
            rd_clk = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 8'h00;

            // Apply write reset (active low)
            wr_reset_n = 0;
            rd_reset_n = 1;  // Keep read domain out of reset for now

            // Wait several write clock cycles in reset
            repeat(5) @(posedge wr_clk);

            // Check that full is deasserted during reset
            // Note: full may be combinational or registered depending on WR_FAST
            // After reset, full should be 0
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] full should be 0 during write reset, got %b", full);
            end

            // Check that afull is deasserted during reset
            if (afull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] afull should be 0 during write reset, got %b", afull);
            end

            // Try to write during reset - should be ignored
            wr_en = 1;
            wr_data = 8'hAA;
            @(posedge wr_clk);
            @(negedge wr_clk);  // Move away from edge

            // Release write reset
            wr_reset_n = 1;
            wr_en = 0;

            // Wait for reset to propagate
            repeat(3) @(posedge wr_clk);

            // After reset release, FIFO should be empty from write perspective
            // full should still be 0
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] full should be 0 after write reset release, got %b", full);
            end

            $display("[REQ_RESET] Write reset test passed");
        end
    endtask

    // Task: Apply read reset and check read domain outputs
    task automatic check_read_reset();
        integer i;
        begin
            $display("[REQ_RESET] Testing read reset behavior...");

            // Initialize
            wr_clk = 0;
            rd_clk = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 8'h00;
            wr_reset_n = 1;
            rd_reset_n = 0;  // Read domain in reset

            // Wait several read clock cycles in reset
            repeat(5) @(posedge rd_clk);

            // Check that empty is asserted during reset
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 during read reset, got %b", empty);
            end

            // Check that aempty is asserted during reset
            if (aempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] aempty should be 1 during read reset, got %b", aempty);
            end

            // Try to read during reset - should be ignored
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);

            // Release read reset
            rd_reset_n = 1;
            rd_en = 0;

            // Wait for reset to propagate
            repeat(3) @(posedge rd_clk);

            // After reset release, FIFO should still be empty
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after read reset release, got %b", empty);
            end

            if (aempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] aempty should be 1 after read reset release, got %b", aempty);
            end

            $display("[REQ_RESET] Read reset test passed");
        end
    endtask

    // Task: Test both domains reset simultaneously, then released
    task automatic check_both_reset_release();
        integer i;
        reg [W-1:0] test_data;
        begin
            $display("[REQ_RESET] Testing both domains reset and release...");

            // Apply reset to both domains
            wr_clk = 0;
            rd_clk = 0;
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 8'h00;

            // Hold in reset for several cycles
            repeat(10) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // Check outputs during reset
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] full should be 0 during both reset, got %b", full);
            end
            if (afull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] afull should be 0 during both reset, got %b", afull);
            end
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 during both reset, got %b", empty);
            end
            if (aempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] aempty should be 1 during both reset, got %b", aempty);
            end

            // Release both resets simultaneously
            @(negedge wr_clk);
            @(negedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;

            // Wait for reset propagation and synchronization
            repeat(20) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // After reset release, FIFO should be empty
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after both reset release, got %b", empty);
            end
            if (aempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] aempty should be 1 after both reset release, got %b", aempty);
            end
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] full should be 0 after both reset release, got %b", full);
            end
            if (afull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] afull should be 0 after both reset release, got %b", afull);
            end

            // Verify FIFO is functional after reset by writing and reading
            // Write one data item
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = 8'h5A;
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_en = 0;

            // Wait for synchronization
            repeat(10) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // Check that FIFO is not empty
            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 0 after write following reset, got %b", empty);
            end

            // Read the data back
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;

            // Wait for read data to settle
            repeat(5) @(posedge rd_clk);

            // Check read data
            if (rd_data !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_RESET] read data mismatch after reset: expected 0x5A, got 0x%02X", rd_data);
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
        integer i;
        reg [W-1:0] test_data;
        begin
            $display("[REQ_RESET] Testing write pointer reset with read domain active...");

            // Start with both domains out of reset
            wr_clk = 0;
            rd_clk = 0;
            wr_reset_n = 1;
            rd_reset_n = 1;
            wr_en = 0;
            rd_en = 0;
            wr_data = 8'h00;

            // Wait for initial stabilization
            repeat(5) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // Write two data items
            for (i = 0; i < 2; i = i + 1) begin
                @(negedge wr_clk);
                wr_en = 1;
                wr_data = 8'h10 + i;
                @(posedge wr_clk);
                @(negedge wr_clk);
                wr_en = 0;
                repeat(2) @(posedge wr_clk);
            end

            // Wait for synchronization
            repeat(10) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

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
            repeat(20) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // After write reset, the write pointer should be reset
            // The read domain should still see the old data? Or should it be empty?
            // According to spec, write reset initializes write domain pointers
            // This means the write pointer goes to 0, but read pointer may still be at old position
            // The FIFO may show as empty or have stale data depending on implementation
            // We just verify that the FIFO is functional after this

            // Write new data and verify it can be read
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = 8'h77;
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_en = 0;

            // Wait for synchronization
            repeat(15) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // Read until empty, checking for our data
            // First, read any stale data
            while (empty !== 1'b1) begin
                @(negedge rd_clk);
                rd_en = 1;
                @(posedge rd_clk);
                @(negedge rd_clk);
                rd_en = 0;
                repeat(2) @(posedge rd_clk);
            end

            // Now write and read fresh data
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = 8'h99;
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_en = 0;

            repeat(15) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 0 after write following write reset, got %b", empty);
            end

            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;

            repeat(5) @(posedge rd_clk);

            if (rd_data !== 8'h99) begin
                $fatal(1, "FAIL: [REQ_RESET] read data mismatch after write reset: expected 0x99, got 0x%02X", rd_data);
            end

            $display("[REQ_RESET] Write pointer reset test passed");
        end
    endtask

    // Task: Test read pointer reset while write domain active
    task automatic check_read_ptr_reset();
        integer i;
        reg [W-1:0] test_data;
        begin
            $display("[REQ_RESET] Testing read pointer reset with write domain active...");

            // Start with both domains out of reset
            wr_clk = 0;
            rd_clk = 0;
            wr_reset_n = 1;
            rd_reset_n = 1;
            wr_en = 0;
            rd_en = 0;
            wr_data = 8'h00;

            // Wait for initial stabilization
            repeat(5) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // Write two data items
            for (i = 0; i < 2; i = i + 1) begin
                @(negedge wr_clk);
                wr_en = 1;
                wr_data = 8'h20 + i;
                @(posedge wr_clk);
                @(negedge wr_clk);
                wr_en = 0;
                repeat(2) @(posedge wr_clk);
            end

            // Wait for synchronization
            repeat(10) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // Read one item
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;
            repeat(5) @(posedge rd_clk);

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
            repeat(20) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // After read reset, the read pointer is reset to 0
            // The write pointer may have advanced, so FIFO may show as not empty
            // We just verify functionality

            // Write fresh data and verify it can be read
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = 8'hBB;
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_en = 0;

            repeat(15) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // Read until we get our data or FIFO empty
            // Since read pointer was reset, we might read old data first
            // Just verify we can eventually read and write correctly
            repeat(DP + 2) begin
                if (empty === 1'b1) begin
                    // Write more data
                    @(negedge wr_clk);
                    wr_en = 1;
                    wr_data = 8'hCC;
                    @(posedge wr_clk);
                    @(negedge wr_clk);
                    wr_en = 0;
                    repeat(10) begin
                        @(posedge wr_clk);
                        @(posedge rd_clk);
                    end
                end
                if (empty !== 1'b1) begin
                    @(negedge rd_clk);
                    rd_en = 1;
                    @(posedge rd_clk);
                    @(negedge rd_clk);
                    rd_en = 0;
                    repeat(2) @(posedge rd_clk);
                end
            end

            // Final check: write and read one item
            // First drain FIFO
            while (empty !== 1'b1) begin
                @(negedge rd_clk);
                rd_en = 1;
                @(posedge rd_clk);
                @(negedge rd_clk);
                rd_en = 0;
                repeat(2) @(posedge rd_clk);
            end

            // Write and read
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = 8'hDD;
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_en = 0;

            repeat(15) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] empty should be 0 after write following read reset, got %b", empty);
            end

            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;

            repeat(5) @(posedge rd_clk);

            if (rd_data !== 8'hDD) begin
                $fatal(1, "FAIL: [REQ_RESET] read data mismatch after read reset: expected 0xDD, got 0x%02X", rd_data);
            end

            $display("[REQ_RESET] Read pointer reset test passed");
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

        $display("========================================");
        $display("PASS: [REQ_RESET]");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

endmodule
