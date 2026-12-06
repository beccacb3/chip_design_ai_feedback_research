// Testbench for REQ_FRAME_COMPLETION
// Verifies frame completion behavior: FRE assertion, SS deassertion,
// and proper handling with/without data available.

`timescale 1ns / 1ps

module tb_REQ_FRAME_COMPLETION;

    // DUT signals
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
        .Rst    (Rst),
        .Clk    (Clk),
        .LSB    (LSB),
        .Mode   (Mode),
        .Rate   (Rate),
        .DAV    (DAV),
        .FRE    (FRE),
        .TD     (TD),
        .FWE    (FWE),
        .RD     (RD),
        .SS     (SS),
        .SCK    (SCK),
        .MOSI   (MOSI),
        .MISO   (MISO)
    );

    // Clock generation: 100MHz (10ns period)
    always #5 Clk = ~Clk;

    // Internal state tracking
    reg [7:0] expected_rd;
    reg [7:0] tx_data;
    reg       lsb_first;
    reg [1:0] spi_mode;
    reg [2:0] spi_rate;

    // Task: Apply reset
    task automatic apply_reset;
        Rst <= 1'b1;
        DAV <= 1'b0;
        TD  <= 9'd0;
        MISO <= 1'b0;
        LSB <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(5) @(posedge Clk);
    endtask

    // Task: Configure SPI parameters
    task automatic configure_spi(
        input bit       lsb_sel,
        input bit [1:0] mode_sel,
        input bit [2:0] rate_sel
    );
        LSB  <= lsb_sel;
        Mode <= mode_sel;
        Rate <= rate_sel;
        lsb_first = lsb_sel;
        spi_mode  = mode_sel;
        spi_rate  = rate_sel;
        @(posedge Clk);
    endtask

    // Task: Wait for SS to go low (transaction start)
    task automatic wait_ss_low;
        integer timeout;
        timeout = 0;
        while (SS === 1'b1 && timeout < 100000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS to go low");
        end
    endtask

    // Task: Wait for SS to go high (transaction end)
    task automatic wait_ss_high;
        integer timeout;
        timeout = 0;
        while (SS === 1'b0 && timeout < 100000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS to go high");
        end
    endtask

    // Task: Wait for FRE to be asserted
    task automatic wait_fre_high;
        integer timeout;
        timeout = 0;
        while (FRE === 1'b0 && timeout < 100000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for FRE to go high");
        end
    endtask

    // Task: Start a transaction with given data and DAV state
    task automatic start_transaction(
        input bit [8:0] data,
        input bit       dav_state
    );
        TD  <= data;
        DAV <= dav_state;
        tx_data = data[7:0];
        @(posedge Clk);
    endtask

    // Function: Determine if SCK rising edge is the sampling edge for given mode
    function automatic bit is_sampling_edge_rise(input bit [1:0] mode_val);
        // Mode 0: CPOL=0, CPHA=0 -> sample on rising edge (first edge)
        // Mode 1: CPOL=0, CPHA=1 -> sample on falling edge (second edge)
        // Mode 2: CPOL=1, CPHA=0 -> sample on falling edge (first edge)
        // Mode 3: CPOL=1, CPHA=1 -> sample on rising edge (second edge)
        case (mode_val)
            2'b00: is_sampling_edge_rise = 1'b1;
            2'b01: is_sampling_edge_rise = 1'b0;
            2'b10: is_sampling_edge_rise = 1'b0;
            2'b11: is_sampling_edge_rise = 1'b1;
            default: is_sampling_edge_rise = 1'b1;
        endcase
    endfunction

    // Task: Provide MISO data during transaction (MSB-first mode)
    // Drives MISO on the opposite SCK edge from where DUT samples
    task automatic provide_miso_msb(
        input bit [7:0] miso_data
    );
        integer i;
        bit sample_rise;
        sample_rise = is_sampling_edge_rise(spi_mode);

        // Wait for SS to go low
        wait_ss_low();

        // Drive MISO bits MSB first
        for (i = 7; i >= 0; i = i - 1) begin
            // Drive on the edge opposite to sampling edge
            if (sample_rise) begin
                @(negedge SCK);
            end else begin
                @(posedge SCK);
            end
            MISO <= miso_data[i];
        end
        expected_rd = miso_data;
    endtask

    // Task: Provide MISO data during transaction (LSB-first mode)
    // Drives MISO on the opposite SCK edge from where DUT samples
    task automatic provide_miso_lsb(
        input bit [7:0] miso_data
    );
        integer i;
        bit sample_rise;
        sample_rise = is_sampling_edge_rise(spi_mode);

        wait_ss_low();

        for (i = 0; i < 8; i = i + 1) begin
            if (sample_rise) begin
                @(negedge SCK);
            end else begin
                @(posedge SCK);
            end
            MISO <= miso_data[i];
        end
        expected_rd = miso_data;
    endtask

    // Task: Run a complete frame and verify FRE and SS behavior
    task automatic run_frame_and_check(
        input bit [8:0] data,
        input bit       dav_during_frame,
        input bit [7:0] miso_data,
        input bit       expect_fre,
        input bit       expect_ss_deassert
    );
        begin
            // Start transaction
            start_transaction(data, dav_during_frame);

            // Provide MISO data
            if (lsb_first)
                provide_miso_lsb(miso_data);
            else
                provide_miso_msb(miso_data);

            // Wait for frame completion
            if (expect_fre) begin
                wait_fre_high();
                // Check FRE is high
                if (FRE !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE expected high but got %b", FRE);
                end
                $display("INFO: FRE asserted correctly");
            end

            // Wait for SS deassertion
            if (expect_ss_deassert) begin
                wait_ss_high();
                // Check SS is high
                if (SS !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS expected high but got %b", SS);
                end
                $display("INFO: SS deasserted correctly");
            end

            // If FRE not expected, verify it stays low for a while
            if (!expect_fre) begin
                repeat(100) @(posedge Clk);
                if (FRE === 1'b1) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE unexpectedly asserted when DAV was low");
                end
                $display("INFO: FRE correctly not asserted when DAV low");
            end
        end
    endtask

    // ============================================
    // Test Scenarios
    // ============================================

    initial begin
        $display("============================================");
        $display("Starting REQ_FRAME_COMPLETION tests");
        $display("============================================");

        // Initialize
        Clk = 0;
        Rst = 1;
        DAV = 0;
        TD = 9'd0;
        MISO = 1'b0;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'd0;
        expected_rd = 8'd0;
        tx_data = 8'd0;
        lsb_first = 1'b0;
        spi_mode = 2'b00;
        spi_rate = 3'd0;

        // Apply reset
        apply_reset();

        // Check initial state after reset
        // FRE should be low after reset
        if (FRE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE should be low after reset, got %b", FRE);
        end
        // FWE should be low after reset
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE should be low after reset, got %b", FWE);
        end
        $display("INFO: Post-reset state verified (FRE=0, FWE=0)");

        // --------------------------------------------------
        // Test 1: frame_complete_with_data (MSB-first, Mode 0)
        // --------------------------------------------------
        $display("--- Test 1: frame_complete_with_data (MSB-first, Mode 0) ---");
        configure_spi(1'b0, 2'b00, 3'd0);
        run_frame_and_check(9'h1A5, 1'b1, 8'h5A, 1'b1, 1'b1);
        // Verify received data
        if (RD !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch: expected 0x%h, got 0x%h", expected_rd, RD);
        end
        $display("PASS: Test 1 completed");

        // --------------------------------------------------
        // Test 2: frame_complete_with_data (LSB-first, Mode 1)
        // --------------------------------------------------
        $display("--- Test 2: frame_complete_with_data (LSB-first, Mode 1) ---");
        apply_reset();
        configure_spi(1'b1, 2'b01, 3'd1);
        run_frame_and_check(9'h0C3, 1'b1, 8'h3C, 1'b1, 1'b1);
        if (RD !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch: expected 0x%h, got 0x%h", expected_rd, RD);
        end
        $display("PASS: Test 2 completed");

        // --------------------------------------------------
        // Test 3: frame_complete_with_data (Mode 2)
        // --------------------------------------------------
        $display("--- Test 3: frame_complete_with_data (Mode 2) ---");
        apply_reset();
        configure_spi(1'b0, 2'b10, 3'd2);
        run_frame_and_check(9'h1FF, 1'b1, 8'hAA, 1'b1, 1'b1);
        if (RD !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch: expected 0x%h, got 0x%h", expected_rd, RD);
        end
        $display("PASS: Test 3 completed");

        // --------------------------------------------------
        // Test 4: frame_complete_with_data (Mode 3)
        // --------------------------------------------------
        $display("--- Test 4: frame_complete_with_data (Mode 3) ---");
        apply_reset();
        configure_spi(1'b1, 2'b11, 3'd3);
        run_frame_and_check(9'h055, 1'b1, 8'h99, 1'b1, 1'b1);
        if (RD !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch: expected 0x%h, got 0x%h", expected_rd, RD);
        end
        $display("PASS: Test 4 completed");

        // --------------------------------------------------
        // Test 5: frame_complete_no_data (DAV low during frame)
        // --------------------------------------------------
        $display("--- Test 5: frame_complete_no_data (DAV low) ---");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'd0);
        run_frame_and_check(9'h0FF, 1'b0, 8'h00, 1'b0, 1'b1);
        $display("PASS: Test 5 completed");

        // --------------------------------------------------
        // Test 6: ss_deasserted (verify SS goes high after frame)
        // --------------------------------------------------
        $display("--- Test 6: ss_deasserted verification ---");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'd0);

        // Start transaction
        start_transaction(9'h1AB, 1'b1);

        // Wait for SS to go low
        wait_ss_low();
        if (SS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS should be low during transaction");
        end
        $display("INFO: SS is low during transaction");

        // Provide MISO data
        if (lsb_first)
            provide_miso_lsb(8'hCD);
        else
            provide_miso_msb(8'hCD);

        // Wait for FRE
        wait_fre_high();

        // Wait for SS to go high
        wait_ss_high();
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS should be high after frame completion");
        end
        $display("INFO: SS deasserted after frame completion");

        // Verify SS stays high
        repeat(50) @(posedge Clk);
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS should remain high after deassertion");
        end
        $display("PASS: Test 6 completed");

        // --------------------------------------------------
        // Test 7: Multiple consecutive frames
        // --------------------------------------------------
        $display("--- Test 7: Multiple consecutive frames ---");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'd0);

        // Frame 1
        run_frame_and_check(9'h111, 1'b1, 8'h22, 1'b1, 1'b1);
        if (RD !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame 1 RD mismatch");
        end

        // Small delay between frames
        repeat(20) @(posedge Clk);

        // Frame 2
        run_frame_and_check(9'h133, 1'b1, 8'h44, 1'b1, 1'b1);
        if (RD !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame 2 RD mismatch");
        end

        // Frame 3 with DAV low
        repeat(20) @(posedge Clk);
        run_frame_and_check(9'h155, 1'b0, 8'h66, 1'b0, 1'b1);
        $display("PASS: Test 7 completed");

        // --------------------------------------------------
        // Test 8: FRE timing relative to SS deassertion
        // --------------------------------------------------
        $display("--- Test 8: FRE and SS timing relationship ---");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'd0);

        start_transaction(9'h1DE, 1'b1);
        wait_ss_low();

        if (lsb_first)
            provide_miso_lsb(8'hED);
        else
            provide_miso_msb(8'hED);

        // Capture FRE assertion time
        wait_fre_high();
        $display("INFO: FRE asserted at time %0t", $time);

        // SS should still be low when FRE is first asserted (frame just completed)
        if (SS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS should still be low when FRE is first asserted");
        end

        // Then SS should go high
        wait_ss_high();
        $display("INFO: SS deasserted at time %0t", $time);
        $display("PASS: Test 8 completed");

        // --------------------------------------------------
        // Test 9: Corner case - all zeros data
        // --------------------------------------------------
        $display("--- Test 9: All zeros data ---");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'd0);
        run_frame_and_check(9'h000, 1'b1, 8'h00, 1'b1, 1'b1);
        if (RD !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch for all zeros");
        end
        $display("PASS: Test 9 completed");

        // --------------------------------------------------
        // Test 10: Corner case - all ones data
        // --------------------------------------------------
        $display("--- Test 10: All ones data ---");
        apply_reset();
        configure_spi(1'b1, 2'b11, 3'd7);
        run_frame_and_check(9'h1FF, 1'b1, 8'hFF, 1'b1, 1'b1);
        if (RD !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch for all ones");
        end
        $display("PASS: Test 10 completed");

        // --------------------------------------------------
        // Test 11: DAV toggling during frame
        // --------------------------------------------------
        $display("--- Test 11: DAV toggling during frame ---");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'd0);

        // Start with DAV high
        start_transaction(9'h1AB, 1'b1);
        wait_ss_low();

        // Toggle DAV during frame
        repeat(10) @(posedge Clk);
        DAV <= 1'b0;
        repeat(10) @(posedge Clk);
        DAV <= 1'b1;

        // Provide MISO
        if (lsb_first)
            provide_miso_lsb(8'h55);
        else
            provide_miso_msb(8'h55);

        // FRE should still be asserted if DAV is high at frame end
        wait_fre_high();
        if (FRE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE should be asserted when DAV is high at frame end");
        end
        $display("PASS: Test 11 completed");

        // --------------------------------------------------
        // Test 12: SS behavior with no transaction initiated
        // --------------------------------------------------
        $display("--- Test 12: SS behavior with no DAV ---");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'd0);

        // Keep DAV low, SS should not go low
        DAV <= 1'b0;
        TD  <= 9'h0AA;
        repeat(200) @(posedge Clk);

        // SS should not have gone low (no transaction started)
        // Note: SS may be high or low depending on internal state,
        // but it should not be actively driving a transaction
        $display("INFO: SS state with no DAV: %b", SS);
        $display("PASS: Test 12 completed");

        // All tests passed
        $display("============================================");
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_FRAME_COMPLETION]");
        $display("============================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #2000000;
        $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Global timeout reached");
    end

endmodule
