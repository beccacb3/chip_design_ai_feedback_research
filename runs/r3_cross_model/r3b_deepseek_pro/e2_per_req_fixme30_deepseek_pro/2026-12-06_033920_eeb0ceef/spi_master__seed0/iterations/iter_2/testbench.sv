`timescale 1ns/1ps

// ===== Requirement Group: REQ_07 =====
module tb_REQ_07;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT signals
    logic clk;
    logic rst;
    wire [WORD_LEN-1:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;

    // Bidirectional data bus
    logic [WORD_LEN-1:0] data_drv;
    logic data_oe;
    assign data = data_oe ? data_drv : {WORD_LEN{1'bz}};

    // DUT instantiation
    spi_master #(
        .WORD_LEN(WORD_LEN),
        .PRESCALLER_SIZE(PRESCALLER_SIZE)
    ) dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );

    // Clock generation
    localparam CLK_PERIOD = 10;
    initial clk = 0;
    always #(CLK_PERIOD/2) clk = ~clk;

    // SPI mode parameters
    localparam MODE_0 = 2'b00; // CPOL=0, CPHA=0
    localparam MODE_1 = 2'b01; // CPOL=0, CPHA=1
    localparam MODE_2 = 2'b10; // CPOL=1, CPHA=0
    localparam MODE_3 = 2'b11; // CPOL=1, CPHA=1

    // Timeout counter for wait loops
    localparam int TIMEOUT_CYCLES = 100000;

    // Helper: wait for N clock cycles
    task automatic wait_clks(int n);
        repeat (n) @(posedge clk);
    endtask

    // Helper: reset DUT
    task automatic do_reset();
        rst <= 1;
        wr <= 0;
        rd <= 0;
        data_drv <= 0;
        data_oe <= 0;
        prescaller <= 3'd0;
        lsbfirst <= 0;
        mode <= MODE_0;
        miso <= 0;
        res_senderr <= 0;
        wait_clks(5);
        rst <= 0;
        wait_clks(2);
    endtask

    // Helper: write data to DUT buffer with timeout
    task automatic write_data(logic [WORD_LEN-1:0] val);
        int timeout;
        timeout = 0;
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] write_data timeout waiting for buffempty"); end
            end
        end
        data_drv <= val;
        data_oe <= 1;
        wr <= 1;
        @(posedge clk);
        wr <= 0;
        data_oe <= 0;
        @(posedge clk);
    endtask

    // Helper: read data from DUT buffer
    task automatic read_data(output logic [WORD_LEN-1:0] val);
        rd <= 1;
        @(posedge clk);
        val = data;
        rd <= 0;
        @(posedge clk);
    endtask

    // Helper: wait for charreceived to toggle with timeout
    task automatic wait_charreceived();
        int timeout;
        logic prev;
        prev = charreceived;
        timeout = 0;
        // Wait for charreceived to change
        while (charreceived === prev) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] wait_charreceived timeout"); end
            end
        end
    endtask

    // Helper: wait for ss to go low with timeout
    task automatic wait_ss_low();
        int timeout;
        timeout = 0;
        while (ss !== 1'b0) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] wait_ss_low timeout"); end
            end
        end
    endtask

    // Helper: wait for ss to go high with timeout
    task automatic wait_ss_high();
        int timeout;
        timeout = 0;
        while (ss !== 1'b1) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] wait_ss_high timeout"); end
            end
        end
    endtask

    // Get SPI shift edge type: 1 = posedge, 0 = negedge
    // CPHA=0: shift on leading edge (first edge after SS goes low)
    // CPHA=1: shift on trailing edge (second edge after SS goes low)
    // CPOL=0: leading edge is posedge, trailing edge is negedge
    // CPOL=1: leading edge is negedge, trailing edge is posedge
    function automatic int get_shift_edge(logic [1:0] spi_mode);
        case (spi_mode)
            MODE_0: return 1; // CPOL=0, CPHA=0: shift on posedge (leading)
            MODE_1: return 0; // CPOL=0, CPHA=1: shift on negedge (trailing)
            MODE_2: return 0; // CPOL=1, CPHA=0: shift on negedge (leading)
            MODE_3: return 1; // CPOL=1, CPHA=1: shift on posedge (trailing)
            default: return 1;
        endcase
    endfunction

    // Get capture edge type: 1 = posedge, 0 = negedge
    function automatic int get_capture_edge(logic [1:0] spi_mode);
        return !get_shift_edge(spi_mode);
    endfunction

    // Get idle sck level
    function automatic logic get_idle_sck(logic [1:0] spi_mode);
        case (spi_mode)
            MODE_0: return 0;
            MODE_1: return 0;
            MODE_2: return 1;
            MODE_3: return 1;
            default: return 0;
        endcase
    endfunction

    // Wait for a specific sck edge with timeout
    task automatic wait_sck_edge(int edge_type);
        int timeout;
        timeout = 0;
        if (edge_type) begin
            while (sck !== 1'b1) begin
                @(posedge clk);
                timeout = timeout + 1;
                if (timeout > TIMEOUT_CYCLES) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] wait_sck_edge posedge timeout"); end
                end
            end
        end else begin
            while (sck !== 1'b0) begin
                @(posedge clk);
                timeout = timeout + 1;
                if (timeout > TIMEOUT_CYCLES) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] wait_sck_edge negedge timeout"); end
                end
            end
        end
    endtask

    // =============================================================
    // Test: msb_shift_miso_0 (MSB first, MISO=0, MODE_0)
    // =============================================================
    task automatic test_msb_shift_miso_0();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] expected_rx;
        logic [WORD_LEN-1:0] shift_reg_model;
        int i;
        int shift_edge;
        int capture_edge;

        $display("Running test_msb_shift_miso_0...");

        do_reset();

        // Configure: MSB first, MODE_0, prescaler=1 (reliable sck)
        lsbfirst <= 0;
        mode <= MODE_0;
        prescaller <= 3'd1;

        tx_data = 8'b10110010;
        miso <= 0; // MISO driven low

        shift_edge = get_shift_edge(MODE_0);
        capture_edge = get_capture_edge(MODE_0);

        // Write data to start transaction
        write_data(tx_data);

        // Wait for SS to go low (transaction start)
        wait_ss_low();

        // Wait one clk cycle to ensure sck has started
        @(posedge clk);

        // Model the shift register behavior
        shift_reg_model = tx_data;

        // For MSB first, bits are shifted out MSB first
        // At each shift edge, shift_reg_model shifts left by 1,
        // and MISO (0) is captured at capture edge into LSB
        for (i = 0; i < WORD_LEN; i++) begin
            // Wait for shift edge
            wait_sck_edge(shift_edge);

            // Check MOSI matches MSB of shift_reg_model
            if (mosi !== shift_reg_model[WORD_LEN-1]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] msb_shift_miso_0: MOSI bit %0d mismatch. Expected %b, got %b",
                       i, shift_reg_model[WORD_LEN-1], mosi); end
            end

            // Shift out MSB (left shift, LSB becomes 0 temporarily)
            shift_reg_model = {shift_reg_model[WORD_LEN-2:0], 1'b0};

            // Wait for capture edge
            wait_sck_edge(capture_edge);

            // Capture MISO=0 into LSB
            shift_reg_model[0] = 1'b0;
        end

        // Wait for charreceived
        wait_charreceived();

        // Read received data
        read_data(rx_data);

        expected_rx = 8'b00000000; // All zeros from MISO

        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] msb_shift_miso_0: Received data mismatch. Expected %b, got %b",
                   expected_rx, rx_data); end
        end

        $display("PASS: msb_shift_miso_0");
    endtask

    // =============================================================
    // Test: msb_shift_miso_1 (MSB first, MISO=1, MODE_1)
    // =============================================================
    task automatic test_msb_shift_miso_1();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] expected_rx;
        logic [WORD_LEN-1:0] shift_reg_model;
        int i;
        int shift_edge;
        int capture_edge;

        $display("Running test_msb_shift_miso_1...");

        do_reset();

        // Configure: MSB first, MODE_1, prescaler=1
        lsbfirst <= 0;
        mode <= MODE_1;
        prescaller <= 3'd1;

        tx_data = 8'b01001101;
        miso <= 1; // MISO driven high

        shift_edge = get_shift_edge(MODE_1);
        capture_edge = get_capture_edge(MODE_1);

        // Write data to start transaction
        write_data(tx_data);

        // Wait for SS to go low
        wait_ss_low();

        // For CPHA=1 modes, the first MOSI bit is driven on the first
        // capture edge (leading edge) BEFORE the first shift edge.
        // We must sample MOSI at the capture edge, then wait for shift edge.
        shift_reg_model = tx_data;

        for (i = 0; i < WORD_LEN; i++) begin
            // Wait for capture edge (MOSI is valid here for CPHA=1)
            wait_sck_edge(capture_edge);

            // Check MOSI matches the bit to be shifted out
            if (mosi !== shift_reg_model[WORD_LEN-1]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] msb_shift_miso_1: MOSI bit %0d mismatch. Expected %b, got %b",
                       i, shift_reg_model[WORD_LEN-1], mosi); end
            end

            // Wait for shift edge (data is actually shifted here)
            wait_sck_edge(shift_edge);

            // Shift out MSB (left shift, LSB becomes 0 temporarily)
            shift_reg_model = {shift_reg_model[WORD_LEN-2:0], 1'b0};

            // Capture MISO=1 into LSB
            shift_reg_model[0] = 1'b1;
        end

        wait_charreceived();
        read_data(rx_data);

        expected_rx = 8'b11111111; // All ones from MISO

        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] msb_shift_miso_1: Received data mismatch. Expected %b, got %b",
                   expected_rx, rx_data); end
        end

        $display("PASS: msb_shift_miso_1");
    endtask

    // =============================================================
    // Test: lsb_shift_miso_0 (LSB first, MISO=0, MODE_2)
    // ============================================================
    task automatic test_lsb_shift_miso_0();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] expected_rx;
        logic [WORD_LEN-1:0] shift_reg_model;
        int i;
        int shift_edge;
        int capture_edge;

        $display("Running test_lsb_shift_miso_0...");

        do_reset();

        // Configure: LSB first, MODE_2, prescaler=1
        lsbfirst <= 1;
        mode <= MODE_2;
        prescaller <= 3'd1;

        tx_data = 8'b11000110;
        miso <= 0; // MISO driven low

        shift_edge = get_shift_edge(MODE_2);
        capture_edge = get_capture_edge(MODE_2);

        write_data(tx_data);

        wait_ss_low();

        // Wait one clk cycle to ensure sck has started
        @(posedge clk);

        shift_reg_model = tx_data;

        // For LSB first, bits are shifted out LSB first
        // At each shift edge, shift_reg_model shifts right by 1,
        // and MISO (0) is captured at capture edge into MSB
        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(shift_edge);

            // Check MOSI matches LSB of shift_reg_model
            if (mosi !== shift_reg_model[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] lsb_shift_miso_0: MOSI bit %0d mismatch. Expected %b, got %b",
                       i, shift_reg_model[0], mosi); end
            end

            // Shift out LSB (right shift, MSB becomes 0 temporarily)
            shift_reg_model = {1'b0, shift_reg_model[WORD_LEN-1:1]};

            wait_sck_edge(capture_edge);

            // Capture MISO=0 into MSB
            shift_reg_model[WORD_LEN-1] = 1'b0;
        end

        wait_charreceived();
        read_data(rx_data);

        expected_rx = 8'b00000000;

        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] lsb_shift_miso_0: Received data mismatch. Expected %b, got %b",
                   expected_rx, rx_data); end
        end

        $display("PASS: lsb_shift_miso_0");
    endtask

    // =============================================================
    // Test: lsb_shift_miso_1 (LSB first, MISO=1, MODE_3)
    // ============================================================
    task automatic test_lsb_shift_miso_1();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] expected_rx;
        logic [WORD_LEN-1:0] shift_reg_model;
        int i;
        int shift_edge;
        int capture_edge;

        $display("Running test_lsb_shift_miso_1...");

        do_reset();

        // Configure: LSB first, MODE_3, prescaler=1
        lsbfirst <= 1;
        mode <= MODE_3;
        prescaller <= 3'd1;

        tx_data = 8'b00111001;
        miso <= 1; // MISO driven high

        shift_edge = get_shift_edge(MODE_3);
        capture_edge = get_capture_edge(MODE_3);

        write_data(tx_data);

        wait_ss_low();

        // For CPHA=1 modes (MODE_3), the first MOSI bit is driven on the first
        // capture edge (leading edge) BEFORE the first shift edge.
        shift_reg_model = tx_data;

        for (i = 0; i < WORD_LEN; i++) begin
            // Wait for capture edge (MOSI is valid here for CPHA=1)
            wait_sck_edge(capture_edge);

            // Check MOSI matches LSB of shift_reg_model
            if (mosi !== shift_reg_model[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] lsb_shift_miso_1: MOSI bit %0d mismatch. Expected %b, got %b",
                       i, shift_reg_model[0], mosi); end
            end

            // Wait for shift edge (data is actually shifted here)
            wait_sck_edge(shift_edge);

            // Shift out LSB (right shift, MSB becomes 0 temporarily)
            shift_reg_model = {1'b0, shift_reg_model[WORD_LEN-1:1]};

            // Capture MISO=1 into MSB
            shift_reg_model[WORD_LEN-1] = 1'b1;
        end

        wait_charreceived();
        read_data(rx_data);

        expected_rx = 8'b11111111;

        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] lsb_shift_miso_1: Received data mismatch. Expected %b, got %b",
                   expected_rx, rx_data); end
        end

        $display("PASS: lsb_shift_miso_1");
    endtask

    // =============================================================
    // Main test sequence
    // =============================================================
    initial begin
        $display("Starting tb_REQ_07 tests...");

        test_msb_shift_miso_0();
        test_msb_shift_miso_1();
        test_lsb_shift_miso_0();
        test_lsb_shift_miso_1();

        $display("PASS: [REQ_07]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_12 =====
module tb_REQ_12;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT interface signals
    logic clk;
    logic rst;
    wire [WORD_LEN-1:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;

    // Bidirectional data bus
    logic [WORD_LEN-1:0] data_drv;
    logic data_oe;
    assign data = data_oe ? data_drv : {WORD_LEN{1'bz}};

    // DUT instantiation
    spi_master #(
        .WORD_LEN(WORD_LEN),
        .PRESCALLER_SIZE(PRESCALLER_SIZE)
    ) dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task to drive data bus
    task drive_data(input logic [WORD_LEN-1:0] val);
        data_drv = val;
        data_oe = 1'b1;
    endtask

    task release_data;
        data_oe = 1'b0;
    endtask

    // Task to perform a write operation
    task do_write(input logic [WORD_LEN-1:0] val);
        @(negedge clk);
        drive_data(val);
        wr = 1'b1;
        @(negedge clk);
        wr = 1'b0;
        release_data();
    endtask

    // Task to wait until DUT is idle (SS high)
    task wait_idle;
        @(posedge clk);
        while (ss === 1'b0) begin
            @(posedge clk);
        end
        @(posedge clk);
    endtask

    // Task to reset DUT
    task do_reset;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        release_data();
        repeat(4) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);
    endtask

    // Task to sample MOSI at the correct SCK edge for a given SPI mode
    // Returns the sampled MOSI value
    task sample_mosi_at_capture_edge(
        input logic [1:0] spi_mode,
        output logic sampled_bit
    );
        // Mode 0 (CPOL=0, CPHA=0): data captured on rising edge
        // Mode 1 (CPOL=0, CPHA=1): data captured on falling edge
        // Mode 2 (CPOL=1, CPHA=0): data captured on falling edge
        // Mode 3 (CPOL=1, CPHA=1): data captured on rising edge
        case (spi_mode)
            2'b00: @(posedge sck);
            2'b01: @(negedge sck);
            2'b10: @(negedge sck);
            2'b11: @(posedge sck);
            default: @(posedge sck);
        endcase
        sampled_bit = mosi;
    endtask

    // Task to verify a complete byte transmission on MOSI
    task verify_mosi_byte(
        input logic [WORD_LEN-1:0] expected_data,
        input logic lsb_first,
        input logic [1:0] spi_mode
    );
        logic expected_bit;
        integer i;
        logic [WORD_LEN-1:0] bit_index;
        logic sampled;

        for (i = 0; i < WORD_LEN; i = i + 1) begin
            if (lsb_first)
                bit_index = i;
            else
                bit_index = (WORD_LEN - 1) - i;

            expected_bit = expected_data[bit_index];

            sample_mosi_at_capture_edge(spi_mode, sampled);

            if (sampled !== expected_bit) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI bit %0d expected %b, got %b (data=0x%02h, lsb_first=%b, mode=%b)",
                       i, expected_bit, sampled, expected_data, lsb_first, spi_mode); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        do_reset();

        // ------------------------------------------------------------
        // Test 1: Verify MOSI is high when SS is deasserted (high)
        // ------------------------------------------------------------
        $display("Test 1: Check MOSI high when SS is deasserted");
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] SS expected high after reset, got %b", ss); end
        end
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high when SS deasserted, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 2: Verify MOSI reflects internal signal when SS is asserted
        // Mode 0, MSB first, data 0xA5
        // ------------------------------------------------------------
        $display("Test 2: Check MOSI with Mode 0, MSB first, data 0xA5");
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b1;

        do_write(8'hA5);

        // Wait for SS to go low
        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        // Verify all 8 bits at correct capture edges
        verify_mosi_byte(8'hA5, 1'b0, 2'b00);

        wait_idle();

        // Verify MOSI returns high after SS deasserts
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] SS expected high after transaction, got %b", ss); end
        end
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after SS deasserted, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 3: All-zero data pattern
        // ------------------------------------------------------------
        $display("Test 3: Check MOSI with all-zero data (Mode 0, MSB first)");
        do_write(8'h00);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        verify_mosi_byte(8'h00, 1'b0, 2'b00);

        wait_idle();

        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after all-zero transaction, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 4: All-ones data pattern
        // ------------------------------------------------------------
        $display("Test 4: Check MOSI with all-ones data (Mode 0, MSB first)");
        do_write(8'hFF);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        verify_mosi_byte(8'hFF, 1'b0, 2'b00);

        wait_idle();

        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after all-ones transaction, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 5: LSB first mode (Mode 0)
        // ------------------------------------------------------------
        $display("Test 5: Check MOSI with LSB first, data 0xC3");
        lsbfirst = 1'b1;
        mode = 2'b00;
        // 0xC3 = 11000011, LSB first: 1,1,0,0,0,0,1,1
        do_write(8'hC3);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        verify_mosi_byte(8'hC3, 1'b1, 2'b00);

        wait_idle();

        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after LSB-first transaction, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 6: SPI Mode 1 (CPOL=0, CPHA=1), MSB first
        // ------------------------------------------------------------
        $display("Test 6: Check MOSI with Mode 1, MSB first, data 0x5A");
        lsbfirst = 1'b0;
        mode = 2'b01;
        do_write(8'h5A);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        verify_mosi_byte(8'h5A, 1'b0, 2'b01);

        wait_idle();

        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after Mode 1 transaction, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 7: SPI Mode 2 (CPOL=1, CPHA=0), MSB first
        // ------------------------------------------------------------
        $display("Test 7: Check MOSI with Mode 2, MSB first, data 0x3C");
        mode = 2'b10;
        do_write(8'h3C);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        verify_mosi_byte(8'h3C, 1'b0, 2'b10);

        wait_idle();

        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after Mode 2 transaction, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 8: SPI Mode 3 (CPOL=1, CPHA=1), MSB first
        // ------------------------------------------------------------
        $display("Test 8: Check MOSI with Mode 3, MSB first, data 0x99");
        mode = 2'b11;
        do_write(8'h99);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        verify_mosi_byte(8'h99, 1'b0, 2'b11);

        wait_idle();

        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after Mode 3 transaction, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 9: LSB first with Mode 3
        // ------------------------------------------------------------
        $display("Test 9: Check MOSI with Mode 3, LSB first, data 0x0F");
        lsbfirst = 1'b1;
        mode = 2'b11;
        do_write(8'h0F);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        verify_mosi_byte(8'h0F, 1'b1, 2'b11);

        wait_idle();

        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after Mode 3 LSB-first transaction, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 10: Verify MOSI stays high during idle between transactions
        // ------------------------------------------------------------
        $display("Test 10: Check MOSI stays high during idle between transactions");
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high during idle, got %b", mosi); end
        end

        // Do another transaction and verify MOSI returns high
        mode = 2'b00;
        lsbfirst = 1'b0;
        do_write(8'hAA);
        wait_idle();

        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after additional transaction, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 11: Verify MOSI high when SS deasserted after reset with different config
        // ------------------------------------------------------------
        $display("Test 11: Check MOSI high after reconfiguration");
        do_reset();
        mode = 2'b11;
        lsbfirst = 1'b1;
        prescaller = 3'd2;

        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] SS expected high after reconfig reset, got %b", ss); end
        end
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after reconfig reset, got %b", mosi); end
        end

        $display("PASS: [REQ_12]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module spi_master_combined_tb;
    tb_REQ_07 u_REQ_07();
    tb_REQ_12 u_REQ_12();

    initial begin
        wait (u_REQ_07.__req_done && u_REQ_12.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
