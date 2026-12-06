module tb_REQ_DATA_SHIFT_IN;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         LSB;
    reg  [1:0]  Mode;
    reg  [2:0]  Rate;
    reg         DAV;
    reg  [8:0]  TD;
    reg         MISO;
    wire        FRE;
    wire        FWE;
    wire [7:0]  RD;
    wire        SS;
    wire        SCK;
    wire        MOSI;

    // Instantiate DUT
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .TD(TD),
        .MISO(MISO),
        .FRE(FRE),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Timeout counter for deadlock detection
    integer timeout_counter;
    localparam TIMEOUT_LIMIT = 100000;

    // Task to apply reset
    task apply_reset();
        Rst <= 1'b1;
        DAV <= 1'b0;
        TD  <= 9'd0;
        MISO <= 1'b0;
        LSB <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b000;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task to configure SPI mode
    task configure_spi(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // Task to start a transaction and wait for completion
    // Returns when FWE is asserted (frame complete)
    task start_transaction(input [8:0] td_val);
        TD  <= td_val;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        // Wait for FWE to be asserted with timeout
        timeout_counter = 0;
        while (FWE !== 1'b1 && timeout_counter < TIMEOUT_LIMIT) begin
            @(posedge Clk);
            timeout_counter = timeout_counter + 1;
        end
        if (timeout_counter >= TIMEOUT_LIMIT) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE assertion");
        end
    endtask

    // Determine SCK sampling edge based on SPI mode
    // Mode: {CPOL, CPHA}
    // CPOL=0, CPHA=0 (Mode 0): sample on rising SCK, drive on falling SCK
    // CPOL=0, CPHA=1 (Mode 1): sample on falling SCK, drive on rising SCK
    // CPOL=1, CPHA=0 (Mode 2): sample on falling SCK, drive on rising SCK
    // CPOL=1, CPHA=1 (Mode 3): sample on rising SCK, drive on falling SCK
    function automatic bit sample_on_rising(input [1:0] spi_mode);
        case (spi_mode)
            2'b00: sample_on_rising = 1'b1;  // Mode 0
            2'b01: sample_on_rising = 1'b0;  // Mode 1
            2'b10: sample_on_rising = 1'b0;  // Mode 2
            2'b11: sample_on_rising = 1'b1;  // Mode 3
            default: sample_on_rising = 1'b1;
        endcase
    endfunction

    // Task to drive MISO with a specific byte value (LSB-first)
    // Drives on the edge opposite to sampling to ensure setup time
    task drive_miso_lsb_first(input [7:0] miso_byte, input [1:0] spi_mode);
        integer i;
        reg [7:0] shift_reg;
        bit sample_rise;
        shift_reg = miso_byte;
        sample_rise = sample_on_rising(spi_mode);
        // Wait for SS to go low
        timeout_counter = 0;
        while (SS !== 1'b0 && timeout_counter < TIMEOUT_LIMIT) begin
            @(posedge Clk);
            timeout_counter = timeout_counter + 1;
        end
        if (timeout_counter >= TIMEOUT_LIMIT) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SS low");
        end
        // Drive 8 bits
        for (i = 0; i < 8; i = i + 1) begin
            // Drive on the edge opposite to sampling (with small delay to avoid race)
            if (sample_rise) begin
                @(negedge SCK);
            end else begin
                @(posedge SCK);
            end
            #1; // Small delay to avoid race with DUT sampling
            MISO <= shift_reg[0];
            shift_reg = shift_reg >> 1;
        end
        // Wait for FWE to be asserted
        timeout_counter = 0;
        while (FWE !== 1'b1 && timeout_counter < TIMEOUT_LIMIT) begin
            @(posedge Clk);
            timeout_counter = timeout_counter + 1;
        end
        if (timeout_counter >= TIMEOUT_LIMIT) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE after MISO drive");
        end
    endtask

    // Task to drive MISO with a specific byte value (MSB-first)
    task drive_miso_msb_first(input [7:0] miso_byte, input [1:0] spi_mode);
        integer i;
        reg [7:0] shift_reg;
        bit sample_rise;
        shift_reg = miso_byte;
        sample_rise = sample_on_rising(spi_mode);
        // Wait for SS to go low
        timeout_counter = 0;
        while (SS !== 1'b0 && timeout_counter < TIMEOUT_LIMIT) begin
            @(posedge Clk);
            timeout_counter = timeout_counter + 1;
        end
        if (timeout_counter >= TIMEOUT_LIMIT) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SS low");
        end
        // Drive 8 bits
        for (i = 0; i < 8; i = i + 1) begin
            if (sample_rise) begin
                @(negedge SCK);
            end else begin
                @(posedge SCK);
            end
            #1;
            MISO <= shift_reg[7];
            shift_reg = shift_reg << 1;
        end
        // Wait for FWE to be asserted
        timeout_counter = 0;
        while (FWE !== 1'b1 && timeout_counter < TIMEOUT_LIMIT) begin
            @(posedge Clk);
            timeout_counter = timeout_counter + 1;
        end
        if (timeout_counter >= TIMEOUT_LIMIT) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE after MISO drive");
        end
    endtask

    // Task to check RD output
    task check_rd(input [7:0] expected);
        if (RD !== expected) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD mismatch. Expected: 0x%02h, Got: 0x%02h", expected, RD);
        end
    endtask

    // Task to check that FWE is asserted
    task check_fwe_asserted();
        if (FWE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] FWE not asserted when expected");
        end
    endtask

    // Task to check that FRE is asserted
    task check_fre_asserted();
        if (FRE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] FRE not asserted when expected");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 0;
        Rst = 1;
        DAV = 0;
        TD = 9'd0;
        MISO = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        timeout_counter = 0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: LSB-first capture (Mode 0)
        // ============================================
        $display("Test 1: LSB-first capture (Mode 0)");
        configure_spi(1'b1, 2'b00, 3'b000); // LSB=1, Mode=0, Rate=0 (fastest)
        fork
            begin
                start_transaction(9'h0AA); // TD[8]=0 (write), data=0xAA
            end
            begin
                drive_miso_lsb_first(8'h55, 2'b00); // MISO = 0x55
            end
        join
        // After transaction, RD should be 0x55
        check_rd(8'h55);
        check_fwe_asserted();
        $display("Test 1 PASSED");

        // ============================================
        // Test 2: MSB-first capture (Mode 0)
        // ============================================
        $display("Test 2: MSB-first capture (Mode 0)");
        configure_spi(1'b0, 2'b00, 3'b000); // LSB=0, Mode=0, Rate=0
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h55, 2'b00);
            end
        join
        check_rd(8'h55);
        check_fwe_asserted();
        $display("Test 2 PASSED");

        // ============================================
        // Test 3: MISO captured high (all ones) - LSB-first
        // ============================================
        $display("Test 3: MISO captured high (all ones) - LSB-first");
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'hFF, 2'b00);
            end
        join
        check_rd(8'hFF);
        check_fwe_asserted();
        $display("Test 3 PASSED");

        // ============================================
        // Test 4: MISO captured low (all zeros) - LSB-first
        // ============================================
        $display("Test 4: MISO captured low (all zeros) - LSB-first");
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h00, 2'b00);
            end
        join
        check_rd(8'h00);
        check_fwe_asserted();
        $display("Test 4 PASSED");

        // ============================================
        // Test 5: MISO captured high (all ones) - MSB-first
        // ============================================
        $display("Test 5: MISO captured high (all ones) - MSB-first");
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'hFF, 2'b00);
            end
        join
        check_rd(8'hFF);
        check_fwe_asserted();
        $display("Test 5 PASSED");

        // ============================================
        // Test 6: MISO captured low (all zeros) - MSB-first
        // ============================================
        $display("Test 6: MISO captured low (all zeros) - MSB-first");
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h00, 2'b00);
            end
        join
        check_rd(8'h00);
        check_fwe_asserted();
        $display("Test 6 PASSED");

        // ============================================
        // Test 7: LSB-first capture with alternating bits (0xAA)
        // ============================================
        $display("Test 7: LSB-first capture with alternating bits (0xAA)");
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'hAA, 2'b00);
            end
        join
        check_rd(8'hAA);
        check_fwe_asserted();
        $display("Test 7 PASSED");

        // ============================================
        // Test 8: MSB-first capture with alternating bits (0xAA)
        // ============================================
        $display("Test 8: MSB-first capture with alternating bits (0xAA)");
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'hAA, 2'b00);
            end
        join
        check_rd(8'hAA);
        check_fwe_asserted();
        $display("Test 8 PASSED");

        // ============================================
        // Test 9: LSB-first capture with pattern 0x12
        // ============================================
        $display("Test 9: LSB-first capture with pattern 0x12");
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h12, 2'b00);
            end
        join
        check_rd(8'h12);
        check_fwe_asserted();
        $display("Test 9 PASSED");

        // ============================================
        // Test 10: MSB-first capture with pattern 0x12
        // ============================================
        $display("Test 10: MSB-first capture with pattern 0x12");
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h12, 2'b00);
            end
        join
        check_rd(8'h12);
        check_fwe_asserted();
        $display("Test 10 PASSED");

        // ============================================
        // Test 11: LSB-first capture with Mode 1 (CPOL=0, CPHA=1)
        // ============================================
        $display("Test 11: LSB-first capture with Mode 1");
        configure_spi(1'b1, 2'b01, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h5A, 2'b01);
            end
        join
        check_rd(8'h5A);
        check_fwe_asserted();
        $display("Test 11 PASSED");

        // ============================================
        // Test 12: MSB-first capture with Mode 1
        // ============================================
        $display("Test 12: MSB-first capture with Mode 1");
        configure_spi(1'b0, 2'b01, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h5A, 2'b01);
            end
        join
        check_rd(8'h5A);
        check_fwe_asserted();
        $display("Test 12 PASSED");

        // ============================================
        // Test 13: LSB-first capture with Mode 2 (CPOL=1, CPHA=0)
        // ============================================
        $display("Test 13: LSB-first capture with Mode 2");
        configure_spi(1'b1, 2'b10, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h3C, 2'b10);
            end
        join
        check_rd(8'h3C);
        check_fwe_asserted();
        $display("Test 13 PASSED");

        // ============================================
        // Test 14: MSB-first capture with Mode 2
        // ============================================
        $display("Test 14: MSB-first capture with Mode 2");
        configure_spi(1'b0, 2'b10, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h3C, 2'b10);
            end
        join
        check_rd(8'h3C);
        check_fwe_asserted();
        $display("Test 14 PASSED");

        // ============================================
        // Test 15: LSB-first capture with Mode 3 (CPOL=1, CPHA=1)
        // ============================================
        $display("Test 15: LSB-first capture with Mode 3");
        configure_spi(1'b1, 2'b11, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'hC3, 2'b11);
            end
        join
        check_rd(8'hC3);
        check_fwe_asserted();
        $display("Test 15 PASSED");

        // ============================================
        // Test 16: MSB-first capture with Mode 3
        // ============================================
        $display("Test 16: MSB-first capture with Mode 3");
        configure_spi(1'b0, 2'b11, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'hC3, 2'b11);
            end
        join
        check_rd(8'hC3);
        check_fwe_asserted();
        $display("Test 16 PASSED");

        // ============================================
        // Test 17: LSB-first capture with slower rate (Rate=1)
        // ============================================
        $display("Test 17: LSB-first capture with Rate=1");
        configure_spi(1'b1, 2'b00, 3'b001);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h77, 2'b00);
            end
        join
        check_rd(8'h77);
        check_fwe_asserted();
        $display("Test 17 PASSED");

        // ============================================
        // Test 18: MSB-first capture with slower rate (Rate=1)
        // ============================================
        $display("Test 18: MSB-first capture with Rate=1");
        configure_spi(1'b0, 2'b00, 3'b001);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h77, 2'b00);
            end
        join
        check_rd(8'h77);
        check_fwe_asserted();
        $display("Test 18 PASSED");

        // ============================================
        // Test 19: LSB-first capture with Rate=2
        // ============================================
        $display("Test 19: LSB-first capture with Rate=2");
        configure_spi(1'b1, 2'b00, 3'b010);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h88, 2'b00);
            end
        join
        check_rd(8'h88);
        check_fwe_asserted();
        $display("Test 19 PASSED");

        // ============================================
        // Test 20: MSB-first capture with Rate=2
        // ============================================
        $display("Test 20: MSB-first capture with Rate=2");
        configure_spi(1'b0, 2'b00, 3'b010);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h88, 2'b00);
            end
        join
        check_rd(8'h88);
        check_fwe_asserted();
        $display("Test 20 PASSED");

        // ============================================
        // Test 21: Verify FRE is asserted at end of frame
        // ============================================
        $display("Test 21: Verify FRE assertion");
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h99, 2'b00);
            end
        join
        check_fre_asserted();
        $display("Test 21 PASSED");

        // ============================================
        // Test 22: Multiple consecutive transactions (LSB-first)
        // ============================================
        $display("Test 22: Multiple consecutive transactions (LSB-first)");
        configure_spi(1'b1, 2'b00, 3'b000);
        // Transaction 1
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h11, 2'b00);
            end
        join
        check_rd(8'h11);
        // Transaction 2
        fork
            begin
                start_transaction(9'h0BB);
            end
            begin
                drive_miso_lsb_first(8'h22, 2'b00);
            end
        join
        check_rd(8'h22);
        // Transaction 3
        fork
            begin
                start_transaction(9'h0CC);
            end
            begin
                drive_miso_lsb_first(8'h33, 2'b00);
            end
        join
        check_rd(8'h33);
        $display("Test 22 PASSED");

        // ============================================
        // Test 23: MSB-first multiple consecutive transactions
        // ============================================
        $display("Test 23: MSB-first multiple consecutive transactions");
        configure_spi(1'b0, 2'b00, 3'b000);
        // Transaction 1
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h44, 2'b00);
            end
        join
        check_rd(8'h44);
        // Transaction 2
        fork
            begin
                start_transaction(9'h0BB);
            end
            begin
                drive_miso_msb_first(8'h55, 2'b00);
            end
        join
        check_rd(8'h55);
        // Transaction 3
        fork
            begin
                start_transaction(9'h0CC);
            end
            begin
                drive_miso_msb_first(8'h66, 2'b00);
            end
        join
        check_rd(8'h66);
        $display("Test 23 PASSED");

        // ============================================
        // Test 24: LSB-first capture with TD[8]=1 (read operation)
        // ============================================
        $display("Test 24: LSB-first capture with TD[8]=1");
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h1AA); // TD[8]=1
            end
            begin
                drive_miso_lsb_first(8'h7E, 2'b00);
            end
        join
        check_rd(8'h7E);
        check_fwe_asserted();
        $display("Test 24 PASSED");

        // ============================================
        // Test 25: MSB-first capture with TD[8]=1
        // ============================================
        $display("Test 25: MSB-first capture with TD[8]=1");
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h1AA);
            end
            begin
                drive_miso_msb_first(8'h7E, 2'b00);
            end
        join
        check_rd(8'h7E);
        check_fwe_asserted();
        $display("Test 25 PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        $finish;
    end

endmodule
