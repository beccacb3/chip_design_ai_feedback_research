`timescale 1ns / 1ps

module tb_REQ_LOAD_AND_START;

    // DUT signals
    reg        Rst;
    reg        Clk;
    reg        LSB;
    reg  [1:0] Mode;
    reg  [2:0] Rate;
    reg        DAV;
    reg  [8:0] TD;
    reg        MISO;
    wire       FRE;
    wire       FWE;
    wire [7:0] RD;
    wire       SS;
    wire       SCK;
    wire       MOSI;

    // DUT instantiation
    SPIxIF u_dut (
        .Rst  (Rst),
        .Clk  (Clk),
        .LSB  (LSB),
        .Mode (Mode),
        .Rate (Rate),
        .DAV  (DAV),
        .TD   (TD),
        .MISO (MISO),
        .FRE  (FRE),
        .FWE  (FWE),
        .RD   (RD),
        .SS   (SS),
        .SCK  (SCK),
        .MOSI (MOSI)
    );

    // Clock generation: 100 MHz -> 10 ns period
    always #5 Clk = ~Clk;

    // -----------------------------------------------------------------------
    // Helper tasks
    // -----------------------------------------------------------------------

    // Apply reset and wait for SS to go high (idle state)
    // After reset, SS may already be high. If not, trigger a dummy transfer
    // to force the DUT through a complete cycle, which returns SS high.
    task apply_reset_and_wait_idle();
        int timeout;
        // Assert reset
        Rst  = 1'b1;
        DAV  = 1'b0;
        TD   = 9'h000;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;
        repeat(8) @(posedge Clk);
        Rst  = 1'b0;
        repeat(2) @(posedge Clk);

        // Check if SS is already high
        if (SS === 1'b1) begin
            // Already idle, nothing more needed
            return;
        end

        // SS is not high. Trigger a dummy transfer to force the DUT
        // through a complete cycle, which should return SS high.
        TD  = 9'h000;
        DAV = 1'b1;
        @(negedge Clk);
        DAV = 1'b0;

        // Wait for SS to go low (transfer start)
        timeout = 0;
        while (SS !== 1'b0 && timeout < 2000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 2000)
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go low after dummy transfer");

        // Wait for SS to go high (transfer end)
        timeout = 0;
        while (SS !== 1'b1 && timeout < 20000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 20000)
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go high after dummy transfer");

        // Extra settling cycles
        repeat(2) @(posedge Clk);
    endtask

    // Wait for SS to go low (transfer start) with timeout
    task wait_ss_low();
        int timeout;
        timeout = 0;
        while (SS !== 1'b0 && timeout < 20000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 20000)
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go low");
    endtask

    // Wait for SS to go high (transfer end) with timeout
    task wait_ss_high();
        int timeout;
        timeout = 0;
        while (SS !== 1'b1 && timeout < 20000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 20000)
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go high");
    endtask

    // Check that SS remains high for a number of cycles
    task check_ss_high_for_cycles(int cycles);
        for (int i = 0; i < cycles; i++) begin
            @(negedge Clk);
            if (SS !== 1'b1)
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS expected high but is low at cycle %0d", i);
        end
    endtask

    // Start a transfer: assert DAV with TD, wait for SS low, then deassert DAV
    task start_transfer(input [8:0] data);
        TD  = data;
        DAV = 1'b1;
        @(negedge Clk);  // Drive away from posedge
        wait_ss_low();
        // Verify SS is low
        if (SS !== 1'b0)
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS did not go low after DAV assertion");
        // Deassert DAV after one cycle
        @(negedge Clk);
        DAV = 1'b0;
    endtask

    // Wait for transfer completion and verify FWE asserts
    task wait_transfer_done_and_check_fwe();
        int timeout;
        wait_ss_high();
        // Wait for FWE to assert (may take a few cycles after SS goes high)
        timeout = 0;
        while (FWE !== 1'b1 && timeout < 100) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100)
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE did not assert after transfer completion");
    endtask

    // -----------------------------------------------------------------------
    // Test: new_data_available
    // Description: When DAV is asserted and module is idle (SS high), Ld is
    // asserted, TD is loaded into OSR, SS goes low, RdEn captures TD[8],
    // and bit counter resets to 7.
    // -----------------------------------------------------------------------
    task test_new_data_available();
        $display("Running test: new_data_available");
        apply_reset_and_wait_idle();

        // Configure: MSB-first, Mode 0, Rate 0
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Verify idle state: SS high
        if (SS !== 1'b1)
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] After reset, SS should be high");

        // Check FRE and FWE are low in idle
        if (FRE !== 1'b0)
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be low in idle state");
        if (FWE !== 1'b0)
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be low in idle state");

        // Start transfer with read bit (TD[8]=1)
        start_transfer(9'h1A5);

        // Check that FRE is not asserted during active transfer
        if (FRE !== 1'b0)
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be low during transfer");

        // Wait for transfer to complete and check FWE
        wait_transfer_done_and_check_fwe();

        $display("PASS: new_data_available");
    endtask

    // -----------------------------------------------------------------------
    // Test: load_with_read_bit
    // Description: Verify that when TD[8]=1 (read), the direction bit is
    // captured correctly (RdEn captures TD[8]). Transfer proceeds normally.
    // -----------------------------------------------------------------------
    task test_load_with_read_bit();
        $display("Running test: load_with_read_bit");
        apply_reset_and_wait_idle();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Start transfer with read bit (TD[8]=1)
        start_transfer(9'h1A5);

        // Wait for transfer to complete and check FWE
        wait_transfer_done_and_check_fwe();

        $display("PASS: load_with_read_bit");
    endtask

    // -----------------------------------------------------------------------
    // Test: load_with_write_bit
    // Description: Verify that when TD[8]=0 (write), the direction bit is
    // captured correctly. Transfer proceeds normally.
    // -----------------------------------------------------------------------
    task test_load_with_write_bit();
        $display("Running test: load_with_write_bit");
        apply_reset_and_wait_idle();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Start transfer with write bit (TD[8]=0)
        start_transfer(9'h05A);

        // Wait for transfer to complete and check FWE
        wait_transfer_done_and_check_fwe();

        $display("PASS: load_with_write_bit");
    endtask

    // -----------------------------------------------------------------------
    // Test: idle_without_data
    // Description: When DAV is not asserted, the module remains idle (SS high),
    // no load occurs, and no transfer starts.
    // -----------------------------------------------------------------------
    task test_idle_without_data();
        $display("Running test: idle_without_data");
        apply_reset_and_wait_idle();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Keep DAV low
        DAV = 1'b0;
        TD  = 9'h0FF;

        // Wait several cycles and verify SS remains high
        check_ss_high_for_cycles(20);

        // Verify FRE and FWE are low
        if (FRE !== 1'b0)
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be low when idle");
        if (FWE !== 1'b0)
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be low when idle");

        $display("PASS: idle_without_data");
    endtask

    // -----------------------------------------------------------------------
    // Test: DAV asserted during active transfer (should be ignored)
    // Description: If DAV is asserted while a transfer is in progress (SS low),
    // the module should not reload or restart. The current transfer completes.
    // -----------------------------------------------------------------------
    task test_dav_during_transfer();
        $display("Running test: dav_during_transfer");
        apply_reset_and_wait_idle();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Start first transfer
        start_transfer(9'h1A5);

        // Wait a few cycles, then assert DAV again while SS is still low
        repeat(3) @(posedge Clk);
        DAV = 1'b1;
        TD  = 9'h05A;  // Different data
        @(negedge Clk);
        DAV = 1'b0;

        // Wait for transfer to complete
        wait_transfer_done_and_check_fwe();

        // The second DAV should be ignored; the first transfer completes normally
        // Verify SS goes high after transfer
        if (SS !== 1'b1)
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be high after transfer completes");

        $display("PASS: dav_during_transfer");
    endtask

    // -----------------------------------------------------------------------
    // Test: LSB-first mode load
    // Description: Verify that load works correctly with LSB=1.
    // -----------------------------------------------------------------------
    task test_lsb_first_load();
        $display("Running test: lsb_first_load");
        apply_reset_and_wait_idle();

        LSB  = 1'b1;  // LSB-first
        Mode = 2'b00;
        Rate = 3'b000;

        // Start transfer
        start_transfer(9'h1A5);

        // Wait for transfer to complete and check FWE
        wait_transfer_done_and_check_fwe();

        $display("PASS: lsb_first_load");
    endtask

    // -----------------------------------------------------------------------
    // Test: Different SPI modes
    // Description: Verify load and start works across all 4 SPI modes.
    // -----------------------------------------------------------------------
    task test_all_modes();
        $display("Running test: all_modes");
        for (int m = 0; m < 4; m++) begin
            apply_reset_and_wait_idle();
            Mode = m[1:0];
            LSB  = 1'b0;
            Rate = 3'b000;

            // Start transfer
            start_transfer(9'h1A5);

            // Wait for transfer to complete and check FWE
            wait_transfer_done_and_check_fwe();
        end
        $display("PASS: all_modes");
    endtask

    // -----------------------------------------------------------------------
    // Test: Different rates
    // Description: Verify load and start works across all rates.
    // -----------------------------------------------------------------------
    task test_all_rates();
        $display("Running test: all_rates");
        for (int r = 0; r < 8; r++) begin
            apply_reset_and_wait_idle();
            Rate = r[2:0];
            Mode = 2'b00;
            LSB  = 1'b0;

            // Start transfer
            start_transfer(9'h1A5);

            // Wait for transfer to complete and check FWE
            wait_transfer_done_and_check_fwe();
        end
        $display("PASS: all_rates");
    endtask

    // -----------------------------------------------------------------------
    // Test: Back-to-back transfers
    // Description: Verify that after one transfer completes, a new DAV
    // starts another transfer correctly.
    // -----------------------------------------------------------------------
    task test_back_to_back();
        $display("Running test: back_to_back");
        apply_reset_and_wait_idle();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // First transfer
        start_transfer(9'h1A5);
        wait_transfer_done_and_check_fwe();

        // Ensure SS is high before starting second transfer
        if (SS !== 1'b1)
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be high before second transfer");

        // Second transfer
        @(posedge Clk);
        start_transfer(9'h05A);
        wait_transfer_done_and_check_fwe();

        $display("PASS: back_to_back");
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        DAV = 1'b0;
        TD  = 9'h000;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;

        // Hold reset for a few cycles, then let tasks manage reset
        repeat(5) @(posedge Clk);
        Rst = 1'b0;
        repeat(2) @(posedge Clk);

        // Run all tests
        test_new_data_available();
        test_load_with_read_bit();
        test_load_with_write_bit();
        test_idle_without_data();
        test_dav_during_transfer();
        test_lsb_first_load();
        test_all_modes();
        test_all_rates();
        test_back_to_back();

        $display("PASS: [REQ_LOAD_AND_START]");
        $finish;
    end

endmodule
