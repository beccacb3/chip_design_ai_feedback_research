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

    // Test control variables
    integer test_cycle;
    integer i;
    integer bit_idx;
    reg [8:0] expected_OSR;
    reg [8:0] tx_data;
    reg [7:0] expected_bits;
    reg [255:0] msg;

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
    task configure_spi;
        input lsb_val;
        input [1:0] mode_val;
        input [2:0] rate_val;
    begin
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        repeat(5) @(posedge Clk);
    end
    endtask

    // Task: Load transmit data and wait for SS assertion
    task load_data;
        input [8:0] data;
    begin
        @(posedge Clk);
        DAV <= 1'b1;
        TD  <= data;
        @(posedge Clk);
        DAV <= 1'b0;
        wait(SS == 1'b0);
    end
    endtask

    // Task: Wait for a positive SCK edge (sampling edge for MOSI in Mode 0)
    task wait_sck_posedge;
    begin
        @(posedge SCK);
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
    task check_mosi;
        input expected_val;
        input [255:0] context;
    begin
        if (MOSI !== expected_val) begin
            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] %s: MOSI = %b, expected = %b", context, MOSI, expected_val);
        end
    end
    endtask

    // =========================================================================
    // Test: lsb_first_shift
    // Verifies OSR shifts right (LSB-first) by tracking expected OSR state
    // and checking MOSI output on each SCK edge.
    // =========================================================================
    task test_lsb_first_shift;
    begin
        $display("Running test: lsb_first_shift");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000);

        tx_data = 9'b1_1010_0110;
        load_data(tx_data);

        // After load, OSR should contain tx_data
        // MOSI should be driven from OSR[0] for LSB-first
        expected_OSR = tx_data;
        check_mosi(expected_OSR[0], "lsb_first_shift: before first shift");

        // Shift out 8 bits
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            wait_sck_posedge();
            // LSB-first: shift right, MSB fills with 0
            expected_OSR = {1'b0, expected_OSR[8:1]};
            msg = "lsb_first_shift: after shift";
            check_mosi(expected_OSR[0], msg);
        end

        wait_transaction_done();
        $display("PASS: lsb_first_shift");
    end
    endtask

    // =========================================================================
    // Test: msb_first_shift
    // Verifies OSR shifts left (MSB-first) by tracking expected OSR state
    // and checking MOSI output on each SCK edge.
    // =========================================================================
    task test_msb_first_shift;
    begin
        $display("Running test: msb_first_shift");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000);

        tx_data = 9'b1_0101_1001;
        load_data(tx_data);

        // After load, OSR should contain tx_data
        // MOSI should be driven from OSR[8] for MSB-first
        expected_OSR = tx_data;
        check_mosi(expected_OSR[8], "msb_first_shift: before first shift");

        // Shift out 8 bits
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            wait_sck_posedge();
            // MSB-first: shift left, LSB fills with 0
            expected_OSR = {expected_OSR[7:0], 1'b0};
            msg = "msb_first_shift: after shift";
            check_mosi(expected_OSR[8], msg);
        end

        wait_transaction_done();
        $display("PASS: msb_first_shift");
    end
    endtask

    // =========================================================================
    // Test: mosi_lsb_output
    // Verifies the complete bit sequence on MOSI matches LSB-first order.
    // =========================================================================
    task test_mosi_lsb_output;
    begin
        $display("Running test: mosi_lsb_output");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000);

        tx_data = 9'b0_1001_0110;
        expected_bits = tx_data[7:0];

        load_data(tx_data);

        // Check first bit (LSB) before first SCK edge
        check_mosi(expected_bits[0], "mosi_lsb_output: bit 0");

        for (bit_idx = 0; bit_idx < 7; bit_idx = bit_idx + 1) begin
            wait_sck_posedge();
            check_mosi(expected_bits[bit_idx + 1], "mosi_lsb_output: next bit");
        end

        wait_transaction_done();
        $display("PASS: mosi_lsb_output");
    end
    endtask

    // =========================================================================
    // Test: mosi_msb_output
    // Verifies the complete bit sequence on MOSI matches MSB-first order.
    // =========================================================================
    task test_mosi_msb_output;
    begin
        $display("Running test: mosi_msb_output");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000);

        tx_data = 9'b1_1010_0101;

        load_data(tx_data);

        // Check first bit (MSB of data byte, which is TD[7]) before first SCK edge
        // Note: TD[8] is the R/W bit, TD[7:0] is the data byte
        // For MSB-first, MOSI outputs TD[8] first, then TD[7] down to TD[0]
        check_mosi(tx_data[8], "mosi_msb_output: bit 0 (TD[8])");

        for (bit_idx = 0; bit_idx < 7; bit_idx = bit_idx + 1) begin
            wait_sck_posedge();
            check_mosi(tx_data[7 - bit_idx], "mosi_msb_output: next bit");
        end

        wait_transaction_done();
        $display("PASS: mosi_msb_output");
    end
    endtask

    // =========================================================================
    // Test: mosi_lsb_zero
    // Verifies that a zero LSB is correctly output first.
    // =========================================================================
    task test_mosi_lsb_zero;
    begin
        $display("Running test: mosi_lsb_zero");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000);

        tx_data = 9'b0_1111_1110;
        load_data(tx_data);

        // LSB is 0, should appear on MOSI first
        check_mosi(1'b0, "mosi_lsb_zero: first bit (LSB=0)");
        wait_sck_posedge();

        // Next bit should be 1
        check_mosi(1'b1, "mosi_lsb_zero: second bit");

        wait_transaction_done();
        $display("PASS: mosi_lsb_zero");
    end
    endtask

    // =========================================================================
    // Test: mosi_msb_zero
    // Verifies that a zero MSB (TD[8]) is correctly output first.
    // =========================================================================
    task test_mosi_msb_zero;
    begin
        $display("Running test: mosi_msb_zero");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000);

        tx_data = 9'b0_1010_1010;
        load_data(tx_data);

        // MSB (TD[8]) is 0, should appear on MOSI first
        check_mosi(1'b0, "mosi_msb_zero: first bit (TD[8]=0)");
        wait_sck_posedge();

        // Next bit should be TD[7] = 1
        check_mosi(1'b1, "mosi_msb_zero: second bit (TD[7]=1)");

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
