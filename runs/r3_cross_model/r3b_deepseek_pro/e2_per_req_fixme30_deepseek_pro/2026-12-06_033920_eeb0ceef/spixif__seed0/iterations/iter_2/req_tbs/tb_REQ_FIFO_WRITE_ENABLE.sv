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

    // Timeout constants
    localparam TIMEOUT_MAX = 100000;
    localparam GLOBAL_TIMEOUT_CYCLES = 10000000;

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

    // Helper: compute the number of Clk cycles per SCK half-period based on Rate
    function integer clks_per_sck_half(input [2:0] rate_val);
        clks_per_sck_half = rate_val + 1;
    endfunction

    // Helper: determine SCK idle level from Mode
    function bit sck_idle_level(input [1:0] mode_val);
        sck_idle_level = mode_val[1];
    endfunction

    // Helper: determine if first SCK edge is sampling edge
    function bit first_edge_is_sample(input [1:0] mode_val);
        first_edge_is_sample = (mode_val[0] == 1'b0);
    endfunction

    // Helper: drive MISO for one complete transaction
    // This task handles all SPI modes, LSB/MSB first, and rates.
    // It monitors SCK edges and drives MISO at the correct times.
    task drive_miso_transaction(
        input [7:0] miso_data,
        input bit   lsb_val,
        input [1:0] mode_val
    );
        reg [7:0] miso_shift;
        integer   bit_idx;
        bit       sck_prev;
        bit       sck_curr;
        integer   local_timeout;

        miso_shift = miso_data;

        // Drive first MISO bit before the first sampling edge
        if (lsb_val)
            MISO <= miso_shift[0];
        else
            MISO <= miso_shift[7];

        sck_prev = SCK;

        // For each of the 8 bits, wait for the sampling edge, then prepare next bit
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            // Wait for SCK to change (sampling edge for current bit)
            local_timeout = 0;
            while (SCK === sck_prev && local_timeout < TIMEOUT_MAX) begin
                @(posedge Clk);
                local_timeout = local_timeout + 1;
            end
            if (local_timeout >= TIMEOUT_MAX)
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for SCK edge (bit %0d)", bit_idx);

            sck_prev = SCK;

            // Shift MISO for next bit (if not last bit)
            if (bit_idx < 7) begin
                if (lsb_val)
                    miso_shift = miso_shift >> 1;
                else
                    miso_shift = miso_shift << 1;

                if (lsb_val)
                    MISO <= miso_shift[0];
                else
                    MISO <= miso_shift[7];
            end

            // Wait for the non-sampling edge (to complete the SCK cycle for this bit)
            if (bit_idx < 7) begin
                local_timeout = 0;
                while (SCK === sck_prev && local_timeout < TIMEOUT_MAX) begin
                    @(posedge Clk);
                    local_timeout = local_timeout + 1;
                end
                if (local_timeout >= TIMEOUT_MAX)
                    $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for SCK return edge (bit %0d)", bit_idx);
                sck_prev = SCK;
            end
        end
    endtask

    // Helper: run a complete transaction and check FWE
    task run_transaction_check_fwe(
        input [8:0] td_val,
        input [7:0] miso_data,
        input bit   lsb_val,
        input [1:0] mode_val,
        input [2:0] rate_val,
        input bit   expect_fwe
    );
        reg [7:0] expected_rd;
        integer   local_timeout;

        // Configure DUT
        configure(lsb_val, mode_val, rate_val);

        // Start transaction
        TD  <= td_val;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;

        // Wait for SS to go low with timeout
        local_timeout = 0;
        while (SS === 1'b1 && local_timeout < TIMEOUT_MAX) begin
            @(posedge Clk);
            local_timeout = local_timeout + 1;
        end
        if (local_timeout >= TIMEOUT_MAX)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for SS to go low");

        // Drive MISO for the entire transaction
        drive_miso_transaction(miso_data, lsb_val, mode_val);

        // Now wait for FWE assertion with timeout
        local_timeout = 0;
        while (FWE !== 1'b1 && local_timeout < TIMEOUT_MAX) begin
            @(posedge Clk);
            local_timeout = local_timeout + 1;
        end
        if (local_timeout >= TIMEOUT_MAX)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for FWE assertion");

        // Check FWE
        if (expect_fwe) begin
            if (FWE !== 1'b1)
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected to be 1 but got %b", FWE);
            // Check received data
            expected_rd = miso_data;
            if (RD !== expected_rd)
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] RD expected 0x%h but got 0x%h", expected_rd, RD);
        end else begin
            if (FWE !== 1'b0)
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected to be 0 but got %b", FWE);
        end

        // Wait for transaction to fully complete (SS goes high) with timeout
        local_timeout = 0;
        while (SS === 1'b0 && local_timeout < TIMEOUT_MAX) begin
            @(posedge Clk);
            local_timeout = local_timeout + 1;
        end
        if (local_timeout >= TIMEOUT_MAX)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for SS to go high");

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
        run_transaction_check_fwe({1'b0, 8'hA5}, 8'h5A, 1'b0, 2'b00, 3'd0, 1'b1);

        // Mode 0, LSB first, Rate=0
        run_transaction_check_fwe({1'b0, 8'hA5}, 8'h5A, 1'b1, 2'b00, 3'd0, 1'b1);

        // Mode 1 (CPOL=0, CPHA=1), MSB first, Rate=0
        run_transaction_check_fwe({1'b0, 8'h3C}, 8'hC3, 1'b0, 2'b01, 3'd0, 1'b1);

        // Mode 1, LSB first, Rate=0
        run_transaction_check_fwe({1'b0, 8'h3C}, 8'hC3, 1'b1, 2'b01, 3'd0, 1'b1);

        // Mode 2 (CPOL=1, CPHA=0), MSB first, Rate=0
        run_transaction_check_fwe({1'b0, 8'h55}, 8'hAA, 1'b0, 2'b10, 3'd0, 1'b1);

        // Mode 2, LSB first, Rate=0
        run_transaction_check_fwe({1'b0, 8'h55}, 8'hAA, 1'b1, 2'b10, 3'd0, 1'b1);

        // Mode 3 (CPOL=1, CPHA=1), MSB first, Rate=0
        run_transaction_check_fwe({1'b0, 8'h0F}, 8'hF0, 1'b0, 2'b11, 3'd0, 1'b1);

        // Mode 3, LSB first, Rate=0
        run_transaction_check_fwe({1'b0, 8'h0F}, 8'hF0, 1'b1, 2'b11, 3'd0, 1'b1);

        // Test with different rates
        // Rate=1, Mode 0, MSB first
        run_transaction_check_fwe({1'b0, 8'h12}, 8'h34, 1'b0, 2'b00, 3'd1, 1'b1);

        // Rate=2, Mode 0, MSB first
        run_transaction_check_fwe({1'b0, 8'h56}, 8'h78, 1'b0, 2'b00, 3'd2, 1'b1);

        // Rate=3, Mode 0, MSB first
        run_transaction_check_fwe({1'b0, 8'h9A}, 8'hBC, 1'b0, 2'b00, 3'd3, 1'b1);

        // Rate=4, Mode 0, MSB first
        run_transaction_check_fwe({1'b0, 8'hDE}, 8'hF0, 1'b0, 2'b00, 3'd4, 1'b1);

        // Rate=7 (max), Mode 0, MSB first
        run_transaction_check_fwe({1'b0, 8'h11}, 8'h22, 1'b0, 2'b00, 3'd7, 1'b1);

        // Test with RW bit set
        run_transaction_check_fwe({1'b1, 8'h33}, 8'h44, 1'b0, 2'b00, 3'd0, 1'b1);

        // Test with all zeros
        run_transaction_check_fwe({1'b0, 8'h00}, 8'h00, 1'b0, 2'b00, 3'd0, 1'b1);

        // Test with all ones
        run_transaction_check_fwe({1'b0, 8'hFF}, 8'hFF, 1'b0, 2'b00, 3'd0, 1'b1);

        $display("test_fifo_write_ready PASSED");
    endtask

    // ============================================================
    // Test: fifo_write_not_ready
    // Description: Verify FWE is NOT asserted when conditions are
    // not met (e.g., during reset, before transaction completes,
    // or when no transaction is active).
    // ============================================================
    task test_fifo_write_not_ready();
        integer local_timeout;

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
        // Start a transaction and check FWE mid-transaction
        TD  <= {1'b0, 8'hA5};
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;

        // Wait for SS to go low
        local_timeout = 0;
        while (SS === 1'b1 && local_timeout < TIMEOUT_MAX) begin
            @(posedge Clk);
            local_timeout = local_timeout + 1;
        end
        if (local_timeout >= TIMEOUT_MAX)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for SS low in not_ready test");

        // Now SS is low, transaction is in progress
        // Check FWE during transaction (should be 0)
        wait_clks(2);
        if (FWE !== 1'b0)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 0 during transaction, got %b", FWE);

        // Complete the transaction by properly driving MISO
        // Use the drive_miso_transaction task to properly feed MISO
        drive_miso_transaction(8'h5A, 1'b0, 2'b00);

        // Now wait for FWE assertion
        local_timeout = 0;
        while (FWE !== 1'b1 && local_timeout < TIMEOUT_MAX) begin
            @(posedge Clk);
            local_timeout = local_timeout + 1;
        end
        if (local_timeout >= TIMEOUT_MAX)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for FWE in not_ready test");

        // FWE should now be 1
        if (FWE !== 1'b1)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 1 after transaction, got %b", FWE);

        // After transaction completes, FWE should go back to 0
        // Wait for SS to go high
        local_timeout = 0;
        while (SS === 1'b0 && local_timeout < TIMEOUT_MAX) begin
            @(posedge Clk);
            local_timeout = local_timeout + 1;
        end
        if (local_timeout >= TIMEOUT_MAX)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for SS high in not_ready test");

        wait_clks(2);
        // FWE should be 0 after transaction
        if (FWE !== 1'b0)
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 0 after transaction complete, got %b", FWE);

        // Test with DAV asserted but no transaction started (pulse DAV without TD)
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

        for (i = 0; i < 4; i = i + 1) begin
            run_transaction_check_fwe({1'b0, tx_data_arr[i]}, rx_data_arr[i], 1'b0, 2'b00, 3'd0, 1'b1);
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

        // Test with alternating bit patterns
        run_transaction_check_fwe({1'b0, 8'hAA}, 8'h55, 1'b0, 2'b00, 3'd0, 1'b1);
        wait_clks(2);

        // Test with single bit set
        run_transaction_check_fwe({1'b0, 8'h01}, 8'h80, 1'b0, 2'b00, 3'd0, 1'b1);
        wait_clks(2);

        run_transaction_check_fwe({1'b0, 8'h80}, 8'h01, 1'b0, 2'b00, 3'd0, 1'b1);
        wait_clks(2);

        // Test LSB first with edge patterns
        run_transaction_check_fwe({1'b0, 8'h01}, 8'h80, 1'b1, 2'b00, 3'd0, 1'b1);
        wait_clks(2);

        run_transaction_check_fwe({1'b0, 8'h80}, 8'h01, 1'b1, 2'b00, 3'd0, 1'b1);
        wait_clks(2);

        // Test with maximum rate
        run_transaction_check_fwe({1'b0, 8'hFF}, 8'h00, 1'b0, 2'b00, 3'd7, 1'b1);
        wait_clks(2);

        // Test with Mode 3 and LSB first
        run_transaction_check_fwe({1'b0, 8'h12}, 8'h34, 1'b1, 2'b11, 3'd0, 1'b1);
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

    // Global timeout watchdog
    initial begin
        #(GLOBAL_TIMEOUT_CYCLES * 10); // 10 ns per cycle
        $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Global timeout - simulation hung");
    end

endmodule
