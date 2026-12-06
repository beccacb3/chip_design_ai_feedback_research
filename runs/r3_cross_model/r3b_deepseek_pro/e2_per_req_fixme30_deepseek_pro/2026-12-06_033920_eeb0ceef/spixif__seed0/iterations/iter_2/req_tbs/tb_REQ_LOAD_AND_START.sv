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

    // Instantiate DUT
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

    // Clock generation: 100 MHz (10 ns period)
    always #5 Clk = ~Clk;

    // Task to apply reset and wait for DUT to reach idle state
    task apply_reset_and_wait_idle();
        Rst  = 1'b1;
        DAV  = 1'b0;
        TD   = 9'h000;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;
        repeat (5) @(posedge Clk);
        Rst  = 1'b0;
        // Wait sufficient cycles for internal state machines to settle
        // and SS to reach its idle (high) state
        repeat (20) @(posedge Clk);
    endtask

    // Task to wait for N clock cycles
    task wait_clks(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Task to wait until SS goes high (idle) with timeout
    task wait_ss_high(input int timeout_cycles);
        int cnt;
        cnt = 0;
        while (SS !== 1'b1 && cnt < timeout_cycles) begin
            @(posedge Clk);
            cnt = cnt + 1;
        end
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go high after %0d cycles", timeout_cycles);
        end
    endtask

    // Task to check SS is high (inactive)
    task check_ss_high();
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Expected SS high, got %b", SS);
        end
    endtask

    // Task to check SS is low (active)
    task check_ss_low();
        if (SS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Expected SS low, got %b", SS);
        end
    endtask

    // Task to check FRE is low
    task check_fre_low();
        if (FRE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Expected FRE low, got %b", FRE);
        end
    endtask

    // Task to check FWE is low
    task check_fwe_low();
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Expected FWE low, got %b", FWE);
        end
    endtask

    // Task to check MOSI equals expected value
    task check_mosi(input logic expected);
        if (MOSI !== expected) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Expected MOSI %b, got %b", expected, MOSI);
        end
    endtask

    // Task to check RD equals expected value
    task check_rd(input logic [7:0] expected);
        if (RD !== expected) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Expected RD %h, got %h", expected, RD);
        end
    endtask

    // Task to check SCK equals expected value
    task check_sck(input logic expected);
        if (SCK !== expected) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Expected SCK %b, got %b", expected, SCK);
        end
    endtask

    // =========================================================================
    // Test: reset_state
    // Description: After reset, SS should eventually be high, FRE/FWE low.
    // =========================================================================
    task test_reset_state();
        $display("Running test: reset_state");
        apply_reset_and_wait_idle();

        check_ss_high();
        check_fre_low();
        check_fwe_low();

        $display("PASS: reset_state");
    endtask

    // =========================================================================
    // Test: idle_without_data
    // Description: When DAV is low and SS is high, no load should occur.
    //              SS remains high, FRE/FWE remain low.
    // =========================================================================
    task test_idle_without_data();
        $display("Running test: idle_without_data");
        apply_reset_and_wait_idle();

        // After reset, SS should be high (inactive)
        check_ss_high();
        check_fre_low();
        check_fwe_low();

        // Keep DAV low for several cycles
        DAV = 1'b0;
        wait_clks(10);

        // SS should remain high
        check_ss_high();
        check_fre_low();
        check_fwe_low();

        $display("PASS: idle_without_data");
    endtask

    // =========================================================================
    // Test: new_data_available
    // Description: When DAV is asserted and SS is high, Ld is asserted.
    //              TD is loaded into OSR, SS goes low, RdEn captures TD[8],
    //              bit counter resets to 7.
    //              We verify by checking SS goes low and MOSI reflects the
    //              first bit shifted out (which depends on LSB setting).
    // =========================================================================
    task test_new_data_available();
        logic [8:0] test_td;
        logic       expected_first_bit;

        $display("Running test: new_data_available");
        apply_reset_and_wait_idle();

        // Configure for MSB-first (LSB=0), Mode=0, Rate=0
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Verify idle state
        check_ss_high();

        // Prepare test data: TD = 9'b1_1010_0101 (MSB-first: first bit out is TD[8]=1)
        test_td = 9'b1_1010_0101;
        TD  = test_td;
        DAV = 1'b1;

        // Apply DAV at posedge, then wait for DUT to sample and respond
        @(posedge Clk);
        @(posedge Clk);

        // SS should now be low (transfer started)
        check_ss_low();

        // In MSB-first mode, the first bit shifted out on MOSI should be TD[8]
        // which is the direction bit (1 in this case).
        expected_first_bit = test_td[8];
        check_mosi(expected_first_bit);

        // FRE and FWE should still be low at start of transfer
        check_fre_low();
        check_fwe_low();

        // Deassert DAV
        DAV = 1'b0;

        $display("PASS: new_data_available");
    endtask

    // =========================================================================
    // Test: load_with_read_bit
    // Description: When TD[8] = 1 (read), verify that RdEn captures this bit.
    //              The direction bit affects internal read enable.
    //              We verify by checking MOSI first bit is 1.
    // =========================================================================
    task test_load_with_read_bit();
        logic [8:0] test_td;

        $display("Running test: load_with_read_bit");
        apply_reset_and_wait_idle();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        check_ss_high();

        // Read bit = 1
        test_td = 9'b1_0101_1010;
        TD  = test_td;
        DAV = 1'b1;
        @(posedge Clk);
        @(posedge Clk);

        check_ss_low();
        // First bit out should be TD[8] = 1
        check_mosi(1'b1);

        DAV = 1'b0;

        $display("PASS: load_with_read_bit");
    endtask

    // =========================================================================
    // Test: load_with_write_bit
    // Description: When TD[8] = 0 (write), verify that RdEn captures this bit.
    //              We verify by checking MOSI first bit is 0.
    // =========================================================================
    task test_load_with_write_bit();
        logic [8:0] test_td;

        $display("Running test: load_with_write_bit");
        apply_reset_and_wait_idle();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        check_ss_high();

        // Write bit = 0
        test_td = 9'b0_1010_0101;
        TD  = test_td;
        DAV = 1'b1;
        @(posedge Clk);
        @(posedge Clk);

        check_ss_low();
        // First bit out should be TD[8] = 0
        check_mosi(1'b0);

        DAV = 1'b0;

        $display("PASS: load_with_write_bit");
    endtask

    // =========================================================================
    // Test: LSB-first mode load
    // Description: When LSB=1, the first bit shifted out should be TD[0],
    //              not TD[8]. This verifies the bit counter reset to 7 and
    //              correct data ordering.
    // =========================================================================
    task test_lsb_first_load();
        logic [8:0] test_td;
        logic       expected_first_bit;

        $display("Running test: LSB-first load");
        apply_reset_and_wait_idle();

        LSB  = 1'b1;  // LSB-first
        Mode = 2'b00;
        Rate = 3'b000;

        check_ss_high();

        // TD = 9'b1_1010_0101
        // In LSB-first, first bit out is TD[0] = 1
        test_td = 9'b1_1010_0101;
        TD  = test_td;
        DAV = 1'b1;
        @(posedge Clk);
        @(posedge Clk);

        check_ss_low();
        expected_first_bit = test_td[0];
        check_mosi(expected_first_bit);

        DAV = 1'b0;

        $display("PASS: LSB-first load");
    endtask

    // =========================================================================
    // Test: DAV ignored when SS is low (transfer in progress)
    // Description: If DAV is asserted while SS is low (transfer active),
    //              no new load should occur. SS should remain low until
    //              current transfer completes.
    // =========================================================================
    task test_dav_ignored_during_transfer();
        logic [8:0] test_td1;
        logic [8:0] test_td2;

        $display("Running test: DAV ignored during transfer");
        apply_reset_and_wait_idle();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        check_ss_high();

        // Start first transfer
        test_td1 = 9'b1_1111_0000;
        TD  = test_td1;
        DAV = 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        check_ss_low();
        check_mosi(test_td1[8]);  // First bit of first transfer

        // Now assert DAV with new data while transfer is active
        test_td2 = 9'b0_0000_1111;
        TD  = test_td2;
        DAV = 1'b1;
        @(posedge Clk);
        @(posedge Clk);

        // SS should still be low (transfer not interrupted)
        check_ss_low();

        // MOSI should continue with first transfer bits, not second
        // The second bit of first transfer (MSB-first) is test_td1[7] = 1
        // We need to wait for the next SCK edge to see the next bit.
        // Since we are just checking that SS remains low and transfer continues,
        // we verify SS is still low after a few cycles.
        wait_clks(5);
        check_ss_low();

        DAV = 1'b0;

        $display("PASS: DAV ignored during transfer");
    endtask

    // =========================================================================
    // Test: Multiple consecutive loads
    // Description: After a transfer completes (SS goes high), a new DAV
    //              should start a new transfer correctly.
    // =========================================================================
    task test_consecutive_loads();
        logic [8:0] test_td1;
        logic [8:0] test_td2;

        $display("Running test: consecutive loads");
        apply_reset_and_wait_idle();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // First transfer
        test_td1 = 9'b1_1010_1010;
        TD  = test_td1;
        DAV = 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        check_ss_low();
        check_mosi(test_td1[8]);
        DAV = 1'b0;

        // Wait for transfer to complete (SS goes high)
        // The transfer takes 8 bits * rate division cycles.
        // For Rate=0, CE_Cntr divides by 1, so each bit takes 1 SCK cycle.
        // SCK period is 2 Clk cycles (since CE toggles SCK).
        // Total: 8 bits * 2 Clk cycles = 16 Clk cycles + overhead.
        // Use wait_ss_high with generous timeout
        wait_ss_high(200);

        // Second transfer
        test_td2 = 9'b0_0101_0101;
        TD  = test_td2;
        DAV = 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        check_ss_low();
        check_mosi(test_td2[8]);
        DAV = 1'b0;

        $display("PASS: consecutive loads");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize all signals
        Clk  = 1'b0;
        Rst  = 1'b1;
        DAV  = 1'b0;
        TD   = 9'h000;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;

        // Wait for clock to start toggling
        repeat (5) @(posedge Clk);

        // Run all tests (each test applies its own reset via apply_reset_and_wait_idle())
        test_reset_state();
        test_idle_without_data();
        test_new_data_available();
        test_load_with_read_bit();
        test_load_with_write_bit();
        test_lsb_first_load();
        test_dav_ignored_during_transfer();
        test_consecutive_loads();

        $display("PASS: [REQ_LOAD_AND_START]");
        $finish;
    end

endmodule
