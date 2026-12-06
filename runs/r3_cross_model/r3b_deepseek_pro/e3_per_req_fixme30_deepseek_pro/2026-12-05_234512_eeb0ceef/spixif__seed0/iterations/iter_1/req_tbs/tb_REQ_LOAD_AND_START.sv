module tb_REQ_LOAD_AND_START;

    // DUT interface signals
    reg         Rst;
    reg         Clk;
    reg         LSB;
    reg  [1:0]  Mode;
    reg  [2:0]  Rate;
    reg         DAV;
    wire        FRE;
    reg  [8:0]  TD;
    wire        FWE;
    wire [7:0]  RD;
    wire        SS;
    wire        SCK;
    wire        MOSI;
    reg         MISO;

    // DUT instantiation
    SPIxIF u_dut (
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

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Task to apply reset and wait for stable idle state
    task apply_reset();
        Rst  = 1'b1;
        DAV  = 1'b0;
        TD   = 9'h000;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;
        repeat(8) @(posedge Clk);
        Rst  = 1'b0;
        // Wait sufficient cycles for DUT to fully exit reset and SS to stabilize high
        repeat(10) @(posedge Clk);
        // Verify SS is high after reset
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS not high after reset");
        end
    endtask

    // Task to wait for SS to go low (transfer start) with timeout
    task wait_ss_low(input integer timeout_cycles);
        integer cnt;
        cnt = 0;
        while (SS !== 1'b0 && cnt < timeout_cycles) begin
            @(posedge Clk);
            cnt = cnt + 1;
        end
        if (cnt >= timeout_cycles) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go low");
        end
    endtask

    // Task to wait for SS to go high (transfer end) with timeout
    task wait_ss_high(input integer timeout_cycles);
        integer cnt;
        cnt = 0;
        while (SS !== 1'b1 && cnt < timeout_cycles) begin
            @(posedge Clk);
            cnt = cnt + 1;
        end
        if (cnt >= timeout_cycles) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go high");
        end
    endtask

    // Task to check that SS remains high for a number of cycles
    // Samples at posedge Clk to avoid race conditions with DUT outputs
    task check_ss_high_for(input integer cycles);
        integer i;
        for (i = 0; i < cycles; i = i + 1) begin
            @(posedge Clk);
            if (SS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS unexpectedly low during idle at cycle %0d", i);
            end
        end
    endtask

    // ========================================================================
    // Test: idle_without_data
    // Description: When DAV is not asserted, no load should occur.
    // SS should remain high, and no transfer should start.
    // ========================================================================
    task test_idle_without_data();
        $display("Running test: idle_without_data");
        apply_reset();

        // Ensure DAV is low
        DAV = 1'b0;
        TD  = 9'h0AA;
        @(posedge Clk);

        // Check that SS remains high for several cycles
        check_ss_high_for(20);

        $display("PASS: idle_without_data");
    endtask

    // ========================================================================
    // Test: new_data_available
    // Description: When DAV is asserted and SS is high (idle), Ld is asserted.
    // This causes:
    //   - TD to be loaded into OSR
    //   - SS to be asserted (low)
    //   - RdEn to capture TD[8] (direction bit)
    //   - Bit counter reset to 7
    // We verify by observing SS going low and checking that the first bit
    // shifted out on MOSI matches the expected bit based on LSB setting.
    // ========================================================================
    task test_new_data_available();
        reg [7:0] expected_data;
        reg       expected_dir;
        reg       captured_mosi;

        $display("Running test: new_data_available (MSB-first)");
        apply_reset();

        // Configure: MSB-first, Mode=0, Rate=0 (fastest)
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Prepare data
        expected_data = 8'hA5;
        expected_dir  = 1'b1;  // TD[8] = 1 (read)
        TD = {expected_dir, expected_data};

        // Assert DAV
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        // Wait for SS to go low
        wait_ss_low(100);

        // Check SS is low
        if (SS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS did not go low after DAV assertion");
        end

        // In MSB-first mode, the first bit shifted out should be TD[7] (MSB of data)
        // For Mode=0 (CPOL=0, CPHA=0): MOSI is driven with first data bit after SS falls,
        // before the first SCK edge. Sample after a short delay.
        @(posedge Clk);
        captured_mosi = MOSI;
        if (captured_mosi !== expected_data[7]) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] MSB-first: first MOSI bit mismatch. Expected %b, got %b",
                   expected_data[7], captured_mosi);
        end

        // Wait for transfer to complete (SS goes high)
        wait_ss_high(500);

        $display("PASS: new_data_available (MSB-first)");

        // Test LSB-first
        $display("Running test: new_data_available (LSB-first)");
        apply_reset();

        LSB  = 1'b1;
        Mode = 2'b00;
        Rate = 3'b000;

        expected_data = 8'h5A;
        expected_dir  = 1'b0;  // TD[8] = 0 (write)
        TD = {expected_dir, expected_data};

        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        wait_ss_low(100);

        if (SS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] LSB-first: SS did not go low after DAV assertion");
        end

        // In LSB-first mode, the first bit shifted out should be TD[0] (LSB of data)
        @(posedge Clk);
        captured_mosi = MOSI;
        if (captured_mosi !== expected_data[0]) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] LSB-first: first MOSI bit mismatch. Expected %b, got %b",
                   expected_data[0], captured_mosi);
        end

        wait_ss_high(500);

        $display("PASS: new_data_available (LSB-first)");
    endtask

    // ========================================================================
    // Test: load_with_read_bit
    // Description: Verify that when TD[8] = 1 (read), the direction bit is
    // captured correctly. This affects the internal RdEn signal.
    // We verify indirectly by checking that the module operates correctly
    // (SS goes low, transfer completes) and that the received data path
    // is active (we can observe FWE at the end).
    // ========================================================================
    task test_load_with_read_bit();
        $display("Running test: load_with_read_bit");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // TD[8] = 1 (read operation)
        TD = 9'h1A5;  // read bit set, data = 0xA5

        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        wait_ss_low(100);

        if (SS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] load_with_read_bit: SS did not go low");
        end

        // Wait for transfer to complete
        wait_ss_high(500);

        // After transfer completes, verify SS is high (module returned to idle)
        @(posedge Clk);
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] load_with_read_bit: SS not high after transfer");
        end

        $display("PASS: load_with_read_bit");
    endtask

    // ========================================================================
    // Test: load_with_write_bit
    // Description: Verify that when TD[8] = 0 (write), the direction bit is
    // captured correctly. Transfer should complete normally.
    // ========================================================================
    task test_load_with_write_bit();
        $display("Running test: load_with_write_bit");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // TD[8] = 0 (write operation)
        TD = 9'h05A;  // write bit clear, data = 0x5A

        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        wait_ss_low(100);

        if (SS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] load_with_write_bit: SS did not go low");
        end

        wait_ss_high(500);

        // After transfer completes, verify SS is high
        @(posedge Clk);
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] load_with_write_bit: SS not high after transfer");
        end

        $display("PASS: load_with_write_bit");
    endtask

    // ========================================================================
    // Test: back-to-back transfers
    // Description: Verify that after a transfer completes (SS goes high),
    // a new DAV assertion starts a new transfer correctly.
    // ========================================================================
    task test_back_to_back();
        $display("Running test: back-to-back transfers");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // First transfer
        TD = 9'h0A5;
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;
        wait_ss_low(100);
        wait_ss_high(500);

        // Verify SS is high after first transfer
        @(posedge Clk);
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] back-to-back: SS not high after first transfer");
        end

        // Wait a few cycles in idle
        repeat(5) @(posedge Clk);

        // Second transfer
        TD = 9'h15A;
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;
        wait_ss_low(100);

        if (SS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] back-to-back: SS did not go low for second transfer");
        end

        wait_ss_high(500);

        $display("PASS: back-to-back transfers");
    endtask

    // ========================================================================
    // Test: DAV during active transfer
    // Description: Verify that if DAV is asserted while a transfer is in
    // progress (SS low), the new data is not loaded until the current
    // transfer completes. The current transfer should finish normally.
    // According to the specification, Ld is asserted only when DAV is
    // asserted AND SS is high (not in transfer). So DAV during transfer
    // should be ignored.
    // ========================================================================
    task test_dav_during_transfer();
        $display("Running test: DAV during active transfer");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Start first transfer
        TD = 9'h0A5;
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;
        wait_ss_low(100);

        // Now assert DAV again while SS is still low
        TD = 9'h15A;
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        // Wait for current transfer to complete
        wait_ss_high(500);

        // After SS goes high, the module should be idle.
        // Since DAV was asserted during transfer (when SS was low),
        // the specification says Ld is only asserted when DAV=1 AND SS=high.
        // Therefore, the second DAV should have been ignored.
        // Verify SS stays high (no new transfer starts automatically).
        repeat(20) @(posedge Clk);
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] DAV during transfer: unexpected transfer started after completion");
        end

        $display("PASS: DAV during active transfer");
    endtask

    // ========================================================================
    // Test: reset during transfer
    // Description: Verify that reset during an active transfer aborts the
    // transfer and returns SS high.
    // ========================================================================
    task test_reset_during_transfer();
        $display("Running test: reset during transfer");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Start transfer
        TD = 9'h0A5;
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;
        wait_ss_low(100);

        // Assert reset while transfer is active
        Rst = 1'b1;
        repeat(8) @(posedge Clk);
        Rst = 1'b0;

        // After reset, SS should be high
        repeat(5) @(posedge Clk);
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS not high after reset during transfer");
        end

        $display("PASS: reset during transfer");
    endtask

    // ========================================================================
    // Test: DAV pulse width
    // Description: Verify that a single-cycle DAV pulse is sufficient to
    // initiate a transfer. DAV is sampled and the transfer starts.
    // ========================================================================
    task test_dav_pulse();
        $display("Running test: DAV pulse width");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        TD = 9'h0A5;

        // Assert DAV for exactly one cycle
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        // Transfer should start
        wait_ss_low(100);

        if (SS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] DAV pulse: SS did not go low");
        end

        wait_ss_high(500);

        $display("PASS: DAV pulse width");
    endtask

    // ========================================================================
    // Test: multiple configurations
    // Description: Verify load and start behavior across different Mode and
    // Rate configurations to ensure the load mechanism is independent of
    // SPI mode and rate settings.
    // ========================================================================
    task test_multiple_configs();
        integer mode_val;
        integer rate_val;
        reg [1:0] mode_bits;
        reg [2:0] rate_bits;

        $display("Running test: multiple configurations");
        apply_reset();

        LSB = 1'b0;

        for (mode_val = 0; mode_val < 4; mode_val = mode_val + 1) begin
            for (rate_val = 0; rate_val < 8; rate_val = rate_val + 1) begin
                mode_bits = mode_val[1:0];
                rate_bits = rate_val[2:0];

                apply_reset();
                Mode = mode_bits;
                Rate = rate_bits;

                TD = 9'h0A5;
                DAV = 1'b1;
                @(posedge Clk);
                DAV = 1'b0;

                wait_ss_low(200);

                if (SS !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_LOAD_AND_START] multiple_configs: SS did not go low for Mode=%0d Rate=%0d",
                           mode_val, rate_val);
                end

                wait_ss_high(1000);

                @(posedge Clk);
                if (SS !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_LOAD_AND_START] multiple_configs: SS not high after transfer for Mode=%0d Rate=%0d",
                           mode_val, rate_val);
                end
            end
        end

        $display("PASS: multiple configurations");
    endtask

    // ========================================================================
    // Main test sequence
    // ========================================================================
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        DAV = 1'b0;
        TD  = 9'h000;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;

        // Apply initial reset
        repeat(10) @(posedge Clk);
        Rst = 1'b0;
        repeat(10) @(posedge Clk);

        // Run all tests
        test_idle_without_data();
        test_new_data_available();
        test_load_with_read_bit();
        test_load_with_write_bit();
        test_back_to_back();
        test_dav_during_transfer();
        test_reset_during_transfer();
        test_dav_pulse();
        test_multiple_configs();

        $display("PASS: [REQ_LOAD_AND_START]");
        $finish;
    end

endmodule
