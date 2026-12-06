module tb_REQ_DATA_SHIFT_OUT;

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

    // Internal DUT signal probing via hierarchical paths
    // (Icarus Verilog supports hierarchical references)
    wire        dut_Ld;
    wire        dut_CE;
    wire        dut_CE_SCK;
    wire        dut_CE_OSR;
    wire        dut_Dir;
    wire [8:0]  dut_OSR;
    wire [7:0]  dut_ISR;
    wire [3:0]  dut_BitCnt;
    wire        dut_TC_BitCnt;
    wire        dut_RdEn;
    wire        dut_SCK_Lvl;
    wire        dut_SCK_Inv;
    wire        dut_COS_SCK_Lvl;
    wire [2:0]  dut_rRate;
    wire [7:0]  dut_CE_Cntr;
    wire        dut_Rst_SCK;

    assign dut_Ld          = dut.Ld;
    assign dut_CE          = dut.CE;
    assign dut_CE_SCK      = dut.CE_SCK;
    assign dut_CE_OSR      = dut.CE_OSR;
    assign dut_Dir         = dut.Dir;
    assign dut_OSR         = dut.OSR;
    assign dut_ISR         = dut.ISR;
    assign dut_BitCnt      = dut.BitCnt;
    assign dut_TC_BitCnt   = dut.TC_BitCnt;
    assign dut_RdEn        = dut.RdEn;
    assign dut_SCK_Lvl     = dut.SCK_Lvl;
    assign dut_SCK_Inv     = dut.SCK_Inv;
    assign dut_COS_SCK_Lvl = dut.COS_SCK_Lvl;
    assign dut_rRate       = dut.rRate;
    assign dut_CE_Cntr     = dut.CE_Cntr;
    assign dut_Rst_SCK     = dut.Rst_SCK;

    // Test control
    integer test_cycle;
    integer i;
    reg [8:0] expected_OSR;
    reg       expected_MOSI;

    // Task: Apply reset
    task apply_reset;
    begin
        Rst <= 1'b1;
        DAV <= 1'b0;
        TD  <= 9'h0;
        MISO <= 1'b0;
        LSB <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b000;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    end
    endtask

    // Task: Configure SPI mode and wait for stabilization
    task configure_spi(input lsb_val, input [1:0] mode_val, input [2:0] rate_val);
    begin
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        // Wait a few cycles for internal registers to update
        repeat(5) @(posedge Clk);
    end
    endtask

    // Task: Load transmit data and wait for SS assertion
    task load_data(input [8:0] data);
    begin
        // Wait until DUT is idle (SS high, not busy)
        @(posedge Clk);
        DAV <= 1'b1;
        TD  <= data;
        @(posedge Clk);
        DAV <= 1'b0;
        // Wait for SS to go low (transaction start)
        wait(SS == 1'b0);
    end
    endtask

    // Task: Wait for a CE_OSR pulse (rising edge of CE_OSR)
    task wait_ce_osr;
    begin
        @(posedge dut_CE_OSR);
    end
    endtask

    // Task: Wait for transaction completion (SS goes high)
    task wait_transaction_done;
    begin
        wait(SS == 1'b1);
        @(posedge Clk);
    end
    endtask

    // Task: Check MOSI against expected value
    task check_mosi(input expected_val, input string context);
    begin
        if (MOSI !== expected_val) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] %s: MOSI = %b, expected = %b", context, MOSI, expected_val);
        end
    end
    endtask

    // Task: Check OSR value via hierarchical path
    task check_osr(input [8:0] expected_val, input string context);
    begin
        if (dut_OSR !== expected_val) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] %s: OSR = %h, expected = %h", context, dut_OSR, expected_val);
        end
    end
    endtask

    // Task: Check that MOSI is driven from correct bit of OSR
    task check_mosi_from_osr(input string context);
    begin
        if (dut_Dir == 1'b0) begin
            // MSB-first: MOSI should be OSR[8] (bit 8 is the first bit out)
            if (MOSI !== dut_OSR[8]) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] %s: MSB-first: MOSI = %b, OSR[8] = %b", context, MOSI, dut_OSR[8]);
            end
        end else begin
            // LSB-first: MOSI should be OSR[0]
            if (MOSI !== dut_OSR[0]) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] %s: LSB-first: MOSI = %b, OSR[0] = %b", context, MOSI, dut_OSR[0]);
            end
        end
    end
    endtask

    // =========================================================================
    // Test: lsb_first_shift
    // Description: Verify LSB-first shift: OSR shifts right on each CE_OSR,
    //              and MOSI reflects OSR[0].
    // =========================================================================
    task test_lsb_first_shift;
    reg [8:0] tx_data;
    integer bit_idx;
    begin
        $display("Running test: lsb_first_shift");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000); // LSB=1, Mode=0, Rate=0 (fastest)

        tx_data = 9'b1_1010_0110; // Bit 8 = 1, data = 0xA6
        load_data(tx_data);

        // After load, OSR should contain tx_data
        check_osr(tx_data, "lsb_first_shift: after load");

        // Expected OSR evolution: shift right, MSB fills with 0 (or 1? depends on design)
        // According to spec: OSR shifts right (LSB-first). Typically, shift right
        // means OSR[8:0] <= {1'b0, OSR[8:1]} or similar. We'll track expected.
        expected_OSR = tx_data;

        // Check MOSI before first shift (should be OSR[0])
        check_mosi_from_osr("lsb_first_shift: before first shift");

        // Now step through 8 CE_OSR events (8 data bits)
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            wait_ce_osr();
            // After CE_OSR, OSR should have shifted right by 1
            expected_OSR = {1'b0, expected_OSR[8:1]};
            check_osr(expected_OSR, $sformatf("lsb_first_shift: after shift %0d", bit_idx));
            check_mosi_from_osr($sformatf("lsb_first_shift: after shift %0d", bit_idx));
        end

        wait_transaction_done();
        $display("PASS: lsb_first_shift");
    end
    endtask

    // =========================================================================
    // Test: msb_first_shift
    // Description: Verify MSB-first shift: OSR shifts left on each CE_OSR,
    //              and MOSI reflects OSR[8].
    // =========================================================================
    task test_msb_first_shift;
    reg [8:0] tx_data;
    integer bit_idx;
    begin
        $display("Running test: msb_first_shift");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000); // LSB=0, Mode=0, Rate=0

        tx_data = 9'b1_0101_1001; // Bit 8 = 1, data = 0x59
        load_data(tx_data);

        check_osr(tx_data, "msb_first_shift: after load");

        expected_OSR = tx_data;
        check_mosi_from_osr("msb_first_shift: before first shift");

        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            wait_ce_osr();
            // MSB-first: shift left, LSB fills with 0
            expected_OSR = {expected_OSR[7:0], 1'b0};
            check_osr(expected_OSR, $sformatf("msb_first_shift: after shift %0d", bit_idx));
            check_mosi_from_osr($sformatf("msb_first_shift: after shift %0d", bit_idx));
        end

        wait_transaction_done();
        $display("PASS: msb_first_shift");
    end
    endtask

    // =========================================================================
    // Test: mosi_lsb_output
    // Description: Verify MOSI outputs correct bit sequence for LSB-first
    //              with a known pattern.
    // =========================================================================
    task test_mosi_lsb_output;
    reg [8:0] tx_data;
    reg [7:0] expected_bits;
    integer bit_idx;
    begin
        $display("Running test: mosi_lsb_output");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000);

        // Use a pattern where bits are easily identifiable
        tx_data = 9'b0_1001_0110; // LSB-first order: 0,1,1,0,1,0,0,1
        // Expected MOSI sequence (LSB first): 0,1,1,0,1,0,0,1
        expected_bits = tx_data[7:0]; // bits [0] first

        load_data(tx_data);

        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            // Check MOSI before shift
            check_mosi(expected_bits[bit_idx], $sformatf("mosi_lsb_output: bit %0d", bit_idx));
            wait_ce_osr();
        end

        wait_transaction_done();
        $display("PASS: mosi_lsb_output");
    end
    endtask

    // =========================================================================
    // Test: mosi_msb_output
    // Description: Verify MOSI outputs correct bit sequence for MSB-first
    //              with a known pattern.
    // =========================================================================
    task test_mosi_msb_output;
    reg [8:0] tx_data;
    reg [7:0] expected_bits;
    integer bit_idx;
    begin
        $display("Running test: mosi_msb_output");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000);

        // MSB-first: bit 8 is transmitted first (often a command bit), then bits 7..0
        // According to spec: OSR is 9 bits, TD[8] is extra. MOSI driven from OSR[8] first.
        tx_data = 9'b1_1010_0101; // MSB-first: 1, then 1,0,1,0,0,1,0,1
        // Expected MOSI sequence: bit8=1, bit7=1, bit6=0, bit5=1, bit4=0, bit3=0, bit2=1, bit1=0, bit0=1
        // But only 8 bits are shifted? The spec says 8-bit data frames with TD[8] as extra.
        // We'll check all 9 bits if the DUT shifts 9 times, or 8 if only 8.
        // Based on BitCnt (0..7 or 0..8?), we'll observe actual behavior.
        // Let's check the first 8 bits (typical SPI byte transfer).
        // Actually, the DUT has 9-bit OSR, and BitCnt likely counts 8 bits (0..7).
        // We'll verify the sequence on MOSI for the first 8 CE_OSR events.

        load_data(tx_data);

        // Expected bits: OSR[8] first, then OSR[7], ..., OSR[1]
        // OSR[0] is not transmitted in an 8-bit frame? Let's see.
        // We'll capture actual MOSI on each CE_OSR and compare.
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            // Expected: bit (8 - bit_idx) of original tx_data
            check_mosi(tx_data[8 - bit_idx], $sformatf("mosi_msb_output: bit %0d", bit_idx));
            wait_ce_osr();
        end

        wait_transaction_done();
        $display("PASS: mosi_msb_output");
    end
    endtask

    // =========================================================================
    // Test: mosi_lsb_zero
    // Description: Verify MOSI outputs zero when OSR LSB is zero in LSB-first mode.
    // =========================================================================
    task test_mosi_lsb_zero;
    reg [8:0] tx_data;
    begin
        $display("Running test: mosi_lsb_zero");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000);

        // Data with LSB = 0
        tx_data = 9'b0_1111_1110; // LSB = 0
        load_data(tx_data);

        // First MOSI should be 0
        check_mosi(1'b0, "mosi_lsb_zero: first bit");
        wait_ce_osr();

        // After shift, OSR[0] should be the next bit (1)
        check_mosi(1'b1, "mosi_lsb_zero: second bit");

        wait_transaction_done();
        $display("PASS: mosi_lsb_zero");
    end
    endtask

    // =========================================================================
    // Test: mosi_msb_zero
    // Description: Verify MOSI outputs zero when OSR MSB (bit 8) is zero in MSB-first mode.
    // =========================================================================
    task test_mosi_msb_zero;
    reg [8:0] tx_data;
    begin
        $display("Running test: mosi_msb_zero");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000);

        // Data with MSB (bit 8) = 0
        tx_data = 9'b0_1010_1010;
        load_data(tx_data);

        // First MOSI should be 0
        check_mosi(1'b0, "mosi_msb_zero: first bit");
        wait_ce_osr();

        // Next bit should be bit 7 = 1
        check_mosi(1'b1, "mosi_msb_zero: second bit");

        wait_transaction_done();
        $display("PASS: mosi_msb_zero");
    end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        DAV = 1'b0;
        TD  = 9'h0;
        MISO = 1'b0;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        repeat(10) @(posedge Clk);
        Rst = 1'b0;
        repeat(5) @(posedge Clk);

        // Run all tests
        test_lsb_first_shift();
        test_msb_first_shift();
        test_mosi_lsb_output();
        test_mosi_msb_output();
        test_mosi_lsb_zero();
        test_mosi_msb_zero();

        $display("PASS: [REQ_DATA_SHIFT_OUT]");
        $finish;
    end

endmodule
