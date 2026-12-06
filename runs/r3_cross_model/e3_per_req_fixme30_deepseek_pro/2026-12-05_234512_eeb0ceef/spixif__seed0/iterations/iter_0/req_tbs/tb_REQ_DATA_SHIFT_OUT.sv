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
    always #5 Clk = ~Clk;

    // Internal DUT signal probes (for verification only)
    // We need to observe OSR, Dir, CE_OSR, BitCnt, etc.
    // Since we cannot access internal signals directly in a standalone testbench,
    // we will infer the shift behavior from MOSI and SS/SCK timing.
    // The specification defines:
    //   - OSR shifts on CE_OSR events
    //   - MOSI is driven from the appropriate bit of OSR while SS is low
    //   - LSB-first: OSR shifts right, MOSI = OSR[0]
    //   - MSB-first: OSR shifts left, MOSI = OSR[7]

    // We will:
    // 1. Configure the DUT for a known mode and rate.
    // 2. Load a known TD value.
    // 3. Wait for SS to assert (low).
    // 4. Capture MOSI on each SCK edge (depending on mode) and verify the bit sequence.
    // 5. Check that the sequence matches LSB-first or MSB-first ordering.

    // Helper: wait for SS to go low (transaction start)
    task automatic wait_ss_low();
        integer timeout;
        timeout = 0;
        while (SS !== 1'b0 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (SS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] SS did not assert low within timeout");
        end
    endtask

    // Helper: wait for SS to go high (transaction end)
    task automatic wait_ss_high();
        integer timeout;
        timeout = 0;
        while (SS !== 1'b1 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] SS did not deassert high within timeout");
        end
    endtask

    // Helper: wait for a specific number of positive edges of Clk
    task automatic wait_clk_cycles(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Rst   = 1'b1;
        Clk   = 1'b0;
        LSB   = 1'b0;
        Mode  = 2'b00;  // Mode 0: CPOL=0, CPHA=0
        Rate  = 3'b000; // Fastest rate (divider = 1? depends on implementation)
        DAV   = 1'b0;
        TD    = 9'd0;
        MISO  = 1'b0;

        // Apply reset
        wait_clk_cycles(5);
        Rst = 1'b0;
        wait_clk_cycles(5);

        // Test scenarios
        test_lsb_first_shift();
        test_msb_first_shift();
        test_mosi_lsb_output();
        test_mosi_msb_output();
        test_mosi_lsb_zero();
        test_mosi_msb_zero();

        $display("PASS: [REQ_DATA_SHIFT_OUT]");
        $finish;
    end

    // ------------------------------------------------------------
    // Scenario: lsb_first_shift
    // Verify that with LSB=1, the MOSI outputs bits from LSB to MSB
    // ------------------------------------------------------------
    task automatic test_lsb_first_shift();
        reg [7:0] expected_data;
        reg [7:0] captured_data;
        integer   bit_idx;
        reg       sck_prev;
        reg       sck_sample_edge;
        reg       sample_now;

        $display("Running test_lsb_first_shift...");

        // Configure LSB-first
        LSB  = 1'b1;
        Mode = 2'b00; // CPOL=0, CPHA=0: data sampled on SCK rising edge, shifted on falling?
        // For CPOL=0, CPHA=0: SCK idles low, data is captured on rising edge, shifted on falling edge.
        // MOSI should be valid before SCK rising edge.
        // We'll sample MOSI on SCK rising edge.

        // Load data: 0xA5 (10100101 binary)
        expected_data = 8'hA5;
        TD = {1'b0, expected_data}; // TD[8] = 0 (write)
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        // Wait for SS to go low
        wait_ss_low();

        // Capture 8 bits from MOSI on SCK rising edges
        captured_data = 8'd0;
        sck_prev = SCK;
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            // Wait for SCK rising edge
            sample_now = 1'b0;
            while (!sample_now) begin
                @(posedge Clk);
                if (sck_prev === 1'b0 && SCK === 1'b1) begin
                    sample_now = 1'b1;
                end
                sck_prev = SCK;
            end
            // Sample MOSI
            captured_data[bit_idx] = MOSI;
        end

        // Wait for SS to go high
        wait_ss_high();

        // Verify captured data matches expected LSB-first order
        // LSB-first: first bit out is expected_data[0], last is expected_data[7]
        if (captured_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] lsb_first_shift: captured=0x%h, expected=0x%h",
                   captured_data, expected_data);
        end

        $display("  lsb_first_shift passed.");
    endtask

    // ------------------------------------------------------------
    // Scenario: msb_first_shift
    // Verify that with LSB=0, the MOSI outputs bits from MSB to LSB
    // ------------------------------------------------------------
    task automatic test_msb_first_shift();
        reg [7:0] expected_data;
        reg [7:0] captured_data;
        integer   bit_idx;
        reg       sck_prev;
        reg       sample_now;

        $display("Running test_msb_first_shift...");

        // Configure MSB-first
        LSB  = 1'b0;
        Mode = 2'b00;

        // Load data: 0xC3 (11000011 binary)
        expected_data = 8'hC3;
        TD = {1'b0, expected_data};
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        wait_ss_low();

        captured_data = 8'd0;
        sck_prev = SCK;
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            sample_now = 1'b0;
            while (!sample_now) begin
                @(posedge Clk);
                if (sck_prev === 1'b0 && SCK === 1'b1) begin
                    sample_now = 1'b1;
                end
                sck_prev = SCK;
            end
            // MSB-first: first bit is expected_data[7], last is expected_data[0]
            captured_data[7 - bit_idx] = MOSI;
        end

        wait_ss_high();

        if (captured_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] msb_first_shift: captured=0x%h, expected=0x%h",
                   captured_data, expected_data);
        end

        $display("  msb_first_shift passed.");
    endtask

    // ------------------------------------------------------------
    // Scenario: mosi_lsb_output
    // Verify MOSI reflects OSR[0] during LSB-first shift while SS is low
    // We check that MOSI changes only on SCK edges and matches expected bit
    // ------------------------------------------------------------
    task automatic test_mosi_lsb_output();
        reg [7:0] expected_data;
        reg [7:0] captured_data;
        integer   bit_idx;
        reg       sck_prev;
        reg       sample_now;
        reg       prev_mosi;
        reg       mosi_changed;

        $display("Running test_mosi_lsb_output...");

        LSB  = 1'b1;
        Mode = 2'b00;

        expected_data = 8'h55; // 01010101
        TD = {1'b0, expected_data};
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        wait_ss_low();

        // Before first SCK edge, MOSI should already present the first bit (LSB)
        // Wait a few cycles for SS to settle
        wait_clk_cycles(2);
        // Check MOSI is expected_data[0] while SS is low and before first SCK edge
        if (MOSI !== expected_data[0]) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_output: initial MOSI=%b, expected=%b",
                   MOSI, expected_data[0]);
        end

        captured_data = 8'd0;
        sck_prev = SCK;
        prev_mosi = MOSI;
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            sample_now = 1'b0;
            while (!sample_now) begin
                @(posedge Clk);
                if (sck_prev === 1'b0 && SCK === 1'b1) begin
                    sample_now = 1'b1;
                end
                sck_prev = SCK;
            end
            captured_data[bit_idx] = MOSI;
            // Check MOSI changed from previous bit (except possibly if bits are same)
            // We just verify the value is correct
            if (MOSI !== expected_data[bit_idx]) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_output: bit %0d MOSI=%b, expected=%b",
                       bit_idx, MOSI, expected_data[bit_idx]);
            end
            prev_mosi = MOSI;
        end

        wait_ss_high();

        if (captured_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_output: captured=0x%h, expected=0x%h",
                   captured_data, expected_data);
        end

        $display("  mosi_lsb_output passed.");
    endtask

    // ------------------------------------------------------------
    // Scenario: mosi_msb_output
    // Verify MOSI reflects OSR[7] during MSB-first shift while SS is low
    // ------------------------------------------------------------
    task automatic test_mosi_msb_output();
        reg [7:0] expected_data;
        reg [7:0] captured_data;
        integer   bit_idx;
        reg       sck_prev;
        reg       sample_now;

        $display("Running test_mosi_msb_output...");

        LSB  = 1'b0;
        Mode = 2'b00;

        expected_data = 8'hAA; // 10101010
        TD = {1'b0, expected_data};
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        wait_ss_low();

        wait_clk_cycles(2);
        // Check MOSI is expected_data[7] (MSB) initially
        if (MOSI !== expected_data[7]) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_output: initial MOSI=%b, expected=%b",
                   MOSI, expected_data[7]);
        end

        captured_data = 8'd0;
        sck_prev = SCK;
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            sample_now = 1'b0;
            while (!sample_now) begin
                @(posedge Clk);
                if (sck_prev === 1'b0 && SCK === 1'b1) begin
                    sample_now = 1'b1;
                end
                sck_prev = SCK;
            end
            captured_data[7 - bit_idx] = MOSI;
            if (MOSI !== expected_data[7 - bit_idx]) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_output: bit %0d MOSI=%b, expected=%b",
                       bit_idx, MOSI, expected_data[7 - bit_idx]);
            end
        end

        wait_ss_high();

        if (captured_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_output: captured=0x%h, expected=0x%h",
                   captured_data, expected_data);
        end

        $display("  mosi_msb_output passed.");
    endtask

    // ------------------------------------------------------------
    // Scenario: mosi_lsb_zero
    // Verify LSB-first shift with all-zero data
    // ------------------------------------------------------------
    task automatic test_mosi_lsb_zero();
        reg [7:0] expected_data;
        reg [7:0] captured_data;
        integer   bit_idx;
        reg       sck_prev;
        reg       sample_now;

        $display("Running test_mosi_lsb_zero...");

        LSB  = 1'b1;
        Mode = 2'b00;

        expected_data = 8'h00;
        TD = {1'b0, expected_data};
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        wait_ss_low();

        captured_data = 8'd0;
        sck_prev = SCK;
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            sample_now = 1'b0;
            while (!sample_now) begin
                @(posedge Clk);
                if (sck_prev === 1'b0 && SCK === 1'b1) begin
                    sample_now = 1'b1;
                end
                sck_prev = SCK;
            end
            captured_data[bit_idx] = MOSI;
            if (MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_zero: bit %0d MOSI=%b, expected 0",
                       bit_idx, MOSI);
            end
        end

        wait_ss_high();

        if (captured_data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_zero: captured=0x%h, expected=0x00",
                   captured_data);
        end

        $display("  mosi_lsb_zero passed.");
    endtask

    // ------------------------------------------------------------
    // Scenario: mosi_msb_zero
    // Verify MSB-first shift with all-zero data
    // ------------------------------------------------------------
    task automatic test_mosi_msb_zero();
        reg [7:0] expected_data;
        reg [7:0] captured_data;
        integer   bit_idx;
        reg       sck_prev;
        reg       sample_now;

        $display("Running test_mosi_msb_zero...");

        LSB  = 1'b0;
        Mode = 2'b00;

        expected_data = 8'h00;
        TD = {1'b0, expected_data};
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        wait_ss_low();

        captured_data = 8'd0;
        sck_prev = SCK;
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            sample_now = 1'b0;
            while (!sample_now) begin
                @(posedge Clk);
                if (sck_prev === 1'b0 && SCK === 1'b1) begin
                    sample_now = 1'b1;
                end
                sck_prev = SCK;
            end
            captured_data[7 - bit_idx] = MOSI;
            if (MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_zero: bit %0d MOSI=%b, expected 0",
                       bit_idx, MOSI);
            end
        end

        wait_ss_high();

        if (captured_data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_zero: captured=0x%h, expected=0x00",
                   captured_data);
        end

        $display("  mosi_msb_zero passed.");
    endtask

endmodule
