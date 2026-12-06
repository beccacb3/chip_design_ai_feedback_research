`timescale 1ns / 1ps

module tb_SPIxIF;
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

    // Testbench state
    reg  [7:0]  miso_data_to_send;
    reg         miso_send_active;
    reg  [2:0]  miso_send_idx;
    reg         miso_send_lsb;
    reg         sck_prev;
    reg         sck_rise;
    reg         sck_fall;
    reg         cpol;
    reg         cpha;
    reg         sampling_edge;
    reg         shifting_edge;
    reg  [7:0]  mosi_captured;
    reg  [2:0]  mosi_capture_idx;
    reg         mosi_capture_active;
    reg         mosi_capture_lsb;
    reg  [7:0]  rd_captured;
    reg         rd_valid;
    integer     i;

    // Instantiate DUT
    SPIxIF u_dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );

    // Clock generation: 100 MHz (10 ns period)
    initial begin
        Clk = 1'b0;
        forever #5 Clk = ~Clk;
    end

    // SCK edge detection (registered to avoid races)
    always @(posedge Clk or posedge Rst) begin
        if (Rst) begin
            sck_prev <= 1'b0;
            sck_rise <= 1'b0;
            sck_fall <= 1'b0;
        end else begin
            sck_prev <= SCK;
            sck_rise <= (SCK == 1'b1 && sck_prev == 1'b0);
            sck_fall <= (SCK == 1'b0 && sck_prev == 1'b1);
        end
    end

    // Determine sampling and shifting edges based on SPI mode
    // Mode[1] = CPOL, Mode[0] = CPHA
    // CPOL=0: SCK idle low, CPOL=1: SCK idle high
    // CPHA=0: sample on leading edge, shift on trailing edge
    // CPHA=1: sample on trailing edge, shift on leading edge
    always @(*) begin
        cpol = Mode[1];
        cpha = Mode[0];

        if (cpha == 1'b0) begin
            // Sample on leading edge, shift on trailing edge
            if (cpol == 1'b0) begin
                sampling_edge = sck_rise;
                shifting_edge = sck_fall;
            end else begin
                sampling_edge = sck_fall;
                shifting_edge = sck_rise;
            end
        end else begin
            // Sample on trailing edge, shift on leading edge
            if (cpol == 1'b0) begin
                sampling_edge = sck_fall;
                shifting_edge = sck_rise;
            end else begin
                sampling_edge = sck_rise;
                shifting_edge = sck_fall;
            end
        end
    end

    // MISO stimulus generation
    // Drive MISO combinatorially based on SCK edges to avoid race conditions
    // MISO is updated on shifting_edge so it is stable for the DUT's sampling_edge
    always @(posedge Clk or posedge Rst) begin
        if (Rst) begin
            MISO <= 1'b0;
            miso_send_active <= 1'b0;
            miso_send_idx <= 3'd0;
            miso_data_to_send <= 8'd0;
            miso_send_lsb <= 1'b0;
        end else begin
            if (!miso_send_active && DAV && SS == 1'b0) begin
                // Start sending MISO data when transaction begins
                miso_send_active <= 1'b1;
                miso_send_idx <= 3'd0;
                miso_send_lsb <= LSB;
            end

            if (miso_send_active) begin
                // Drive MISO on shifting edges so it's stable for sampling
                if (shifting_edge) begin
                    if (miso_send_lsb) begin
                        MISO <= miso_data_to_send[miso_send_idx];
                    end else begin
                        MISO <= miso_data_to_send[7 - miso_send_idx];
                    end
                    if (miso_send_idx == 3'd7) begin
                        miso_send_active <= 1'b0;
                    end else begin
                        miso_send_idx <= miso_send_idx + 1;
                    end
                end
            end else begin
                MISO <= 1'b0;
            end
        end
    end

    // Capture MOSI on shifting edges
    always @(posedge Clk or posedge Rst) begin
        if (Rst) begin
            mosi_captured <= 8'd0;
            mosi_capture_idx <= 3'd0;
            mosi_capture_active <= 1'b0;
            mosi_capture_lsb <= 1'b0;
        end else begin
            if (!mosi_capture_active && DAV && SS == 1'b0) begin
                mosi_capture_active <= 1'b1;
                mosi_capture_idx <= 3'd0;
                mosi_capture_lsb <= LSB;
                mosi_captured <= 8'd0;
            end

            if (mosi_capture_active && shifting_edge) begin
                if (mosi_capture_lsb) begin
                    mosi_captured[mosi_capture_idx] <= MOSI;
                end else begin
                    mosi_captured[7 - mosi_capture_idx] <= MOSI;
                end
                if (mosi_capture_idx == 3'd7) begin
                    mosi_capture_active <= 1'b0;
                end else begin
                    mosi_capture_idx <= mosi_capture_idx + 1;
                end
            end
        end
    end

    // Capture RD when FWE is asserted
    always @(posedge Clk or posedge Rst) begin
        if (Rst) begin
            rd_captured <= 8'd0;
            rd_valid <= 1'b0;
        end else begin
            if (FWE) begin
                rd_captured <= RD;
                rd_valid <= 1'b1;
            end else begin
                rd_valid <= 1'b0;
            end
        end
    end

    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 1'b1;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'd0;
        DAV = 1'b0;
        TD = 9'd0;
        miso_data_to_send = 8'd0;

        // Hold reset for sufficient time
        repeat(20) @(posedge Clk);
        Rst = 1'b0;
        repeat(10) @(posedge Clk);

        $display("============================================");
        $display("SPIxIF Testbench Starting");
        $display("============================================");

        // Test 1: Reset state verification
        test_reset_state();

        // Test 2: Basic MSB-first transaction (Mode 0)
        test_spi_transaction(2'b00, 1'b0, 3'd0, 8'h55, 8'hAA);

        // Test 3: Basic LSB-first transaction (Mode 0)
        test_spi_transaction(2'b00, 1'b1, 3'd0, 8'h33, 8'hCC);

        // Test 4: Mode 1 (CPOL=0, CPHA=1)
        test_spi_transaction(2'b01, 1'b0, 3'd0, 8'h0F, 8'hF0);

        // Test 5: Mode 2 (CPOL=1, CPHA=0)
        test_spi_transaction(2'b10, 1'b0, 3'd0, 8'h12, 8'h34);

        // Test 6: Mode 3 (CPOL=1, CPHA=1)
        test_spi_transaction(2'b11, 1'b0, 3'd0, 8'h56, 8'h78);

        // Test 7: Different rates
        test_spi_transaction(2'b00, 1'b0, 3'd1, 8'h9A, 8'hBC);
        test_spi_transaction(2'b00, 1'b0, 3'd2, 8'hDE, 8'hF0);
        test_spi_transaction(2'b00, 1'b0, 3'd3, 8'h11, 8'h22);
        test_spi_transaction(2'b00, 1'b0, 3'd4, 8'h33, 8'h44);
        test_spi_transaction(2'b00, 1'b0, 3'd5, 8'h55, 8'h66);
        test_spi_transaction(2'b00, 1'b0, 3'd6, 8'h77, 8'h88);
        test_spi_transaction(2'b00, 1'b0, 3'd7, 8'h99, 8'hAA);

        // Test 8: Back-to-back transactions
        test_back_to_back();

        // Test 9: DAV timing - DAV held high
        test_dav_held_high();

        // Test 10: SS behavior verification
        test_ss_behavior();

        // Test 11: FRE behavior
        test_fre_behavior();

        // Test 12: Corner case - all zeros
        test_spi_transaction(2'b00, 1'b0, 3'd0, 8'h00, 8'h00);

        // Test 13: Corner case - all ones
        test_spi_transaction(2'b00, 1'b0, 3'd0, 8'hFF, 8'hFF);

        // Test 14: Corner case - alternating bits
        test_spi_transaction(2'b00, 1'b0, 3'd0, 8'hAA, 8'h55);

        // Test 15: LSB-first with Mode 3
        test_spi_transaction(2'b11, 1'b1, 3'd2, 8'hC3, 8'h3C);

        // Test 16: TD[8] bit verification (read/write indicator)
        test_td8_bit();

        // Test 17: Multiple transactions with different modes
        test_multiple_modes();

        // All tests passed
        $display("============================================");
        $display("ALL TESTS PASSED");
        $display("============================================");
        $finish;
    end

    // Task: Test reset state
    task test_reset_state();
        reg ss_val;
        reg fre_val;
        reg fwe_val;
        reg sck_val;
        begin
            $display("Test 1: Reset state verification");

            // Ensure DUT is idle before testing reset
            // Wait for SS to be high with timeout
            repeat(100) @(posedge Clk);
            #1; // Small delay to avoid race conditions
            if (SS !== 1'b1) begin
                $fatal(1, "FAIL: SS not high before reset test");
            end

            // Apply reset synchronously
            @(negedge Clk);
            Rst = 1'b1;
            // Hold reset for many cycles to ensure propagation
            repeat(30) @(posedge Clk);

            // Sample outputs with small delay to avoid race conditions
            #1;
            ss_val = SS;
            fre_val = FRE;
            fwe_val = FWE;
            sck_val = SCK;

            // Check outputs during reset
            if (fre_val !== 1'b0) $fatal(1, "FAIL: FRE not 0 during reset");
            if (fwe_val !== 1'b0) $fatal(1, "FAIL: FWE not 0 during reset");
            if (ss_val !== 1'b1) $fatal(1, "FAIL: SS not 1 during reset");
            // SCK idle level depends on CPOL (Mode[1]). Mode=0 => CPOL=0 => idle low
            if (sck_val !== 1'b0) $fatal(1, "FAIL: SCK not 0 during reset in Mode 0");

            // Release reset synchronously
            @(negedge Clk);
            Rst = 1'b0;
            repeat(10) @(posedge Clk);

            // Sample outputs after reset release with small delay
            #1;
            ss_val = SS;
            fre_val = FRE;
            fwe_val = FWE;

            if (fre_val !== 1'b0) $fatal(1, "FAIL: FRE not 0 after reset");
            if (fwe_val !== 1'b0) $fatal(1, "FAIL: FWE not 0 after reset");
            if (ss_val !== 1'b1) $fatal(1, "FAIL: SS not 1 after reset");

            $display("  Reset state test PASSED");
        end
    endtask

    // Task: Test SPI transaction with timeout
    task test_spi_transaction(
        input [1:0] mode,
        input lsb,
        input [2:0] rate,
        input [7:0] tx_data,
        input [7:0] expected_rx_data
    );
        reg [7:0] captured_rd;
        integer timeout;
        begin
            $display("Test: SPI transaction - Mode=%b, LSB=%b, Rate=%d, TX=0x%h, Expected RX=0x%h",
                     mode, lsb, rate, tx_data, expected_rx_data);

            // Configure DUT
            Mode = mode;
            LSB = lsb;
            Rate = rate;

            // Set up expected MISO data BEFORE asserting DAV
            miso_data_to_send = expected_rx_data;

            // Wait for any previous transaction to complete
            timeout = 0;
            while (SS !== 1'b1 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) begin
                $fatal(1, "FAIL: Timeout waiting for SS to go high before transaction");
            end
            repeat(20) @(posedge Clk);

            // Start transaction
            TD = {1'b1, tx_data}; // TD[8] = 1 for write
            DAV = 1'b1;
            @(posedge Clk);
            DAV = 1'b0;

            // Wait for transaction to complete (FWE asserted) with timeout
            timeout = 0;
            while (FWE !== 1'b1 && timeout < 100000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100000) begin
                $fatal(1, "FAIL: Timeout waiting for FWE. Mode=%b, LSB=%b, Rate=%d", mode, lsb, rate);
            end

            // Sample RD after FWE with small delay to avoid race
            @(posedge Clk);
            #1;
            captured_rd = RD;
            if (captured_rd !== expected_rx_data) begin
                $fatal(1, "FAIL: RD mismatch. Expected 0x%h, Got 0x%h", expected_rx_data, captured_rd);
            end

            // Check that FWE was asserted
            if (FWE !== 1'b1) begin
                $fatal(1, "FAIL: FWE not asserted at end of transaction");
            end

            // Wait for SS to deassert with timeout
            timeout = 0;
            while (SS !== 1'b1 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) begin
                $fatal(1, "FAIL: Timeout waiting for SS to go high after transaction");
            end
            repeat(10) @(posedge Clk);

            $display("  Transaction test PASSED");
        end
    endtask

    // Task: Test back-to-back transactions
    task test_back_to_back();
        reg [7:0] captured_rd;
        integer timeout;
        begin
            $display("Test: Back-to-back transactions");

            Mode = 2'b00;
            LSB = 1'b0;
            Rate = 3'd0;

            // First transaction
            miso_data_to_send = 8'hA5;
            TD = {1'b1, 8'h5A};
            DAV = 1'b1;
            @(posedge Clk);
            DAV = 1'b0;

            timeout = 0;
            while (FWE !== 1'b1 && timeout < 100000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100000) $fatal(1, "FAIL: Timeout waiting for FWE in back-to-back test (first)");

            @(posedge Clk);
            #1;
            captured_rd = RD;
            if (captured_rd !== 8'hA5) $fatal(1, "FAIL: First transaction RD mismatch. Expected 0xA5, Got 0x%h", captured_rd);

            // Wait for SS to go high
            timeout = 0;
            while (SS !== 1'b1 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) $fatal(1, "FAIL: Timeout waiting for SS high after first transaction");
            repeat(20) @(posedge Clk);

            // Second transaction immediately
            miso_data_to_send = 8'h3C;
            TD = {1'b1, 8'hC3};
            DAV = 1'b1;
            @(posedge Clk);
            DAV = 1'b0;

            timeout = 0;
            while (FWE !== 1'b1 && timeout < 100000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100000) $fatal(1, "FAIL: Timeout waiting for FWE in back-to-back test (second)");

            @(posedge Clk);
            #1;
            captured_rd = RD;
            if (captured_rd !== 8'h3C) $fatal(1, "FAIL: Second transaction RD mismatch. Expected 0x3C, Got 0x%h", captured_rd);

            timeout = 0;
            while (SS !== 1'b1 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) $fatal(1, "FAIL: Timeout waiting for SS high after second transaction");
            repeat(10) @(posedge Clk);

            $display("  Back-to-back test PASSED");
        end
    endtask

    // Task: Test DAV held high
    task test_dav_held_high();
        reg [7:0] captured_rd;
        integer timeout;
        begin
            $display("Test: DAV held high for multiple cycles");

            Mode = 2'b00;
            LSB = 1'b0;
            Rate = 3'd0;

            miso_data_to_send = 8'h99;
            TD = {1'b1, 8'h66};
            DAV = 1'b1;

            // Hold DAV high for several cycles
            repeat(5) @(posedge Clk);
            DAV = 1'b0;

            timeout = 0;
            while (FWE !== 1'b1 && timeout < 100000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100000) $fatal(1, "FAIL: Timeout waiting for FWE in DAV held high test");

            @(posedge Clk);
            #1;
            captured_rd = RD;
            if (captured_rd !== 8'h99) $fatal(1, "FAIL: DAV held high RD mismatch. Expected 0x99, Got 0x%h", captured_rd);

            timeout = 0;
            while (SS !== 1'b1 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) $fatal(1, "FAIL: Timeout waiting for SS high in DAV held high test");
            repeat(10) @(posedge Clk);

            $display("  DAV held high test PASSED");
        end
    endtask

    // Task: Test SS behavior
    task test_ss_behavior();
        integer timeout;
        begin
            $display("Test: SS behavior verification");

            Mode = 2'b00;
            LSB = 1'b0;
            Rate = 3'd0;

            // SS should be high initially
            #1;
            if (SS !== 1'b1) $fatal(1, "FAIL: SS not high before transaction");

            miso_data_to_send = 8'h0F;
            TD = {1'b1, 8'hF0};
            DAV = 1'b1;
            @(posedge Clk);
            DAV = 1'b0;

            // Wait for SS to go low with timeout
            timeout = 0;
            while (SS !== 1'b0 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) $fatal(1, "FAIL: Timeout waiting for SS to go low");
            $display("  SS went low after DAV");

            // Wait for transaction to complete and SS to go high
            timeout = 0;
            while (SS !== 1'b1 && timeout < 100000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100000) $fatal(1, "FAIL: Timeout waiting for SS to go high");
            $display("  SS went high after transaction");

            // Verify FWE was asserted
            #1;
            if (FWE !== 1'b1) $fatal(1, "FAIL: FWE not asserted");

            repeat(10) @(posedge Clk);

            $display("  SS behavior test PASSED");
        end
    endtask

    // Task: Test FRE behavior
    task test_fre_behavior();
        integer timeout;
        begin
            $display("Test: FRE behavior verification");

            Mode = 2'b00;
            LSB = 1'b0;
            Rate = 3'd0;

            // FRE should be low initially
            #1;
            if (FRE !== 1'b0) $fatal(1, "FAIL: FRE not low before transaction");

            miso_data_to_send = 8'h12;
            TD = {1'b1, 8'h34};
            DAV = 1'b1;
            @(posedge Clk);
            DAV = 1'b0;

            // Wait for SS to go low
            timeout = 0;
            while (SS !== 1'b0 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) $fatal(1, "FAIL: Timeout waiting for SS low in FRE test");

            // Wait for FRE to be asserted (should happen during transaction)
            timeout = 0;
            while (FRE !== 1'b1 && timeout < 100000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100000) $fatal(1, "FAIL: Timeout waiting for FRE assertion");
            $display("  FRE asserted during transaction");

            // Wait for transaction to complete
            timeout = 0;
            while (FWE !== 1'b1 && timeout < 100000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100000) $fatal(1, "FAIL: Timeout waiting for FWE in FRE test");

            timeout = 0;
            while (SS !== 1'b1 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) $fatal(1, "FAIL: Timeout waiting for SS high in FRE test");
            repeat(10) @(posedge Clk);

            $display("  FRE behavior test PASSED");
        end
    endtask

    // Task: Test TD[8] bit
    task test_td8_bit();
        reg [7:0] captured_rd;
        integer timeout;
        begin
            $display("Test: TD[8] bit verification");

            Mode = 2'b00;
            LSB = 1'b0;
            Rate = 3'd0;

            // Test with TD[8] = 0
            miso_data_to_send = 8'h77;
            TD = {1'b0, 8'h88};
            DAV = 1'b1;
            @(posedge Clk);
            DAV = 1'b0;

            timeout = 0;
            while (FWE !== 1'b1 && timeout < 100000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100000) $fatal(1, "FAIL: Timeout waiting for FWE in TD[8]=0 test");

            @(posedge Clk);
            #1;
            captured_rd = RD;
            if (captured_rd !== 8'h77) $fatal(1, "FAIL: TD[8]=0 RD mismatch. Expected 0x77, Got 0x%h", captured_rd);

            timeout = 0;
            while (SS !== 1'b1 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) $fatal(1, "FAIL: Timeout waiting for SS high in TD[8]=0 test");
            repeat(20) @(posedge Clk);

            // Test with TD[8] = 1
            miso_data_to_send = 8'h44;
            TD = {1'b1, 8'hBB};
            DAV = 1'b1;
            @(posedge Clk);
            DAV = 1'b0;

            timeout = 0;
            while (FWE !== 1'b1 && timeout < 100000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100000) $fatal(1, "FAIL: Timeout waiting for FWE in TD[8]=1 test");

            @(posedge Clk);
            #1;
            captured_rd = RD;
            if (captured_rd !== 8'h44) $fatal(1, "FAIL: TD[8]=1 RD mismatch. Expected 0x44, Got 0x%h", captured_rd);

            timeout = 0;
            while (SS !== 1'b1 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) $fatal(1, "FAIL: Timeout waiting for SS high in TD[8]=1 test");
            repeat(10) @(posedge Clk);

            $display("  TD[8] bit test PASSED");
        end
    endtask

    // Task: Test multiple modes sequentially
    task test_multiple_modes();
        reg [7:0] captured_rd;
        integer timeout;
        begin
            $display("Test: Multiple modes in sequence");

            // Mode 0
            Mode = 2'b00;
            LSB = 1'b0;
            Rate = 3'd1;
            miso_data_to_send = 8'h11;
            TD = {1'b1, 8'h22};
            DAV = 1'b1;
            @(posedge Clk);
            DAV = 1'b0;

            timeout = 0;
            while (FWE !== 1'b1 && timeout < 100000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100000) $fatal(1, "FAIL: Timeout waiting for FWE in Mode 0");

            @(posedge Clk);
            #1;
            captured_rd = RD;
            if (captured_rd !== 8'h11) $fatal(1, "FAIL: Mode 0 RD mismatch. Expected 0x11, Got 0x%h", captured_rd);

            timeout = 0;
            while (SS !== 1'b1 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) $fatal(1, "FAIL: Timeout waiting for SS high in Mode 0");
            repeat(20) @(posedge Clk);

            // Mode 1
            Mode = 2'b01;
            miso_data_to_send = 8'h33;
            TD = {1'b1, 8'h44};
            DAV = 1'b1;
            @(posedge Clk);
            DAV = 1'b0;

            timeout = 0;
            while (FWE !== 1'b1 && timeout < 100000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100000) $fatal(1, "FAIL: Timeout waiting for FWE in Mode 1");

            @(posedge Clk);
            #1;
            captured_rd = RD;
            if (captured_rd !== 8'h33) $fatal(1, "FAIL: Mode 1 RD mismatch. Expected 0x33, Got 0x%h", captured_rd);

            timeout = 0;
            while (SS !== 1'b1 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) $fatal(1, "FAIL: Timeout waiting for SS high in Mode 1");
            repeat(20) @(posedge Clk);

            // Mode 2
            Mode = 2'b10;
            miso_data_to_send = 8'h55;
            TD = {1'b1, 8'h66};
            DAV = 1'b1;
            @(posedge Clk);
            DAV = 1'b0;

            timeout = 0;
            while (FWE !== 1'b1 && timeout < 100000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100000) $fatal(1, "FAIL: Timeout waiting for FWE in Mode 2");

            @(posedge Clk);
            #1;
            captured_rd = RD;
            if (captured_rd !== 8'h55) $fatal(1, "FAIL: Mode 2 RD mismatch. Expected 0x55, Got 0x%h", captured_rd);

            timeout = 0;
            while (SS !== 1'b1 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) $fatal(1, "FAIL: Timeout waiting for SS high in Mode 2");
            repeat(20) @(posedge Clk);

            // Mode 3
            Mode = 2'b11;
            miso_data_to_send = 8'h77;
            TD = {1'b1, 8'h88};
            DAV = 1'b1;
            @(posedge Clk);
            DAV = 1'b0;

            timeout = 0;
            while (FWE !== 1'b1 && timeout < 100000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100000) $fatal(1, "FAIL: Timeout waiting for FWE in Mode 3");

            @(posedge Clk);
            #1;
            captured_rd = RD;
            if (captured_rd !== 8'h77) $fatal(1, "FAIL: Mode 3 RD mismatch. Expected 0x77, Got 0x%h", captured_rd);

            timeout = 0;
            while (SS !== 1'b1 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) $fatal(1, "FAIL: Timeout waiting for SS high in Mode 3");
            repeat(10) @(posedge Clk);

            $display("  Multiple modes test PASSED");
        end
    endtask

    // Watchdog timer to prevent infinite simulation
    initial begin
        #5000000;
        $display("FAIL: Watchdog timeout - simulation did not complete");
        $fatal(1, "FAIL: Watchdog timeout");
    end

endmodule
