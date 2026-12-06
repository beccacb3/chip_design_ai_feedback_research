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

    // Testbench-local expected OSR model
    reg [7:0] expected_osr;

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
        int timeout;
        timeout = 0;
        while (SS !== 1'b0 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] Timeout waiting for SS to go low");
        end
    endtask

    // Wait for SS to go high (transaction end)
    task wait_ss_high();
        int timeout;
        timeout = 0;
        while (SS !== 1'b1 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] Timeout waiting for SS to go high");
        end
    endtask

    // Detect a rising edge on SCK (for Mode 0, CPOL=0, CPHA=0)
    // Returns when a rising SCK edge is detected
    task wait_sck_rise();
        int timeout;
        timeout = 0;
        // Wait for SCK to be low first, then wait for it to go high
        while (SCK !== 1'b0 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        while (SCK !== 1'b1 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] Timeout waiting for SCK rising edge");
        end
        // Small delay to let MOSI settle after SCK edge
        repeat(1) @(posedge Clk);
    endtask

    // Wait for a specific number of SCK rising edges (shifts)
    task wait_sck_rises(input int count);
        int i;
        for (i = 0; i < count; i++) begin
            wait_sck_rise();
        end
    endtask

    // Update expected OSR based on shift direction and MISO input
    function [7:0] shift_expected_osr(input [7:0] current_osr, input dir_lsb_first, input miso_val);
        if (dir_lsb_first) begin
            // LSB-first: shift right, MSB gets MISO
            shift_expected_osr = {miso_val, current_osr[7:1]};
        end else begin
            // MSB-first: shift left, LSB gets MISO
            shift_expected_osr = {current_osr[6:0], miso_val};
        end
    endfunction

    // ============================================================
    // Test: lsb_first_shift
    // Description: Verify LSB-first shift direction.
    // OSR should shift right (>>) on each shift event.
    // ============================================================
    task test_lsb_first_shift();
        integer i;
        $display("Running test_lsb_first_shift...");
        apply_reset();
        configure(1'b1, 2'b00, 3'd0); // LSB=1 (LSB-first), Mode=0, Rate=0 (fastest)
        // Load data: TD[7:0] = 8'b10010110, TD[8] = 0
        load_data({1'b0, 8'b10010110});
        wait_ss_low();

        // After SS goes low, OSR should be loaded with TD[7:0]
        expected_osr = 8'b10010110;

        // Check MOSI before first shift: LSB-first drives OSR[0]
        if (MOSI !== expected_osr[0]) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] lsb_first_shift: Initial MOSI mismatch. Expected %b (OSR[0]), got %b",
                   expected_osr[0], MOSI);
        end

        // Capture MOSI and update expected OSR on each SCK rising edge
        for (i = 0; i < 8; i++) begin
            // Before shift, verify MOSI matches expected OSR[0]
            if (MOSI !== expected_osr[0]) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] lsb_first_shift: MOSI mismatch before shift %0d. Expected %b, got %b",
                       i, expected_osr[0], MOSI);
            end
            // Wait for SCK rising edge (shift occurs)
            wait_sck_rise();
            // Update expected OSR: shift right, MSB gets MISO (0)
            expected_osr = shift_expected_osr(expected_osr, 1'b1, MISO);
        end

        // After 8 shifts, verify MOSI is the new OSR[0]
        if (MOSI !== expected_osr[0]) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] lsb_first_shift: MOSI mismatch after all shifts. Expected %b, got %b",
                   expected_osr[0], MOSI);
        end

        wait_ss_high();
        $display("PASS: test_lsb_first_shift");
    endtask

    // ============================================================
    // Test: msb_first_shift
    // Description: Verify MSB-first shift direction.
    // OSR should shift left (<<) on each shift event.
    // ============================================================
    task test_msb_first_shift();
        integer i;
        $display("Running test_msb_first_shift...");
        apply_reset();
        configure(1'b0, 2'b00, 3'd0); // LSB=0 (MSB-first)
        load_data({1'b0, 8'b10010110});
        wait_ss_low();

        expected_osr = 8'b10010110;

        // Check MOSI before first shift: MSB-first drives OSR[7]
        if (MOSI !== expected_osr[7]) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] msb_first_shift: Initial MOSI mismatch. Expected %b (OSR[7]), got %b",
                   expected_osr[7], MOSI);
        end

        for (i = 0; i < 8; i++) begin
            // Before shift, verify MOSI matches expected OSR[7]
            if (MOSI !== expected_osr[7]) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] msb_first_shift: MOSI mismatch before shift %0d. Expected %b, got %b",
                       i, expected_osr[7], MOSI);
            end
            wait_sck_rise();
            // Update expected OSR: shift left, LSB gets MISO (0)
            expected_osr = shift_expected_osr(expected_osr, 1'b0, MISO);
        end

        if (MOSI !== expected_osr[7]) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] msb_first_shift: MOSI mismatch after all shifts. Expected %b, got %b",
                   expected_osr[7], MOSI);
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
        integer i;
        $display("Running test_mosi_lsb_output...");
        apply_reset();
        configure(1'b1, 2'b00, 3'd0); // LSB-first
        // Use a pattern where bits are distinct: 8'b11001100
        load_data({1'b0, 8'b11001100});
        wait_ss_low();

        expected_osr = 8'b11001100;

        // Check MOSI before first shift (should be OSR[0] = 0)
        if (MOSI !== expected_osr[0]) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_output: Initial MOSI mismatch. Expected %b, got %b",
                   expected_osr[0], MOSI);
        end

        for (i = 0; i < 8; i++) begin
            // Before shift, MOSI should be current OSR[0]
            if (MOSI !== expected_osr[0]) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_output: MOSI mismatch before shift %0d. Expected %b (OSR[0]), got %b",
                       i, expected_osr[0], MOSI);
            end
            wait_sck_rise();
            expected_osr = shift_expected_osr(expected_osr, 1'b1, MISO);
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
        integer i;
        $display("Running test_mosi_msb_output...");
        apply_reset();
        configure(1'b0, 2'b00, 3'd0); // MSB-first
        load_data({1'b0, 8'b11001100});
        wait_ss_low();

        expected_osr = 8'b11001100;

        // Check MOSI before first shift (should be OSR[7] = 1)
        if (MOSI !== expected_osr[7]) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_output: Initial MOSI mismatch. Expected %b, got %b",
                   expected_osr[7], MOSI);
        end

        for (i = 0; i < 8; i++) begin
            if (MOSI !== expected_osr[7]) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_output: MOSI mismatch before shift %0d. Expected %b (OSR[7]), got %b",
                       i, expected_osr[7], MOSI);
            end
            wait_sck_rise();
            expected_osr = shift_expected_osr(expected_osr, 1'b0, MISO);
        end

        wait_ss_high();
        $display("PASS: test_mosi_msb_output");
    endtask

    // ============================================================
    // Test: mosi_lsb_zero
    // Description: Verify MOSI is driven to 0 when OSR LSB is 0 (LSB-first).
    // ============================================================
    task test_mosi_lsb_zero();
        integer i;
        $display("Running test_mosi_lsb_zero...");
        apply_reset();
        configure(1'b1, 2'b00, 3'd0); // LSB-first
        // Load data with LSB=0: 8'b11111110
        load_data({1'b0, 8'b11111110});
        wait_ss_low();

        expected_osr = 8'b11111110;

        // MOSI should be 0 initially (OSR[0] = 0)
        if (MOSI !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_zero: Initial MOSI should be 0, got %b", MOSI);
        end

        // After first shift, OSR becomes 0_1111111, MOSI should be new LSB = 1
        wait_sck_rise();
        expected_osr = shift_expected_osr(expected_osr, 1'b1, MISO);
        if (MOSI !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_zero: MOSI after shift 1 should be 1, got %b", MOSI);
        end

        // Continue shifting, eventually all bits become 0
        for (i = 1; i < 8; i++) begin
            wait_sck_rise();
            expected_osr = shift_expected_osr(expected_osr, 1'b1, MISO);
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
        integer i;
        $display("Running test_mosi_msb_zero...");
        apply_reset();
        configure(1'b0, 2'b00, 3'd0); // MSB-first
        // Load data with MSB=0: 8'b01111111
        load_data({1'b0, 8'b01111111});
        wait_ss_low();

        expected_osr = 8'b01111111;

        // MOSI should be 0 initially (OSR[7] = 0)
        if (MOSI !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_zero: Initial MOSI should be 0, got %b", MOSI);
        end

        // After first shift, OSR becomes 11111110, MOSI should be new MSB = 1
        wait_sck_rise();
        expected_osr = shift_expected_osr(expected_osr, 1'b0, MISO);
        if (MOSI !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_zero: MOSI after shift 1 should be 1, got %b", MOSI);
        end

        // Continue shifting
        for (i = 1; i < 8; i++) begin
            wait_sck_rise();
            expected_osr = shift_expected_osr(expected_osr, 1'b0, MISO);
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
    // When SS is high, MOSI should be 0.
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

        // Start a transaction to get SS low, then wait for it to finish
        load_data({1'b0, 8'b10101010});
        wait_ss_low();
        wait_ss_high();

        // After transaction, SS is high again, MOSI should be 0
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_ss_high: SS should be high after transaction, got %b", SS);
        end
        if (MOSI !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_ss_high: MOSI should be 0 when SS is high after transaction, got %b", MOSI);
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
