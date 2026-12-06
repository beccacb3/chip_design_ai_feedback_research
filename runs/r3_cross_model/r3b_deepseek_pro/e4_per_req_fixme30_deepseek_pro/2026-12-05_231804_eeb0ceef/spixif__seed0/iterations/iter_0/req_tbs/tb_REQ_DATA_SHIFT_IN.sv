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

    // Internal DUT signal tracking via hierarchical paths
    // (Icarus Verilog supports hierarchical access)
    wire        dut_Ld;
    wire        dut_CE;
    wire        dut_CE_ISR;
    wire        dut_Dir;
    wire [7:0]  dut_ISR;
    wire [3:0]  dut_BitCnt;
    wire        dut_TC_BitCnt;
    wire        dut_FWE;
    wire        dut_FRE;
    wire        dut_SS;
    wire        dut_SCK;
    wire        dut_MOSI;

    // Hierarchical references to internal signals
    assign dut_Ld        = dut.Ld;
    assign dut_CE        = dut.CE;
    assign dut_CE_ISR    = dut.CE_ISR;
    assign dut_Dir       = dut.Dir;
    assign dut_ISR       = dut.ISR;
    assign dut_BitCnt    = dut.BitCnt;
    assign dut_TC_BitCnt = dut.TC_BitCnt;
    assign dut_FWE       = dut.FWE;
    assign dut_FRE       = dut.FRE;
    assign dut_SS        = dut.SS;
    assign dut_SCK       = dut.SCK;
    assign dut_MOSI      = dut.MOSI;

    // Test control
    integer test_pass;
    integer test_fail;
    integer test_count;

    // Expected values
    reg [7:0] expected_RD;
    reg [7:0] expected_ISR;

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
        // Wait for FWE to be asserted
        wait(FWE == 1'b1);
        @(posedge Clk);
    endtask

    // Task to drive MISO with a specific byte value (LSB-first or MSB-first)
    // This task must be called in parallel with the transaction
    // It monitors SCK edges to know when to change MISO
    task drive_miso_lsb_first(input [7:0] miso_byte);
        integer i;
        reg [7:0] shift_reg;
        shift_reg = miso_byte;
        // Wait for SS to go low
        wait(SS == 1'b0);
        // For LSB-first, MISO is sampled on specific SCK edges depending on mode
        // Mode 0: CPOL=0, CPHA=0 -> data sampled on SCK rising edge, changed on falling edge
        // Mode 1: CPOL=0, CPHA=1 -> data sampled on SCK falling edge, changed on rising edge
        // Mode 2: CPOL=1, CPHA=0 -> data sampled on SCK falling edge, changed on rising edge
        // Mode 3: CPOL=1, CPHA=1 -> data sampled on SCK rising edge, changed on falling edge
        // We'll drive MISO on the opposite edge of sampling
        // For simplicity, we'll drive MISO just before the sampling edge
        // We'll use a generic approach: wait for SCK to change, then drive next bit
        for (i = 0; i < 8; i = i + 1) begin
            // Wait for SCK edge (we'll drive on the edge opposite to sampling)
            // Since we don't know exact timing, we'll use a small delay after SCK changes
            @(SCK);
            MISO <= shift_reg[0];
            shift_reg = shift_reg >> 1;
        end
        // After 8 bits, wait for FWE
        wait(FWE == 1'b1);
        @(posedge Clk);
    endtask

    task drive_miso_msb_first(input [7:0] miso_byte);
        integer i;
        reg [7:0] shift_reg;
        shift_reg = miso_byte;
        wait(SS == 1'b0);
        for (i = 0; i < 8; i = i + 1) begin
            @(SCK);
            MISO <= shift_reg[7];
            shift_reg = shift_reg << 1;
        end
        wait(FWE == 1'b1);
        @(posedge Clk);
    endtask

    // Task to check RD output
    task check_rd(input [7:0] expected);
        if (RD !== expected) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD mismatch. Expected: 0x%02h, Got: 0x%02h", expected, RD);
        end
    endtask

    // Task to check ISR internal value
    task check_isr(input [7:0] expected);
        if (dut_ISR !== expected) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] ISR mismatch. Expected: 0x%02h, Got: 0x%02h", expected, dut_ISR);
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
        test_pass = 0;
        test_fail = 0;
        test_count = 0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: LSB-first capture (Mode 0)
        // ============================================
        $display("Test 1: LSB-first capture (Mode 0)");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000); // LSB=1, Mode=0, Rate=0 (fastest)
        fork
            begin
                start_transaction(9'h0AA); // TD[8]=0 (write), data=0xAA
            end
            begin
                drive_miso_lsb_first(8'h55); // MISO = 0x55
            end
        join
        // After transaction, RD should be 0x55
        check_rd(8'h55);
        check_isr(8'h55);
        check_fwe_asserted();
        $display("Test 1 PASSED");

        // ============================================
        // Test 2: MSB-first capture (Mode 0)
        // ============================================
        $display("Test 2: MSB-first capture (Mode 0)");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b000); // LSB=0, Mode=0, Rate=0
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h55);
            end
        join
        check_rd(8'h55);
        check_isr(8'h55);
        check_fwe_asserted();
        $display("Test 2 PASSED");

        // ============================================
        // Test 3: MISO captured high (all ones) - LSB-first
        // ============================================
        $display("Test 3: MISO captured high (all ones) - LSB-first");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'hFF);
            end
        join
        check_rd(8'hFF);
        check_isr(8'hFF);
        check_fwe_asserted();
        $display("Test 3 PASSED");

        // ============================================
        // Test 4: MISO captured low (all zeros) - LSB-first
        // ============================================
        $display("Test 4: MISO captured low (all zeros) - LSB-first");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h00);
            end
        join
        check_rd(8'h00);
        check_isr(8'h00);
        check_fwe_asserted();
        $display("Test 4 PASSED");

        // ============================================
        // Test 5: MISO captured high (all ones) - MSB-first
        // ============================================
        $display("Test 5: MISO captured high (all ones) - MSB-first");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'hFF);
            end
        join
        check_rd(8'hFF);
        check_isr(8'hFF);
        check_fwe_asserted();
        $display("Test 5 PASSED");

        // ============================================
        // Test 6: MISO captured low (all zeros) - MSB-first
        // ============================================
        $display("Test 6: MISO captured low (all zeros) - MSB-first");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h00);
            end
        join
        check_rd(8'h00);
        check_isr(8'h00);
        check_fwe_asserted();
        $display("Test 6 PASSED");

        // ============================================
        // Test 7: LSB-first capture with alternating bits (0xAA)
        // ============================================
        $display("Test 7: LSB-first capture with alternating bits (0xAA)");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'hAA);
            end
        join
        check_rd(8'hAA);
        check_isr(8'hAA);
        check_fwe_asserted();
        $display("Test 7 PASSED");

        // ============================================
        // Test 8: MSB-first capture with alternating bits (0xAA)
        // ============================================
        $display("Test 8: MSB-first capture with alternating bits (0xAA)");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'hAA);
            end
        join
        check_rd(8'hAA);
        check_isr(8'hAA);
        check_fwe_asserted();
        $display("Test 8 PASSED");

        // ============================================
        // Test 9: LSB-first capture with pattern 0x12
        // ============================================
        $display("Test 9: LSB-first capture with pattern 0x12");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h12);
            end
        join
        check_rd(8'h12);
        check_isr(8'h12);
        check_fwe_asserted();
        $display("Test 9 PASSED");

        // ============================================
        // Test 10: MSB-first capture with pattern 0x12
        // ============================================
        $display("Test 10: MSB-first capture with pattern 0x12");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h12);
            end
        join
        check_rd(8'h12);
        check_isr(8'h12);
        check_fwe_asserted();
        $display("Test 10 PASSED");

        // ============================================
        // Test 11: LSB-first capture with Mode 1 (CPOL=0, CPHA=1)
        // ============================================
        $display("Test 11: LSB-first capture with Mode 1");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b01, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h5A);
            end
        join
        check_rd(8'h5A);
        check_isr(8'h5A);
        check_fwe_asserted();
        $display("Test 11 PASSED");

        // ============================================
        // Test 12: MSB-first capture with Mode 1
        // ============================================
        $display("Test 12: MSB-first capture with Mode 1");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b01, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h5A);
            end
        join
        check_rd(8'h5A);
        check_isr(8'h5A);
        check_fwe_asserted();
        $display("Test 12 PASSED");

        // ============================================
        // Test 13: LSB-first capture with Mode 2 (CPOL=1, CPHA=0)
        // ============================================
        $display("Test 13: LSB-first capture with Mode 2");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b10, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h3C);
            end
        join
        check_rd(8'h3C);
        check_isr(8'h3C);
        check_fwe_asserted();
        $display("Test 13 PASSED");

        // ============================================
        // Test 14: MSB-first capture with Mode 2
        // ============================================
        $display("Test 14: MSB-first capture with Mode 2");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b10, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h3C);
            end
        join
        check_rd(8'h3C);
        check_isr(8'h3C);
        check_fwe_asserted();
        $display("Test 14 PASSED");

        // ============================================
        // Test 15: LSB-first capture with Mode 3 (CPOL=1, CPHA=1)
        // ============================================
        $display("Test 15: LSB-first capture with Mode 3");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b11, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'hC3);
            end
        join
        check_rd(8'hC3);
        check_isr(8'hC3);
        check_fwe_asserted();
        $display("Test 15 PASSED");

        // ============================================
        // Test 16: MSB-first capture with Mode 3
        // ============================================
        $display("Test 16: MSB-first capture with Mode 3");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b11, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'hC3);
            end
        join
        check_rd(8'hC3);
        check_isr(8'hC3);
        check_fwe_asserted();
        $display("Test 16 PASSED");

        // ============================================
        // Test 17: LSB-first capture with slower rate (Rate=1)
        // ============================================
        $display("Test 17: LSB-first capture with Rate=1");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b001);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h77);
            end
        join
        check_rd(8'h77);
        check_isr(8'h77);
        check_fwe_asserted();
        $display("Test 17 PASSED");

        // ============================================
        // Test 18: MSB-first capture with slower rate (Rate=1)
        // ============================================
        $display("Test 18: MSB-first capture with Rate=1");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b001);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h77);
            end
        join
        check_rd(8'h77);
        check_isr(8'h77);
        check_fwe_asserted();
        $display("Test 18 PASSED");

        // ============================================
        // Test 19: LSB-first capture with Rate=2
        // ============================================
        $display("Test 19: LSB-first capture with Rate=2");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b010);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h88);
            end
        join
        check_rd(8'h88);
        check_isr(8'h88);
        check_fwe_asserted();
        $display("Test 19 PASSED");

        // ============================================
        // Test 20: MSB-first capture with Rate=2
        // ============================================
        $display("Test 20: MSB-first capture with Rate=2");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b010);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h88);
            end
        join
        check_rd(8'h88);
        check_isr(8'h88);
        check_fwe_asserted();
        $display("Test 20 PASSED");

        // ============================================
        // Test 21: Verify FRE is asserted at end of frame
        // ============================================
        $display("Test 21: Verify FRE assertion");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h99);
            end
        join
        check_fre_asserted();
        $display("Test 21 PASSED");

        // ============================================
        // Test 22: Multiple consecutive transactions
        // ============================================
        $display("Test 22: Multiple consecutive transactions");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000);
        // Transaction 1
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h11);
            end
        join
        check_rd(8'h11);
        // Transaction 2
        fork
            begin
                start_transaction(9'h0BB);
            end
            begin
                drive_miso_lsb_first(8'h22);
            end
        join
        check_rd(8'h22);
        // Transaction 3
        fork
            begin
                start_transaction(9'h0CC);
            end
            begin
                drive_miso_lsb_first(8'h33);
            end
        join
        check_rd(8'h33);
        $display("Test 22 PASSED");

        // ============================================
        // Test 23: MSB-first multiple consecutive transactions
        // ============================================
        $display("Test 23: MSB-first multiple consecutive transactions");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b000);
        // Transaction 1
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h44);
            end
        join
        check_rd(8'h44);
        // Transaction 2
        fork
            begin
                start_transaction(9'h0BB);
            end
            begin
                drive_miso_msb_first(8'h55);
            end
        join
        check_rd(8'h55);
        // Transaction 3
        fork
            begin
                start_transaction(9'h0CC);
            end
            begin
                drive_miso_msb_first(8'h66);
            end
        join
        check_rd(8'h66);
        $display("Test 23 PASSED");

        // ============================================
        // Test 24: LSB-first capture with TD[8]=1 (read operation)
        // ============================================
        $display("Test 24: LSB-first capture with TD[8]=1");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h1AA); // TD[8]=1
            end
            begin
                drive_miso_lsb_first(8'h7E);
            end
        join
        check_rd(8'h7E);
        check_isr(8'h7E);
        check_fwe_asserted();
        $display("Test 24 PASSED");

        // ============================================
        // Test 25: MSB-first capture with TD[8]=1
        // ============================================
        $display("Test 25: MSB-first capture with TD[8]=1");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h1AA);
            end
            begin
                drive_miso_msb_first(8'h7E);
            end
        join
        check_rd(8'h7E);
        check_isr(8'h7E);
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
