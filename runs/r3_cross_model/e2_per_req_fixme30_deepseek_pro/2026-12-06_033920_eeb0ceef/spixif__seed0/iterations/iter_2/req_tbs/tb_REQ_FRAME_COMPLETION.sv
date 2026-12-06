// Testbench for REQ_FRAME_COMPLETION
// Verifies frame completion behavior: FRE assertion, SS deassertion,
// and proper handling when DAV is high vs low.

`timescale 1ns / 1ps

module tb_REQ_FRAME_COMPLETION;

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

    // Task: Apply reset
    task apply_reset;
    begin
        Rst  = 1'b1;
        DAV  = 1'b0;
        TD   = 9'd0;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;
        repeat (5) @(posedge Clk);
        Rst  = 1'b0;
        repeat (2) @(posedge Clk);
    end
    endtask

    // Task: Configure SPI parameters
    task configure_spi(input bit lsb_val, input bit [1:0] mode_val, input bit [2:0] rate_val);
    begin
        @(negedge Clk);
        LSB  = lsb_val;
        Mode = mode_val;
        Rate = rate_val;
        @(negedge Clk);
    end
    endtask

    // Task: Wait for SS to go low (start of frame)
    task wait_ss_low;
        integer timeout;
    begin
        timeout = 0;
        while ((SS !== 1'b0) && (timeout < 100000)) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS low");
        end
    end
    endtask

    // Task: Wait for SS to go high (end of frame)
    task wait_ss_high;
        integer timeout;
    begin
        timeout = 0;
        while ((SS !== 1'b1) && (timeout < 100000)) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS high");
        end
    end
    endtask

    // Task: Wait for SCK to start toggling, with timeout
    task wait_sck_active;
        integer timeout;
        logic prev_sck;
        logic sck_toggled;
    begin
        timeout = 0;
        sck_toggled = 1'b0;
        prev_sck = SCK;
        while ((!sck_toggled) && (timeout < 100000)) begin
            @(posedge Clk);
            timeout = timeout + 1;
            if (SCK !== prev_sck) begin
                sck_toggled = 1'b1;
            end
            prev_sck = SCK;
        end
        if (!sck_toggled) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SCK to start toggling");
        end
    end
    endtask

    // Task: Start a transaction by asserting DAV with data
    // DAV is held high until SS goes low, ensuring DUT loads the data
    task start_transaction(input bit [8:0] tx_data);
        integer timeout;
    begin
        @(negedge Clk);
        TD  = tx_data;
        DAV = 1'b1;
        // Wait for SS to go low, indicating DUT has accepted the data
        timeout = 0;
        while ((SS !== 1'b0) && (timeout < 100000)) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS low after DAV assertion");
        end
        // Deassert DAV after SS goes low
        @(negedge Clk);
        DAV = 1'b0;
    end
    endtask

    // Task: Start a transaction and deassert DAV before frame completes
    // Used for testing frame_complete_no_data scenario
    task start_transaction_dav_low(input bit [8:0] tx_data);
        integer timeout;
    begin
        @(negedge Clk);
        TD  = tx_data;
        DAV = 1'b1;
        // Wait for SS to go low
        timeout = 0;
        while ((SS !== 1'b0) && (timeout < 100000)) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS low after DAV assertion");
        end
        // Deassert DAV immediately after SS goes low
        @(negedge Clk);
        DAV = 1'b0;
    end
    endtask

    // Task: Drive MISO data synchronized to SCK edges
    // Drives on negedge Clk after detecting SCK transition to avoid races
    task drive_miso_data(input bit [7:0] miso_byte, input bit lsb_first);
        int i;
        bit [7:0] shift_data;
        logic prev_sck;
        integer timeout;
    begin
        shift_data = miso_byte;
        prev_sck = SCK;

        for (i = 0; i < 8; i = i + 1) begin
            // Wait for SCK to change state (any edge), with timeout
            timeout = 0;
            while ((SCK === prev_sck) && (timeout < 100000)) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100000) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SCK edge during MISO drive");
            end
            prev_sck = SCK;

            // Drive MISO on negedge Clk after SCK edge, before DUT samples
            @(negedge Clk);
            if (lsb_first)
                MISO = shift_data[0];
            else
                MISO = shift_data[7];

            // Shift data for next bit
            if (lsb_first)
                shift_data = shift_data >> 1;
            else
                shift_data = shift_data << 1;
        end

        // Wait for final SCK edge to complete the byte
        timeout = 0;
        while ((SCK === prev_sck) && (timeout < 100000)) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for final SCK edge");
        end
        @(negedge Clk);
        MISO = 1'b0;
    end
    endtask

    // Task: Check FRE is asserted and SS is deasserted when expected
    task check_frame_complete(input int timeout_cycles);
        int cycle_count;
        logic fre_asserted;
        logic ss_deasserted;
        logic done;
    begin
        cycle_count = 0;
        fre_asserted = 1'b0;
        ss_deasserted = 1'b0;
        done = 1'b0;

        while ((cycle_count < timeout_cycles) && (!done)) begin
            @(posedge Clk);
            cycle_count = cycle_count + 1;

            if (FRE === 1'b1)
                fre_asserted = 1'b1;

            if (SS === 1'b1)
                ss_deasserted = 1'b1;

            if (fre_asserted && ss_deasserted)
                done = 1'b1;
        end

        if (!fre_asserted) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE was not asserted within timeout");
        end

        if (!ss_deasserted) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS was not deasserted within timeout");
        end
    end
    endtask

    // Task: Check FRE is NOT asserted when DAV is low at frame end
    task check_fre_not_asserted(input int check_cycles);
        int cycle_count;
    begin
        cycle_count = 0;
        while (cycle_count < check_cycles) begin
            @(posedge Clk);
            cycle_count = cycle_count + 1;
            if (FRE === 1'b1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE asserted unexpectedly when DAV was low");
            end
        end
    end
    endtask

    // =========================================================================
    // Test 1: frame_complete_with_data
    // Description: When a full byte has been transmitted and received
    // (TC_BitCnt and CE_OSR), the frame end flag FRE is asserted if DAV is high,
    // indicating the frame is complete. The slave select SS is deasserted (high)
    // when the load signal Ld_OSR is asserted, ending the transfer.
    // =========================================================================
    task test_frame_complete_with_data;
        bit [8:0] tx_data;
        bit [7:0] rx_data;
    begin
        $display("Running test_frame_complete_with_data...");

        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000); // MSB-first, Mode 0, Rate 0

        tx_data = 9'b1_1010_1010; // Bit 8 = 1 (read), data = 0xAA
        rx_data = 8'b0101_0101;   // Expected received data = 0x55

        // Start transaction with DAV held high until SS goes low
        start_transaction(tx_data);

        // Wait for SCK to start toggling before driving MISO
        wait_sck_active();

        // Drive MISO data during the transaction
        drive_miso_data(rx_data, 1'b0); // MSB-first

        // Check that FRE is asserted and SS is deasserted
        check_frame_complete(5000);

        $display("PASS: frame_complete_with_data - FRE asserted, SS deasserted");
    end
    endtask

    // =========================================================================
    // Test 2: frame_complete_no_data
    // Description: When DAV is low at frame completion, FRE should NOT be
    // asserted. This tests the condition that FRE assertion requires DAV high.
    // =========================================================================
    task test_frame_complete_no_data;
        bit [8:0] tx_data;
        bit [7:0] rx_data;
    begin
        $display("Running test_frame_complete_no_data...");

        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000); // MSB-first, Mode 0, Rate 0

        tx_data = 9'b0_1100_1100; // Bit 8 = 0 (write), data = 0xCC
        rx_data = 8'b0011_0011;   // Expected received data = 0x33

        // Start transaction and deassert DAV before frame completes
        start_transaction_dav_low(tx_data);

        // Wait for SCK to start toggling
        wait_sck_active();

        // Drive MISO data during the transaction
        drive_miso_data(rx_data, 1'b0); // MSB-first

        // Wait for SS to go high (frame end)
        wait_ss_high();

        // After SS goes high, check that FRE is NOT asserted
        // (because DAV was low at frame completion)
        check_fre_not_asserted(500);

        $display("PASS: frame_complete_no_data - FRE not asserted when DAV low");
    end
    endtask

    // =========================================================================
    // Test 3: ss_deasserted
    // Description: The slave select SS is deasserted (high) when the load
    // signal Ld_OSR is asserted, ending the transfer. This test verifies
    // that SS goes high at the end of a frame.
    // =========================================================================
    task test_ss_deasserted;
        bit [8:0] tx_data;
        bit [7:0] rx_data;
        logic ss_was_low;
    begin
        $display("Running test_ss_deasserted...");

        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000); // MSB-first, Mode 0, Rate 0

        // Verify SS is initially high after reset
        @(negedge Clk);
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not high after reset");
        end

        tx_data = 9'b1_1111_0000; // Bit 8 = 1 (read), data = 0xF0
        rx_data = 8'b0000_1111;   // Expected received data = 0x0F

        // Start transaction
        start_transaction(tx_data);

        // Wait for SS to go low
        wait_ss_low();
        ss_was_low = 1'b1;

        // Wait for SCK to start toggling
        wait_sck_active();

        // Drive MISO data
        drive_miso_data(rx_data, 1'b0); // MSB-first

        // Wait for SS to go high (deassertion)
        wait_ss_high();

        // Verify SS is high after frame completion
        @(negedge Clk);
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion");
        end

        // Verify SS was low during the transaction
        if (!ss_was_low) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS did not go low during transaction");
        end

        $display("PASS: ss_deasserted - SS properly deasserted after frame");
    end
    endtask

    // =========================================================================
    // Test 4: Multiple frames with DAV high each time
    // Description: Verify FRE assertion for consecutive frames
    // =========================================================================
    task test_multiple_frames_with_dav;
        bit [8:0] tx_data1, tx_data2;
        bit [7:0] rx_data1, rx_data2;
    begin
        $display("Running test_multiple_frames_with_dav...");

        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000); // MSB-first, Mode 0, Rate 0

        // First frame
        tx_data1 = 9'b1_1010_0101;
        rx_data1 = 8'b0101_1010;
        start_transaction(tx_data1);
        wait_sck_active();
        drive_miso_data(rx_data1, 1'b0);
        check_frame_complete(5000);

        // Second frame
        tx_data2 = 9'b1_0011_1100;
        rx_data2 = 8'b1100_0011;
        start_transaction(tx_data2);
        wait_sck_active();
        drive_miso_data(rx_data2, 1'b0);
        check_frame_complete(5000);

        $display("PASS: multiple_frames_with_dav - FRE asserted for consecutive frames");
    end
    endtask

    // =========================================================================
    // Test 5: LSB-first mode with DAV high
    // Description: Verify frame completion works in LSB-first mode
    // =========================================================================
    task test_lsb_first_frame_complete;
        bit [8:0] tx_data;
        bit [7:0] rx_data;
    begin
        $display("Running test_lsb_first_frame_complete...");

        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000); // LSB-first, Mode 0, Rate 0

        tx_data = 9'b1_1001_0110;
        rx_data = 8'b0110_1001;
        start_transaction(tx_data);
        wait_sck_active();
        drive_miso_data(rx_data, 1'b1); // LSB-first
        check_frame_complete(5000);

        $display("PASS: lsb_first_frame_complete - FRE asserted in LSB-first mode");
    end
    endtask

    // =========================================================================
    // Test 6: Different SPI modes with DAV high
    // Description: Verify frame completion across different SPI modes
    // =========================================================================
    task test_mode_variations;
        bit [8:0] tx_data;
        bit [7:0] rx_data;
        int mode_idx;
    begin
        $display("Running test_mode_variations...");

        for (mode_idx = 0; mode_idx < 4; mode_idx = mode_idx + 1) begin
            apply_reset();
            configure_spi(1'b0, mode_idx[1:0], 3'b000);

            tx_data = 9'b1_0101_1010;
            rx_data = 8'b1010_0101;
            start_transaction(tx_data);
            wait_sck_active();
            drive_miso_data(rx_data, 1'b0);
            check_frame_complete(5000);

            $display("  Mode %0d: FRE asserted, SS deasserted", mode_idx);
        end

        $display("PASS: mode_variations - FRE asserted for all SPI modes");
    end
    endtask

    // =========================================================================
    // Test 7: SS deassertion timing relative to FRE
    // Description: Verify that SS deasserts and FRE asserts around frame end
    // =========================================================================
    task test_ss_fre_timing;
        bit [8:0] tx_data;
        bit [7:0] rx_data;
        logic fre_seen;
        logic ss_high_seen;
        int cycle_count;
        logic done;
    begin
        $display("Running test_ss_fre_timing...");

        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000);

        tx_data = 9'b1_1111_1111;
        rx_data = 8'b0000_0000;
        start_transaction(tx_data);
        wait_sck_active();
        drive_miso_data(rx_data, 1'b0);

        // Monitor closely around frame end
        fre_seen = 1'b0;
        ss_high_seen = 1'b0;
        cycle_count = 0;
        done = 1'b0;

        while ((cycle_count < 10000) && (!done)) begin
            @(posedge Clk);
            cycle_count = cycle_count + 1;

            if (FRE === 1'b1)
                fre_seen = 1'b1;

            if (SS === 1'b1 && fre_seen)
                ss_high_seen = 1'b1;

            if (fre_seen && ss_high_seen)
                done = 1'b1;
        end

        if (!fre_seen) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted in timing test");
        end

        if (!ss_high_seen) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after FRE in timing test");
        end

        $display("PASS: ss_fre_timing - FRE and SS deassertion timing verified");
    end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        DAV = 1'b0;
        TD  = 9'd0;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;

        // Wait for initial stabilization
        repeat (10) @(posedge Clk);

        $display("========================================");
        $display("Starting REQ_FRAME_COMPLETION tests");
        $display("========================================");

        // Run all tests
        test_frame_complete_with_data();
        test_frame_complete_no_data();
        test_ss_deasserted();
        test_multiple_frames_with_dav();
        test_lsb_first_frame_complete();
        test_mode_variations();
        test_ss_fre_timing();

        $display("========================================");
        $display("PASS: [REQ_FRAME_COMPLETION]");
        $display("========================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000;
        $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Simulation timeout - tests did not complete");
    end

endmodule
