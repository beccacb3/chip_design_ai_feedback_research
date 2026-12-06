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
    task automatic apply_reset();
        Rst <= 1'b1;
        DAV <= 1'b0;
        TD  <= 9'd0;
        MISO <= 1'b0;
        LSB <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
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
    task automatic wait_ss_low();
        int timeout;
        timeout = 0;
        while (SS === 1'b1 && timeout < 10000) begin
            @(posedge Clk);
            timeout++;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS to go low");
        end
    endtask

    // Task: Wait for SS to go high (transaction end)
    task automatic wait_ss_high();
        int timeout;
        timeout = 0;
        while (SS === 1'b0 && timeout < 10000) begin
            @(posedge Clk);
            timeout++;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS to go high");
        end
    endtask

    // Task: Wait for FRE to be asserted
    task automatic wait_fre_high();
        int timeout;
        timeout = 0;
        while (FRE === 1'b0 && timeout < 10000) begin
            @(posedge Clk);
            timeout++;
        end
        if (timeout >= 10000) begin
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

    // Task: Provide MISO data during transaction (MSB-first mode)
    task automatic provide_miso_msb(
        input bit [7:0] miso_data
    );
        integer i;
        // Wait for SS to go low
        wait_ss_low();
        // Drive MISO bits MSB first on SCK edges
        for (i = 7; i >= 0; i--) begin
            // Wait for SCK edge (sampling edge depends on mode)
            // For mode 0: sample on rising edge, change on falling
            // We'll drive MISO before the sampling edge
            @(posedge Clk); // Wait a bit
            // Drive the bit
            MISO <= miso_data[i];
            // Wait for the SCK edge that samples this bit
            // In mode 0, data is sampled on SCK rising edge
            if (spi_mode == 2'b00 || spi_mode == 2'b10) begin
                @(posedge SCK);
            end else begin
                @(negedge SCK);
            end
        end
        expected_rd = miso_data;
    endtask

    // Task: Provide MISO data during transaction (LSB-first mode)
    task automatic provide_miso_lsb(
        input bit [7:0] miso_data
    );
        integer i;
        wait_ss_low();
        for (i = 0; i < 8; i++) begin
            @(posedge Clk);
            MISO <= miso_data[i];
            if (spi_mode == 2'b00 || spi_mode == 2'b10) begin
                @(posedge SCK);
            end else begin
                @(negedge SCK);
            end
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
        fork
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
                    repeat(50) @(posedge Clk);
                    if (FRE === 1'b1) begin
                        $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE unexpectedly asserted when DAV was low");
                    end
                    $display("INFO: FRE correctly not asserted when DAV low");
                end
            end
        join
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
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS should be high after reset, got %b", SS);
        end
        if (FRE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE should be low after reset, got %b", FRE);
        end
        $display("INFO: Post-reset state verified");

        // --------------------------------------------------
        // Test 1: frame_complete_with_data (MSB-first, Mode 0)
        // --------------------------------------------------
        $display("--- Test 1: frame_complete_with_data (MSB-first, Mode 0) ---");
        configure_spi(1'b0, 2'b00, 3'd0);
        run_frame_and_check(
            .data(9'h1A5),          // TD with bit8=1 (write), data=0xA5
            .dav_during_frame(1'b1),
            .miso_data(8'h5A),
            .expect_fre(1'b1),
            .expect_ss_deassert(1'b1)
        );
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
        run_frame_and_check(
            .data(9'h0C3),          // TD with bit8=0 (read), data=0xC3
            .dav_during_frame(1'b1),
            .miso_data(8'h3C),
            .expect_fre(1'b1),
            .expect_ss_deassert(1'b1)
        );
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
        run_frame_and_check(
            .data(9'h1FF),
            .dav_during_frame(1'b1),
            .miso_data(8'hAA),
            .expect_fre(1'b1),
            .expect_ss_deassert(1'b1)
        );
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
        run_frame_and_check(
            .data(9'h055),
            .dav_during_frame(1'b1),
            .miso_data(8'h99),
            .expect_fre(1'b1),
            .expect_ss_deassert(1'b1)
        );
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
        run_frame_and_check(
            .data(9'h0FF),
            .dav_during_frame(1'b0),
            .miso_data(8'h00),
            .expect_fre(1'b0),
            .expect_ss_deassert(1'b1)
        );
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
        repeat(20) @(posedge Clk);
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
        run_frame_and_check(
            .data(9'h111),
            .dav_during_frame(1'b1),
            .miso_data(8'h22),
            .expect_fre(1'b1),
            .expect_ss_deassert(1'b1)
        );
        if (RD !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame 1 RD mismatch");
        end
        
        // Small delay between frames
        repeat(10) @(posedge Clk);
        
        // Frame 2
        run_frame_and_check(
            .data(9'h133),
            .dav_during_frame(1'b1),
            .miso_data(8'h44),
            .expect_fre(1'b1),
            .expect_ss_deassert(1'b1)
        );
        if (RD !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame 2 RD mismatch");
        end
        
        // Frame 3 with DAV low
        repeat(10) @(posedge Clk);
        run_frame_and_check(
            .data(9'h155),
            .dav_during_frame(1'b0),
            .miso_data(8'h66),
            .expect_fre(1'b0),
            .expect_ss_deassert(1'b1)
        );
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
        
        // SS should still be low when FRE is asserted (frame just completed)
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
        run_frame_and_check(
            .data(9'h000),
            .dav_during_frame(1'b1),
            .miso_data(8'h00),
            .expect_fre(1'b1),
            .expect_ss_deassert(1'b1)
        );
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
        run_frame_and_check(
            .data(9'h1FF),
            .dav_during_frame(1'b1),
            .miso_data(8'hFF),
            .expect_fre(1'b1),
            .expect_ss_deassert(1'b1)
        );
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
        repeat(5) @(posedge Clk);
        DAV <= 1'b0;
        repeat(5) @(posedge Clk);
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

        // All tests passed
        $display("============================================");
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_FRAME_COMPLETION]");
        $display("============================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Global timeout reached");
    end

endmodule
