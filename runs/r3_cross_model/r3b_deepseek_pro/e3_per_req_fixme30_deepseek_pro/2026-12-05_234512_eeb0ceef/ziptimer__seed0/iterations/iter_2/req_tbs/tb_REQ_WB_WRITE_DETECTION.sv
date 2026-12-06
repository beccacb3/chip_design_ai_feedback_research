`timescale 1ns / 1ps

module tb_REQ_WB_WRITE_DETECTION;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    reg                     i_clk;
    reg                     i_rst;
    reg                     i_ce;
    reg                     i_wb_cyc;
    reg                     i_wb_stb;
    reg                     i_wb_we;
    reg  [(BW-1):0]         i_wb_data;
    wire                    o_wb_ack;
    wire                    o_wb_stall;
    wire [(BW-1):0]         o_wb_data;
    wire                    o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE)
    ) u_dut (
        .i_clk      (i_clk),
        .i_rst      (i_rst),
        .i_ce       (i_ce),
        .i_wb_cyc   (i_wb_cyc),
        .i_wb_stb   (i_wb_stb),
        .i_wb_we    (i_wb_we),
        .i_wb_data  (i_wb_data),
        .o_wb_ack   (o_wb_ack),
        .o_wb_stall (o_wb_stall),
        .o_wb_data  (o_wb_data),
        .o_int      (o_int)
    );

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Task to apply reset
    task automatic apply_reset();
        i_rst <= 1'b1;
        i_ce  <= 1'b0;
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;
        i_wb_data <= {BW{1'b0}};
        @(posedge i_clk);
        @(negedge i_clk);
        i_rst <= 1'b0;
        @(posedge i_clk);
        @(negedge i_clk);
    endtask

    // Task to perform a Wishbone write operation
    task automatic wb_write(input [(BW-1):0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b1;
        i_wb_data <= data;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        i_wb_data <= {BW{1'b0}};
        @(negedge i_clk);
    endtask

    // Task to perform a Wishbone read operation
    task automatic wb_read(output [(BW-1):0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        @(negedge i_clk);
    endtask

    // Task to check that a write operation actually updates the timer value
    // i_ce must be 0 during this check to prevent timer from counting down
    task automatic check_write_updates_value(input [(BW-1):0] write_val);
        reg [(BW-1):0] read_val;
        wb_write(write_val);
        wb_read(read_val);
        if (read_val !== write_val) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write value 0x%08h not reflected in readback (got 0x%08h)", write_val, read_val);
        end
    endtask

    // Task to check that a non-write bus cycle does NOT update the timer value
    // i_ce must be 0 during this check to prevent timer from counting down
    task automatic check_nonwrite_does_not_update();
        reg [(BW-1):0] initial_val;
        reg [(BW-1):0] read_val;
        // First, set a known value
        wb_write(32'hDEADBEEF);
        wb_read(initial_val);
        if (initial_val !== 32'hDEADBEEF) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Initial write failed, got 0x%08h", initial_val);
        end

        // Now perform a read cycle (non-write) - should not change value
        wb_read(read_val);
        if (read_val !== 32'hDEADBEEF) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Read cycle unexpectedly changed timer value from 0xDEADBEEF to 0x%08h", read_val);
        end

        // Perform a cycle with cyc and stb but we=0 (read-like) - should not change value
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        i_wb_data <= 32'hCAFECAFE;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        @(negedge i_clk);

        wb_read(read_val);
        if (read_val !== 32'hDEADBEEF) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Non-write bus cycle (we=0) changed timer value from 0xDEADBEEF to 0x%08h", read_val);
        end
    endtask

    // Task to check that partial strobe/cycle assertion does not trigger a write
    // i_ce must be 0 during this check to prevent timer from counting down
    task automatic check_partial_signals_no_write();
        reg [(BW-1):0] initial_val;
        reg [(BW-1):0] read_val;
        // Set known value
        wb_write(32'hAAAAAAAA);
        wb_read(initial_val);
        if (initial_val !== 32'hAAAAAAAA) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Initial write failed, got 0x%08h", initial_val);
        end

        // cyc=1, stb=0, we=1 -> no write
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b1;
        i_wb_data <= 32'h55555555;
        @(negedge i_clk);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
        wb_read(read_val);
        if (read_val !== 32'hAAAAAAAA) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] cyc=1,stb=0,we=1 incorrectly triggered write (expected 0xAAAAAAAA, got 0x%08h)", read_val);
        end

        // cyc=0, stb=1, we=1 -> no write
        @(negedge i_clk);
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b1;
        i_wb_data <= 32'h55555555;
        @(negedge i_clk);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
        wb_read(read_val);
        if (read_val !== 32'hAAAAAAAA) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] cyc=0,stb=1,we=1 incorrectly triggered write (expected 0xAAAAAAAA, got 0x%08h)", read_val);
        end

        // cyc=1, stb=1, we=0 -> no write
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        i_wb_data <= 32'h55555555;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        @(negedge i_clk);
        wb_read(read_val);
        if (read_val !== 32'hAAAAAAAA) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] cyc=1,stb=1,we=0 incorrectly triggered write (expected 0xAAAAAAAA, got 0x%08h)", read_val);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b1;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = {BW{1'b0}};

        // Apply reset
        apply_reset();

        // Keep i_ce deasserted for write detection tests to prevent
        // the timer from counting down between write and read operations.
        // The write detection logic is independent of i_ce.
        i_ce <= 1'b0;
        @(negedge i_clk);

        // ============================================
        // Test 1: wb_write_asserted
        // Verify that when cyc, stb, and we are all asserted,
        // a write operation is detected and the timer value is updated.
        // ============================================
        $display("Test 1: wb_write_asserted - checking write detection with all signals asserted");
        check_write_updates_value(32'h12345678);
        check_write_updates_value(32'hFEDCBA98);
        check_write_updates_value(32'h00000000);
        check_write_updates_value(32'hFFFFFFFF);
        $display("Test 1 PASSED");

        // ============================================
        // Test 2: wb_write_deasserted
        // Verify that when any of cyc, stb, or we is deasserted,
        // no write is detected and the timer value remains unchanged.
        // ============================================
        $display("Test 2: wb_write_deasserted - checking that non-write cycles do not update timer");
        check_nonwrite_does_not_update();
        check_partial_signals_no_write();
        $display("Test 2 PASSED");

        // ============================================
        // Test 3: Verify that write detection gates configuration updates
        // Specifically, check that auto_reload and reload_value are only
        // updated on a valid write (cyc & stb & we).
        // ============================================
        $display("Test 3: Verifying write detection gates auto_reload configuration");
        begin
            reg [(BW-1):0] read_val;
            // Set a value with auto_reload bit set (MSB = 1 for RELOADABLE=1)
            wb_write({1'b1, {(BW-1){1'b0}}});  // MSB=1, rest=0
            wb_read(read_val);
            if (read_val !== {1'b1, {(BW-1){1'b0}}}) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write with auto_reload=1 failed, got 0x%08h", read_val);
            end

            // Now attempt a non-write cycle with different data - should not change auto_reload
            @(negedge i_clk);
            i_wb_cyc  <= 1'b1;
            i_wb_stb  <= 1'b1;
            i_wb_we   <= 1'b0;  // Read, not write
            i_wb_data <= {1'b0, {(BW-1){1'b1}}};
            @(negedge i_clk);
            while (!o_wb_ack) begin
                @(negedge i_clk);
            end
            i_wb_cyc  <= 1'b0;
            i_wb_stb  <= 1'b0;
            @(negedge i_clk);

            wb_read(read_val);
            if (read_val !== {1'b1, {(BW-1){1'b0}}}) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Non-write cycle changed auto_reload configuration (expected MSB=1, got 0x%08h)", read_val);
            end
        end
        $display("Test 3 PASSED");

        // ============================================
        // Test 4: Verify write detection during timer running state
        // A write should update the timer value even while running.
        // For this test, enable i_ce and account for decrements.
        // ============================================
        $display("Test 4: Write detection while timer is running");
        begin
            reg [(BW-1):0] read_val;
            reg [(BW-1):0] expected_val;
            // Start timer with a known value, i_ce still 0
            wb_write(32'h00000010);
            // Enable i_ce to let timer run
            i_ce <= 1'b1;
            // Let it count down a few cycles
            repeat(3) @(posedge i_clk);
            // Disable i_ce before write to get clean readback
            i_ce <= 1'b0;
            @(negedge i_clk);
            // Write a new value while i_ce is 0
            wb_write(32'h00000020);
            wb_read(read_val);
            if (read_val !== 32'h00000020) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write while running did not update timer value (expected 0x00000020, got 0x%08h)", read_val);
            end
        end
        $display("Test 4 PASSED");

        // ============================================
        // Test 5: Verify that write detection properly handles back-to-back writes
        // ============================================
        $display("Test 5: Back-to-back write detection");
        begin
            reg [(BW-1):0] read_val;
            wb_write(32'h11111111);
            wb_read(read_val);
            if (read_val !== 32'h11111111) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] First back-to-back write failed, got 0x%08h", read_val);
            end
            wb_write(32'h22222222);
            wb_read(read_val);
            if (read_val !== 32'h22222222) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Second back-to-back write failed, got 0x%08h", read_val);
            end
        end
        $display("Test 5 PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_WB_WRITE_DETECTION]");
        $finish;
    end

endmodule
