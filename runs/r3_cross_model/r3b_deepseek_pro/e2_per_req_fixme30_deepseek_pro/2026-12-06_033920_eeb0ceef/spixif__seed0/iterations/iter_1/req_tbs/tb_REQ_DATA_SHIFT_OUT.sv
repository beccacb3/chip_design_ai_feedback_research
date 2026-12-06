module tb_REQ_DATA_SHIFT_OUT;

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

    // DUT instantiation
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

    // Internal DUT signal probes (for verification only)
    wire        dut_Ld;
    wire        dut_CE;
    wire        dut_CE_OSR;
    wire        dut_Dir;
    wire [7:0]  dut_OSR;
    wire [7:0]  dut_ISR;
    wire [3:0]  dut_BitCnt;
    wire        dut_TC_BitCnt;

    assign dut_Ld        = dut.Ld;
    assign dut_CE        = dut.CE;
    assign dut_CE_OSR    = dut.CE_OSR;
    assign dut_Dir       = dut.Dir;
    assign dut_OSR       = dut.OSR;
    assign dut_ISR       = dut.ISR;
    assign dut_BitCnt    = dut.BitCnt;
    assign dut_TC_BitCnt = dut.TC_BitCnt;

    // Task to apply reset
    task apply_reset();
        Rst <= 1'b1;
        DAV <= 1'b0;
        TD  <= 9'd0;
        MISO <= 1'b0;
        LSB <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        repeat(4) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task to configure SPI mode and rate
    task configure(input lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // Task to load transmit data and start transaction
    task load_data(input [8:0] data);
        TD  <= data;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // Wait for SS to go low (transaction start)
    task wait_ss_low();
        while (SS !== 1'b0) @(posedge Clk);
    endtask

    // Wait for SS to go high (transaction end)
    task wait_ss_high();
        while (SS !== 1'b1) @(posedge Clk);
    endtask

    // Wait for Ld pulse (OSR load)
    task wait_ld_pulse();
        while (dut_Ld !== 1'b1) @(posedge Clk);
        @(posedge Clk); // Let OSR settle after Ld
    endtask

    // Wait for a specific number of CE_OSR pulses
    task wait_ce_osr_pulses(input int count);
        int seen;
        seen = 0;
        while (seen < count) begin
            @(posedge Clk);
            if (dut_CE_OSR === 1'b1)
                seen = seen + 1;
        end
    endtask

    // Variables for test control
    integer i;
    reg [7:0] expected_osr;
    reg [7:0] captured_osr_vals [0:7];
    reg       captured_mosi_vals [0:7];

    // ============================================================
    // Test: lsb_first_shift
    // Description: Verify LSB-first shift direction.
    // OSR should shift right (>>) on each CE_OSR.
    // ============================================================
    task test_lsb_first_shift();
        $display("Running test_lsb_first_shift...");
        apply_reset();
        configure(1'b1, 2'b00, 3'd0); // LSB=1 (LSB-first), Mode=0, Rate=0 (fastest)
        // Load data: TD[7:0] = 8'b10010110, TD[8] = 0
        load_data({1'b0, 8'b10010110});
        wait_ss_low();
        // Wait for Ld pulse to ensure OSR is loaded
        wait_ld_pulse();

        // After Ld, OSR should be TD[7:0] = 8'b10010110
        expected_osr = 8'b10010110;
        if (dut_OSR !== expected_osr) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] lsb_first_shift: Initial OSR mismatch. Expected %b, got %b",
                   expected_osr, dut_OSR);
        end

        // Capture OSR and MOSI after each CE_OSR pulse
        for (i = 0; i < 8; i++) begin
            wait_ce_osr_pulses(1);
            captured_osr_vals[i] = dut_OSR;
            captured_mosi_vals[i] = MOSI;
        end

        // Verify LSB-first shift: OSR should shift right, MSB filled with MISO (0)
        expected_osr = 8'b10010110;
        for (i = 0; i < 8; i++) begin
            expected_osr = {1'b0, expected_osr[7:1]}; // shift right, MSB gets 0
            if (captured_osr_vals[i] !== expected_osr) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] lsb_first_shift: OSR mismatch after shift %0d. Expected %b, got %b",
                       i, expected_osr, captured_osr_vals[i]);
            end
        end

        wait_ss_high();
        $display("PASS: test_lsb_first_shift");
    endtask

    // ============================================================
    // Test: msb_first_shift
    // Description: Verify MSB-first shift direction.
    // OSR should shift left (<<) on each CE_OSR.
    // ============================================================
    task test_msb_first_shift();
        $display("Running test_msb_first_shift...");
        apply_reset();
        configure(1'b0, 2'b00, 3'd0); // LSB=0 (MSB-first)
        load_data({1'b0, 8'b10010110});
        wait_ss_low();
        wait_ld_pulse();

        expected_osr = 8'b10010110;
        if (dut_OSR !== expected_osr) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] msb_first_shift: Initial OSR mismatch. Expected %b, got %b",
                   expected_osr, dut_OSR);
        end

        for (i = 0; i < 8; i++) begin
            wait_ce_osr_pulses(1);
            captured_osr_vals[i] = dut_OSR;
            captured_mosi_vals[i] = MOSI;
        end

        // MSB-first: OSR << 1, LSB gets MISO (0)
        expected_osr = 8'b10010110;
        for (i = 0; i < 8; i++) begin
            expected_osr = {expected_osr[6:0], 1'b0}; // shift left, LSB gets 0
            if (captured_osr_vals[i] !== expected_osr) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] msb_first_shift: OSR mismatch after shift %0d. Expected %b, got %b",
                       i, expected_osr, captured_osr_vals[i]);
            end
        end

        wait_ss_high();
        $display("PASS: test_msb_first_shift");
    endtask

    // ============================================================
    // Test: mosi_lsb_output
    // Description: Verify MOSI output during LSB-first shift.
    // MOSI should be driven from OSR[0] (LSB) while SS is low.
    // ============================================================
    task test_mosi_lsb_output();
        $display("Running test_mosi_lsb_output...");
        apply_reset();
        configure(1'b1, 2'b00, 3'd0); // LSB-first
        // Use a pattern where bits are distinct: 8'b11001100
        load_data({1'b0, 8'b11001100});
        wait_ss_low();
        wait_ld_pulse();

        expected_osr = 8'b11001100;
        // Check MOSI before first shift (should be OSR[0] = 0)
        if (MOSI !== expected_osr[0]) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_output: Initial MOSI mismatch. Expected %b, got %b",
                   expected_osr[0], MOSI);
        end

        for (i = 0; i < 8; i++) begin
            // Before shift, MOSI should be current OSR[0]
            if (MOSI !== dut_OSR[0]) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_output: MOSI mismatch before shift %0d. Expected %b (OSR[0]), got %b",
                       i, dut_OSR[0], MOSI);
            end
            wait_ce_osr_pulses(1);
        end

        wait_ss_high();
        $display("PASS: test_mosi_lsb_output");
    endtask

    // ============================================================
    // Test: mosi_msb_output
    // Description: Verify MOSI output during MSB-first shift.
    // MOSI should be driven from OSR[7] (MSB) while SS is low.
    // ============================================================
    task test_mosi_msb_output();
        $display("Running test_mosi_msb_output...");
        apply_reset();
        configure(1'b0, 2'b00, 3'd0); // MSB-first
        load_data({1'b0, 8'b11001100});
        wait_ss_low();
        wait_ld_pulse();

        expected_osr = 8'b11001100;
        // Check MOSI before first shift (should be OSR[7] = 1)
        if (MOSI !== expected_osr[7]) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_output: Initial MOSI mismatch. Expected %b, got %b",
                   expected_osr[7], MOSI);
        end

        for (i = 0; i < 8; i++) begin
            if (MOSI !== dut_OSR[7]) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_output: MOSI mismatch before shift %0d. Expected %b (OSR[7]), got %b",
                       i, dut_OSR[7], MOSI);
            end
            wait_ce_osr_pulses(1);
        end

        wait_ss_high();
        $display("PASS: test_mosi_msb_output");
    endtask

    // ============================================================
    // Test: mosi_lsb_zero
    // Description: Verify MOSI is driven to 0 when OSR LSB is 0 (LSB-first).
    // ============================================================
    task test_mosi_lsb_zero();
        $display("Running test_mosi_lsb_zero...");
        apply_reset();
        configure(1'b1, 2'b00, 3'd0); // LSB-first
        // Load data with LSB=0: 8'b11111110
        load_data({1'b0, 8'b11111110});
        wait_ss_low();
        wait_ld_pulse();

        // MOSI should be 0 initially
        if (MOSI !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_zero: Initial MOSI should be 0, got %b", MOSI);
        end

        // After first shift, OSR becomes 0_1111111, MOSI should be new LSB = 1
        wait_ce_osr_pulses(1);
        if (MOSI !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_zero: MOSI after shift 1 should be 1, got %b", MOSI);
        end

        // Continue shifting, eventually all bits become 0
        for (i = 1; i < 8; i++) begin
            wait_ce_osr_pulses(1);
        end

        // After 8 shifts, OSR should be all zeros, MOSI should be 0
        if (MOSI !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_zero: MOSI after all shifts should be 0, got %b", MOSI);
        end

        wait_ss_high();
        $display("PASS: test_mosi_lsb_zero");
    endtask

    // ============================================================
    // Test: mosi_msb_zero
    // Description: Verify MOSI is driven to 0 when OSR MSB is 0 (MSB-first).
    // ============================================================
    task test_mosi_msb_zero();
        $display("Running test_mosi_msb_zero...");
        apply_reset();
        configure(1'b0, 2'b00, 3'd0); // MSB-first
        // Load data with MSB=0: 8'b01111111
        load_data({1'b0, 8'b01111111});
        wait_ss_low();
        wait_ld_pulse();

        // MOSI should be 0 initially
        if (MOSI !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_zero: Initial MOSI should be 0, got %b", MOSI);
        end

        // After first shift, OSR becomes 11111110, MOSI should be new MSB = 1
        wait_ce_osr_pulses(1);
        if (MOSI !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_zero: MOSI after shift 1 should be 1, got %b", MOSI);
        end

        // Continue shifting
        for (i = 1; i < 8; i++) begin
            wait_ce_osr_pulses(1);
        end

        // After 8 shifts, OSR should be all zeros, MOSI should be 0
        if (MOSI !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_zero: MOSI after all shifts should be 0, got %b", MOSI);
        end

        wait_ss_high();
        $display("PASS: test_mosi_msb_zero");
    endtask

    // ============================================================
    // Additional corner case: Verify MOSI is only driven when SS is low.
    // ============================================================
    task test_mosi_ss_high();
        $display("Running test_mosi_ss_high...");
        apply_reset();
        configure(1'b0, 2'b00, 3'd0);
        // SS should be high after reset
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_ss_high: SS should be high after reset, got %b", SS);
        end
        // MOSI should be 0 when SS is high after reset
        if (MOSI !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_ss_high: MOSI should be 0 when SS is high after reset, got %b", MOSI);
        end
        $display("PASS: test_mosi_ss_high");
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        Clk = 0;
        Rst = 1;
        DAV = 0;
        TD = 0;
        MISO = 0;
        LSB = 0;
        Mode = 0;
        Rate = 0;

        // Wait for reset to propagate
        repeat(5) @(posedge Clk);
        Rst = 0;
        repeat(2) @(posedge Clk);

        // Run all tests
        test_lsb_first_shift();
        test_msb_first_shift();
        test_mosi_lsb_output();
        test_mosi_msb_output();
        test_mosi_lsb_zero();
        test_mosi_msb_zero();
        test_mosi_ss_high();

        $display("PASS: [REQ_DATA_SHIFT_OUT]");
        $finish;
    end

endmodule
