// Testbench for REQ_FIFO_WRITE_ENABLE
// Verifies that FWE is asserted when RdEn is set and TC_BitCnt and CE_ISR are active,
// indicating a full byte has been received and is ready to be written to the FIFO.

`timescale 1ns / 1ps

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

    // Timeout constant
    localparam integer TIMEOUT_CYCLES = 50000;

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

    // Clock generation: 100MHz (10ns period)
    always #5 Clk = ~Clk;

    // Task to apply reset
    task apply_reset;
        begin
            Rst  = 1'b1;
            DAV  = 1'b0;
            LSB  = 1'b0;
            Mode = 2'b00;
            Rate = 3'b000;
            TD   = 9'h000;
            MISO = 1'b0;
            repeat(5) @(posedge Clk);
            Rst  = 1'b0;
            repeat(2) @(posedge Clk);
        end
    endtask

    // Task to configure SPI mode and rate
    task configure_spi;
        input [1:0] cfg_mode;
        input [2:0] cfg_rate;
        input       cfg_lsb;
        begin
            Mode = cfg_mode;
            Rate = cfg_rate;
            LSB  = cfg_lsb;
            @(posedge Clk);
        end
    endtask

    // Task to start a transaction by asserting DAV with TD data
    task start_transaction;
        input [8:0] tx_data;
        begin
            TD  = tx_data;
            DAV = 1'b1;
            @(posedge Clk);
            DAV = 1'b0;
            @(posedge Clk);
        end
    endtask

    // Task to wait until SS goes low with timeout
    task wait_ss_low;
        integer cnt;
        begin
            cnt = 0;
            while (SS !== 1'b0 && cnt < TIMEOUT_CYCLES) begin
                @(posedge Clk);
                cnt = cnt + 1;
            end
            if (cnt >= TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for SS to go low");
            end
        end
    endtask

    // Task to wait until SS goes high with timeout
    task wait_ss_high;
        integer cnt;
        begin
            cnt = 0;
            while (SS !== 1'b1 && cnt < TIMEOUT_CYCLES) begin
                @(posedge Clk);
                cnt = cnt + 1;
            end
            if (cnt >= TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for SS to go high");
            end
        end
    endtask

    // Task to wait for a specific SCK edge with timeout
    task wait_sck_edge;
        input logic expected_level;
        integer cnt;
        begin
            cnt = 0;
            while (SCK !== expected_level && cnt < TIMEOUT_CYCLES) begin
                @(posedge Clk);
                cnt = cnt + 1;
            end
            if (cnt >= TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for SCK edge");
            end
        end
    endtask

    // Task to provide MISO data for a full byte during a transaction
    task provide_miso_data;
        input [7:0] miso_byte;
        input       lsb_first;
        reg   [7:0] shift_reg;
        integer     i;
        begin
            shift_reg = miso_byte;
            // Wait for SS to go low
            wait_ss_low;

            // For each bit, wait for the appropriate SCK edge and drive MISO
            for (i = 0; i < 8; i = i + 1) begin
                if (Mode == 2'b00 || Mode == 2'b11) begin
                    // Sample on rising edge: drive before rising edge
                    wait_sck_edge(1'b0);  // wait for SCK low
                    if (lsb_first)
                        MISO = shift_reg[0];
                    else
                        MISO = shift_reg[7];
                    shift_reg = lsb_first ? {1'b0, shift_reg[7:1]} : {shift_reg[6:0], 1'b0};
                    wait_sck_edge(1'b1);  // wait for SCK high (sampling edge)
                end else begin
                    // Sample on falling edge: drive before falling edge
                    wait_sck_edge(1'b1);  // wait for SCK high
                    if (lsb_first)
                        MISO = shift_reg[0];
                    else
                        MISO = shift_reg[7];
                    shift_reg = lsb_first ? {1'b0, shift_reg[7:1]} : {shift_reg[6:0], 1'b0};
                    wait_sck_edge(1'b0);  // wait for SCK low (sampling edge)
                end
            end

            // Wait for SS to go high
            wait_ss_high;
            MISO = 1'b0;
        end
    endtask

    // Task to run a complete transaction and check FWE
    task run_transaction_and_check_fwe;
        input [8:0] tx_data;
        input [7:0] expected_rx_data;
        input       expect_fwe;
        input       lsb_first;
        reg         fwe_asserted;
        integer     timeout;
        begin
            fwe_asserted = 1'b0;
            timeout = 0;

            // Start transaction
            start_transaction(tx_data);

            // Fork to provide MISO data and monitor FWE
            fork
                begin
                    provide_miso_data(expected_rx_data, lsb_first);
                end
                begin
                    // Monitor FWE after transaction starts
                    wait_ss_low;
                    // Wait for FWE assertion or SS high
                    while (SS === 1'b0 && timeout < TIMEOUT_CYCLES) begin
                        @(posedge Clk);
                        if (FWE === 1'b1)
                            fwe_asserted = 1'b1;
                        timeout = timeout + 1;
                    end
                    if (timeout >= TIMEOUT_CYCLES) begin
                        $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout monitoring FWE during transaction");
                    end
                    // Also check one more cycle after SS goes high
                    if (SS === 1'b1 && !fwe_asserted) begin
                        @(posedge Clk);
                        if (FWE === 1'b1)
                            fwe_asserted = 1'b1;
                    end
                end
            join

            // Check FWE assertion
            if (expect_fwe && !fwe_asserted) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE was not asserted when expected (fifo_write_ready scenario)");
            end
            if (!expect_fwe && fwe_asserted) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE was asserted when not expected (fifo_write_not_ready scenario)");
            end

            // Wait a few cycles for stability
            repeat(5) @(posedge Clk);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk  = 1'b0;
        Rst  = 1'b0;
        DAV  = 1'b0;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD   = 9'h000;
        MISO = 1'b0;

        // Apply reset
        apply_reset;

        // Check initial state: FWE should be 0 after reset
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not 0 after reset");
        end

        // ============================================
        // Test Scenario 1: fifo_write_ready
        // FWE should be asserted when a full byte is received
        // ============================================

        // Test with Mode 0, MSB-first, various rates
        $display("Testing fifo_write_ready with Mode 0, MSB-first");

        // Rate 0 (fastest)
        configure_spi(2'b00, 3'b000, 1'b0);
        run_transaction_and_check_fwe(9'h0A5, 8'h5A, 1'b1, 1'b0);

        // Rate 1
        configure_spi(2'b00, 3'b001, 1'b0);
        run_transaction_and_check_fwe(9'h0FF, 8'hAA, 1'b1, 1'b0);

        // Rate 7 (slowest)
        configure_spi(2'b00, 3'b111, 1'b0);
        run_transaction_and_check_fwe(9'h000, 8'h55, 1'b1, 1'b0);

        // Test with Mode 0, LSB-first
        $display("Testing fifo_write_ready with Mode 0, LSB-first");
        configure_spi(2'b00, 3'b010, 1'b1);
        run_transaction_and_check_fwe(9'h0C3, 8'h3C, 1'b1, 1'b1);

        // Test with Mode 1 (CPHA=1, CPOL=0)
        $display("Testing fifo_write_ready with Mode 1, MSB-first");
        configure_spi(2'b01, 3'b011, 1'b0);
        run_transaction_and_check_fwe(9'h0F0, 8'h0F, 1'b1, 1'b0);

        // Test with Mode 1, LSB-first
        $display("Testing fifo_write_ready with Mode 1, LSB-first");
        configure_spi(2'b01, 3'b100, 1'b1);
        run_transaction_and_check_fwe(9'h0E7, 8'hE7, 1'b1, 1'b1);

        // Test with Mode 2 (CPHA=0, CPOL=1)
        $display("Testing fifo_write_ready with Mode 2, MSB-first");
        configure_spi(2'b10, 3'b101, 1'b0);
        run_transaction_and_check_fwe(9'h0D8, 8'h8D, 1'b1, 1'b0);

        // Test with Mode 2, LSB-first
        $display("Testing fifo_write_ready with Mode 2, LSB-first");
        configure_spi(2'b10, 3'b110, 1'b1);
        run_transaction_and_check_fwe(9'h0B4, 8'h4B, 1'b1, 1'b1);

        // Test with Mode 3 (CPHA=1, CPOL=1)
        $display("Testing fifo_write_ready with Mode 3, MSB-first");
        configure_spi(2'b11, 3'b111, 1'b0);
        run_transaction_and_check_fwe(9'h09A, 8'hA9, 1'b1, 1'b0);

        // Test with Mode 3, LSB-first
        $display("Testing fifo_write_ready with Mode 3, LSB-first");
        configure_spi(2'b11, 3'b000, 1'b1);
        run_transaction_and_check_fwe(9'h06C, 8'hC6, 1'b1, 1'b1);

        // ============================================
        // Test Scenario 2: fifo_write_not_ready
        // FWE should NOT be asserted when no transaction is active
        // ============================================

        $display("Testing fifo_write_not_ready - no transaction active");

        // After reset, FWE should be 0
        apply_reset;
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted when no transaction active (after reset)");
        end

        // Wait several cycles without any transaction
        repeat(100) @(posedge Clk);
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted when no transaction active (idle)");
        end

        // Configure but don't start transaction
        configure_spi(2'b00, 3'b000, 1'b0);
        repeat(100) @(posedge Clk);
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted when no transaction active (configured but idle)");
        end

        // Start a transaction but check FWE is not asserted before completion
        configure_spi(2'b00, 3'b111, 1'b0); // Slow rate to observe
        TD  = 9'h0AA;
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;
        @(posedge Clk);

        // Wait for SS to go low
        wait_ss_low;

        // Check FWE during transaction (before completion)
        // FWE should not be asserted until the full byte is received
        repeat(5) @(posedge Clk);
        if (FWE === 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted prematurely during transaction");
        end

        // Complete the transaction by waiting for SS to go high
        wait_ss_high;
        @(posedge Clk);
        // FWE should have been asserted by now if a full byte was received
        // Since we didn't drive MISO, the received data is whatever was on MISO
        // The DUT should still complete the transaction and may assert FWE
        // We don't check FWE here since MISO was not driven

        // ============================================
        // Additional corner case: Multiple consecutive transactions
        // ============================================

        $display("Testing multiple consecutive transactions");
        apply_reset;
        configure_spi(2'b00, 3'b000, 1'b0);

        // First transaction
        run_transaction_and_check_fwe(9'h0A5, 8'h5A, 1'b1, 1'b0);

        // Second transaction immediately after
        run_transaction_and_check_fwe(9'h0C3, 8'h3C, 1'b1, 1'b0);

        // Third transaction
        run_transaction_and_check_fwe(9'h0FF, 8'hAA, 1'b1, 1'b0);

        // ============================================
        // Corner case: FWE pulse width (should be one cycle)
        // ============================================

        $display("Testing FWE pulse width");
        apply_reset;
        configure_spi(2'b00, 3'b000, 1'b0);

        start_transaction(9'h0A5);
        fork
            begin
                provide_miso_data(8'h5A, 1'b0);
            end
            begin
                reg fwe_prev;
                reg fwe_rise_detected;
                integer fwe_high_count;
                integer cycle_count;

                fwe_prev = 1'b0;
                fwe_rise_detected = 1'b0;
                fwe_high_count = 0;
                cycle_count = 0;

                wait_ss_low;
                while (SS === 1'b0 && cycle_count < TIMEOUT_CYCLES) begin
                    @(posedge Clk);
                    if (FWE === 1'b1 && fwe_prev === 1'b0) begin
                        fwe_rise_detected = 1'b1;
                        fwe_high_count = 1;
                    end else if (FWE === 1'b1 && fwe_rise_detected) begin
                        fwe_high_count = fwe_high_count + 1;
                    end
                    fwe_prev = FWE;
                    cycle_count = cycle_count + 1;
                end
                if (cycle_count >= TIMEOUT_CYCLES) begin
                    $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout monitoring FWE pulse width");
                end
                // Check after SS high
                @(posedge Clk);
                if (FWE === 1'b1 && fwe_prev === 1'b0) begin
                    fwe_rise_detected = 1'b1;
                    fwe_high_count = 1;
                end else if (FWE === 1'b1 && fwe_rise_detected) begin
                    fwe_high_count = fwe_high_count + 1;
                end

                // FWE should be asserted for exactly one cycle (pulse)
                if (fwe_high_count > 1) begin
                    $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted for more than one cycle");
                end
                if (!fwe_rise_detected) begin
                    $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE was never asserted");
                end
            end
        join

        // ============================================
        // Corner case: FWE not asserted when DAV is not set (no transaction)
        // ============================================

        $display("Testing FWE not asserted without DAV");
        apply_reset;
        configure_spi(2'b00, 3'b000, 1'b0);

        // Do not assert DAV, just wait
        repeat(500) @(posedge Clk);
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted without DAV being set");
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_FIFO_WRITE_ENABLE]");
        $finish;
    end

endmodule
