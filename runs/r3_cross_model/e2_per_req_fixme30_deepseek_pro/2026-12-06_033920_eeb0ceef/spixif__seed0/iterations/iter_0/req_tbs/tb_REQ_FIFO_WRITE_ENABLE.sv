module tb_REQ_FIFO_WRITE_ENABLE;

    // DUT signals
    reg        Rst;
    reg        Clk;
    reg        LSB;
    reg  [1:0] Mode;
    reg  [2:0] Rate;
    reg        DAV;
    wire       FRE;
    reg  [8:0] TD;
    wire       FWE;
    wire [7:0] RD;
    wire       SS;
    wire       SCK;
    wire       MOSI;
    reg        MISO;

    // DUT instantiation
    SPIxIF dut (
        .Rst  (Rst),
        .Clk  (Clk),
        .LSB  (LSB),
        .Mode (Mode),
        .Rate (Rate),
        .DAV  (DAV),
        .FRE  (FRE),
        .TD   (TD),
        .FWE  (FWE),
        .RD   (RD),
        .SS   (SS),
        .SCK  (SCK),
        .MOSI (MOSI),
        .MISO (MISO)
    );

    // Clock generation: 100 MHz (10 ns period)
    always #5 Clk = ~Clk;

    // Test variables
    integer test_num;
    integer bit_idx;
    reg [7:0] expected_rd;
    reg [7:0] tx_data;
    reg       rw_bit;

    // Helper: wait for N clock cycles
    task wait_clks(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Helper: reset the DUT
    task do_reset();
        Rst  <= 1'b1;
        DAV  <= 1'b0;
        TD   <= 9'd0;
        MISO <= 1'b0;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        wait_clks(5);
        Rst  <= 1'b0;
        wait_clks(2);
    endtask

    // Helper: configure SPI parameters
    task configure(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        wait_clks(1);
    endtask

    // Helper: start a transaction by asserting DAV with TD
    // Returns when SS goes low (transaction starts)
    task start_transaction(input [8:0] td_val);
        TD  <= td_val;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        // Wait for SS to go low indicating transaction start
        while (SS === 1'b1) @(posedge Clk);
    endtask

    // Helper: feed MISO data during a transaction
    // This task drives MISO on the appropriate SCK edge based on mode
    // and waits for the transaction to complete (FWE asserted)
    task feed_miso_and_wait_fwe(input [7:0] miso_data, input bit lsb_val);
        reg [7:0] miso_shift;
        integer   i;
        reg       prev_sck;
        reg       sck_edge;
        reg       sck_sample_edge;
        reg       cpol;
        reg       cpha;

        // Determine clock polarity and phase from Mode
        // Mode[1] = CPOL, Mode[0] = CPHA
        cpol = Mode[1];
        cpha = Mode[0];

        miso_shift = miso_data;
        prev_sck = SCK;

        // We need to drive MISO before the sampling edge
        // Sampling edge depends on CPHA:
        // CPHA=0: sample on first edge (which is the edge after SS goes low)
        // CPHA=1: sample on second edge
        // For CPHA=0, data is driven before the first SCK edge after SS low
        // For CPHA=1, data is driven before the second SCK edge after SS low

        // Wait for SS to go low
        while (SS === 1'b1) @(posedge Clk);

        // Now SS is low, we need to feed bits
        // The DUT shifts data on SCK edges. We'll drive MISO before each sampling edge.
        // We'll monitor SCK and drive MISO on the opposite edge (setup before sample)

        // For simplicity, we'll drive MISO on every posedge Clk when SCK changes
        // to the appropriate level, ensuring setup time before the DUT samples.

        // We'll count 8 bits
        for (i = 0; i < 8; i = i + 1) begin
            // Wait for SCK to change to the level that precedes the sampling edge
            // Sampling edge: if CPHA=0, first edge of SCK; if CPHA=1, second edge
            // Actually, we can just wait for SCK to toggle and drive MISO before
            // the next SCK edge that samples.

            // Wait for SCK to change
            @(posedge Clk);
            // Drive the next bit
            if (lsb_val)
                MISO <= miso_shift[0];
            else
                MISO <= miso_shift[7];

            // Wait for the SCK edge that samples (the DUT samples on SCK edge)
            // We'll wait until SCK toggles to the sampling state
            // Sampling occurs on: CPHA=0 -> first edge (SCK changes from idle to active)
            //                    CPHA=1 -> second edge (SCK changes from active to idle)
            // We'll just wait for SCK to toggle twice per bit (full cycle) and
            // update MISO after each sampling edge.

            // Wait for SCK to change (sampling edge)
            wait (SCK !== prev_sck);
            prev_sck = SCK;

            // Shift MISO data for next bit
            if (lsb_val)
                miso_shift = miso_shift >> 1;
            else
                miso_shift = miso_shift << 1;

            // If CPHA=0, we need to drive next bit before the next SCK edge
            // If CPHA=1, we drive before the next SCK edge (which is the second edge)
            // For now, we'll update MISO after each SCK edge
        end

        // Wait for FWE to be asserted
        while (FWE !== 1'b1) @(posedge Clk);
    endtask

    // Helper: run a complete transaction and check FWE
    task run_transaction_check_fwe(
        input [8:0] td_val,
        input [7:0] miso_data,
        input bit   lsb_val,
        input bit   expect_fwe
    );
        reg [7:0] expected;
        fork
            begin
                // Start transaction
                start_transaction(td_val);
            end
            begin
                // Feed MISO and wait for FWE
                feed_miso_and_wait_fwe(miso_data, lsb_val);
            end
        join

        // Check FWE
        if (expect_fwe) begin
            if (FWE !== 1'b1)
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected to be 1 but got %b", FWE);
            // Check received data
            expected = miso_data;
            if (RD !== expected)
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] RD expected 0x%h but got 0x%h", expected, RD);
        end else begin
            if (FWE !== 1'b0)
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected to be 0 but got %b", FWE);
        end

        // Wait for transaction to fully complete (SS goes high)
        while (SS === 1'b0) @(posedge Clk);
        wait_clks(2);
    endtask

    // ============================================================
    // Test: fifo_write_ready
    // Description: Verify FWE is asserted when RdEn is set and
    // terminal count is reached (TC_BitCnt and CE_ISR), indicating
    // a full byte has been received.
    // ============================================================
    task test_fifo_write_ready();
        $display("Running test_fifo_write_ready...");

        // Test with various configurations
        // Mode 0 (CPOL=0, CPHA=0), MSB first, Rate=0
        configure(1'b0, 2'b00, 3'd0);
        run_transaction_check_fwe({1'b0, 8'hA5}, 8'h5A, 1'b0, 1'b1);

        // Mode 0, LSB first, Rate=0
        configure(1'b1, 2'b00, 3'd0);
        run_transaction_check_fwe({1'b0, 8'hA5}, 8'h5A, 1'b1, 1'b1);

        // Mode 1 (CPOL=0, CPHA=1), MSB first, Rate=0
        configure(1'b0, 2'b01, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h3C}, 8'hC3, 1'b0, 1'b1);

        // Mode 1, LSB first, Rate=0
        configure(1'b1, 2'b01, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h3C}, 8'hC3, 1'b1, 1'b1);

        // Mode 2 (CPOL=1, CPHA=0), MSB first, Rate=0
        configure(1'b0, 2'b10, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h55}, 8'hAA, 1'b0, 1'b1);

        // Mode 2, LSB first, Rate=0
        configure(1'b1, 2'b10, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h55}, 8'hAA, 1'b1, 1'b1);

        // Mode 3 (CPOL=1, CPHA=1), MSB first, Rate=0
        configure(1'b0, 2'b11, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h0F}, 8'hF0, 1'b0, 1'b1);

        // Mode 3, LSB first, Rate=0
        configure(1'b1, 2'b11, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h0F}, 8'hF0, 1'b1, 1'b1);

        // Test with different rates
        // Rate=1, Mode 0, MSB first
        configure(1'b0, 2'b00, 3'd1);
        run_transaction_check_fwe({1'b0, 8'h12}, 8'h34, 1'b0, 1'b1);

        // Rate=2, Mode 0, MSB first
        configure(1'b0, 2'b00, 3'd2);
        run_transaction_check_fwe({1'b0, 8'h56}, 8'h78, 1'b0, 1'b1);

        // Rate=3, Mode 0, MSB first
        configure(1'b0, 2'b00, 3'd3);
        run_transaction_check_fwe({1'b0, 8'h9A}, 8'hBC, 1'b0, 1'b1);

        // Rate=4, Mode 0, MSB first
        configure(1'b0, 2'b00, 3'd4);
        run_transaction_check_fwe({1'b0, 8'hDE}, 8'hF0, 1'b0, 1'b1);

        // Rate=7 (max), Mode 0, MSB first
        configure(1'b0, 2'b00, 3'd7);
        run_transaction_check_fwe({1'b0, 8'h11}, 8'h22, 1'b0, 1'b1);

        // Test with RW bit set
        configure(1'b0, 2'b00, 3'd0);
        run_transaction_check_fwe({1'b1, 8'h33}, 8'h44, 1'b0, 1'b1);

        // Test with all zeros
        configure(1'b0, 2'b00, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h00}, 8'h00, 1'b0, 1'b1);

        // Test with all ones
        configure(1'b0, 2'b00, 3'd0);
        run_transaction_check_fwe({1'b0, 8'hFF}, 8'hFF, 1'b0, 1'b1);

        $display("test_fifo_write_ready PASSED");
    endtask

    // ============================================================
    // Test: fifo_write_not_ready
    // Description: Verify FWE is NOT asserted when conditions are
    // not met (e.g., during reset, before transaction completes,
    // or when no transaction is active).
    // ============================================================
    task test_fifo_write_not_ready();
        $display("Running test_fifo_write_not_ready...");

        // After reset, FWE should be 0
        do_reset();
        if (FWE !== 1'b0)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 0 after reset, got %b", FWE);

        // Before any transaction, FWE should be 0
        configure(1'b0, 2'b00, 3'd0);
        wait_clks(5);
        if (FWE !== 1'b0)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 0 before transaction, got %b", FWE);

        // During a transaction (before completion), FWE should be 0
        // Start a transaction but don't complete it
        TD  <= {1'b0, 8'hA5};
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        // Wait for SS to go low
        while (SS === 1'b1) @(posedge Clk);
        // Now SS is low, transaction is in progress
        // Check FWE during transaction (should be 0)
        wait_clks(2);
        if (FWE !== 1'b0)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 0 during transaction, got %b", FWE);

        // Complete the transaction by feeding MISO
        // We need to feed MISO to allow the transaction to complete
        // For Mode 0, MSB first, feed 8'h5A
        MISO <= 1'b0; // Start with 0
        // Wait for transaction to complete
        while (FWE !== 1'b1) @(posedge Clk);
        // FWE should now be 1
        if (FWE !== 1'b1)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 1 after transaction, got %b", FWE);

        // After transaction completes, FWE should go back to 0
        // Wait for SS to go high
        while (SS === 1'b0) @(posedge Clk);
        wait_clks(2);
        // FWE might be a pulse, check it's 0 after transaction
        if (FWE !== 1'b0)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 0 after transaction complete, got %b", FWE);

        // Test with DAV asserted but no transaction started (should not happen normally,
        // but verify FWE stays 0)
        DAV <= 1'b1;
        wait_clks(2);
        DAV <= 1'b0;
        wait_clks(2);
        if (FWE !== 1'b0)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 0 when no transaction, got %b", FWE);

        $display("test_fifo_write_not_ready PASSED");
    endtask

    // ============================================================
    // Test: fifo_write_multiple_transactions
    // Description: Verify FWE is correctly asserted for multiple
    // back-to-back transactions.
    // ============================================================
    task test_fifo_write_multiple_transactions();
        integer i;
        reg [7:0] tx_data_arr [0:3];
        reg [7:0] rx_data_arr [0:3];

        $display("Running test_fifo_write_multiple_transactions...");

        tx_data_arr[0] = 8'h11;
        tx_data_arr[1] = 8'h22;
        tx_data_arr[2] = 8'h33;
        tx_data_arr[3] = 8'h44;

        rx_data_arr[0] = 8'hAA;
        rx_data_arr[1] = 8'hBB;
        rx_data_arr[2] = 8'hCC;
        rx_data_arr[3] = 8'hDD;

        configure(1'b0, 2'b00, 3'd0);

        for (i = 0; i < 4; i = i + 1) begin
            run_transaction_check_fwe({1'b0, tx_data_arr[i]}, rx_data_arr[i], 1'b0, 1'b1);
            // After each transaction, FWE should be 0
            wait_clks(2);
            if (FWE !== 1'b0)
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 0 between transactions, got %b", FWE);
        end

        $display("test_fifo_write_multiple_transactions PASSED");
    endtask

    // ============================================================
    // Test: fifo_write_edge_cases
    // Description: Verify FWE behavior with edge case data patterns
    // and rapid DAV assertions.
    // ============================================================
    task test_fifo_write_edge_cases();
        $display("Running test_fifo_write_edge_cases...");

        configure(1'b0, 2'b00, 3'd0);

        // Test with alternating bit patterns
        run_transaction_check_fwe({1'b0, 8'hAA}, 8'h55, 1'b0, 1'b1);
        wait_clks(2);

        // Test with single bit set
        run_transaction_check_fwe({1'b0, 8'h01}, 8'h80, 1'b0, 1'b1);
        wait_clks(2);

        run_transaction_check_fwe({1'b0, 8'h80}, 8'h01, 1'b0, 1'b1);
        wait_clks(2);

        // Test LSB first with edge patterns
        configure(1'b1, 2'b00, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h01}, 8'h80, 1'b1, 1'b1);
        wait_clks(2);

        run_transaction_check_fwe({1'b0, 8'h80}, 8'h01, 1'b1, 1'b1);
        wait_clks(2);

        // Test with maximum rate
        configure(1'b0, 2'b00, 3'd7);
        run_transaction_check_fwe({1'b0, 8'hFF}, 8'h00, 1'b0, 1'b1);
        wait_clks(2);

        // Test with Mode 3 and LSB first
        configure(1'b1, 2'b11, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h12}, 8'h34, 1'b1, 1'b1);
        wait_clks(2);

        $display("test_fifo_write_edge_cases PASSED");
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        Clk   = 1'b0;
        Rst   = 1'b1;
        DAV   = 1'b0;
        TD    = 9'd0;
        MISO  = 1'b0;
        LSB   = 1'b0;
        Mode  = 2'b00;
        Rate  = 3'd0;

        wait_clks(5);
        Rst = 1'b0;
        wait_clks(2);

        $display("============================================");
        $display("Starting REQ_FIFO_WRITE_ENABLE tests");
        $display("============================================");

        test_fifo_write_not_ready();
        test_fifo_write_ready();
        test_fifo_write_multiple_transactions();
        test_fifo_write_edge_cases();

        $display("============================================");
        $display("PASS: [REQ_FIFO_WRITE_ENABLE]");
        $display("============================================");
        $finish;
    end

endmodule
