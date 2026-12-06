// Testbench for REQ_07: Shift register behavior during busy state
// Covers MSB/LSB first with MISO=0 and MISO=1 scenarios
`timescale 1ns / 1ps

module tb_REQ_07;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;
    localparam state_idle = 1'b0;
    localparam state_busy = 1'b1;

    // Testbench signals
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
    logic [WORD_LEN-1:0] data_drive;
    logic data_oe;
    assign data = data_oe ? data_drive : {WORD_LEN{1'bz}};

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

    // Clock generation: 100MHz (10ns period)
    always #5 clk = ~clk;

    // Track charreceived toggles
    logic prev_charreceived;
    logic charreceived_toggled;

    // Expected shift register tracking
    logic [WORD_LEN-1:0] expected_shift_out;
    logic [WORD_LEN-1:0] expected_shift_in;
    logic [WORD_LEN-1:0] captured_output;

    // Task: Apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_oe <= 1'b0;
        miso <= 1'b0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        res_senderr <= 1'b0;
        @(posedge clk);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
        @(posedge clk);
    endtask

    // Task: Write data to DUT buffer
    task automatic write_data(input logic [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
        end
        // Drive data and assert wr
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task: Wait for transaction to complete (charreceived toggles)
    task automatic wait_for_transaction();
        prev_charreceived <= charreceived;
        charreceived_toggled <= 1'b0;
        // Wait up to 10000 cycles for charreceived to toggle
        for (int i = 0; i < 10000; i++) begin
            @(posedge clk);
            if (charreceived !== prev_charreceived) begin
                charreceived_toggled <= 1'b1;
                break;
            end
        end
        if (charreceived_toggled !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_07] Transaction did not complete (charreceived did not toggle)");
        end
    endtask

    // Task: Read received data from DUT
    task automatic read_data(output logic [WORD_LEN-1:0] value);
        rd <= 1'b1;
        @(posedge clk);
        value = data;
        rd <= 1'b0;
        @(posedge clk);
    endtask

    // Task: Run a complete SPI transaction and verify shift behavior
    task automatic test_shift_scenario(
        input string scenario_name,
        input logic lsb_first,
        input logic [1:0] spi_mode,
        input logic [WORD_LEN-1:0] tx_data,
        input logic miso_sequence_bit  // 0 or 1 for all bits
    );
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] expected_rx;
        integer bit_idx;

        $display("Running scenario: %s", scenario_name);

        // Configure DUT
        lsbfirst <= lsb_first;
        mode <= spi_mode;
        prescaller <= 3'd0;  // Fastest clock for simulation speed

        // Set MISO to constant value for this test
        miso <= miso_sequence_bit;

        // Calculate expected received data
        expected_rx = {WORD_LEN{miso_sequence_bit}};

        // Write transmit data
        write_data(tx_data);

        // Wait for transaction to complete
        wait_for_transaction();

        // Read received data
        read_data(rx_data);

        // Verify received data matches expected (all bits from MISO)
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: [REQ_07] %s: Received data 0x%02h does not match expected 0x%02h",
                   scenario_name, rx_data, expected_rx);
        end

        $display("  PASS: %s - Received data 0x%02h matches expected 0x%02h",
                 scenario_name, rx_data, expected_rx);
    endtask

    // Task: Verify MOSI bit sequence during transmission
    task automatic test_mosi_sequence(
        input string scenario_name,
        input logic lsb_first,
        input logic [1:0] spi_mode,
        input logic [WORD_LEN-1:0] tx_data,
        input logic miso_value
    );
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] expected_rx;
        logic [WORD_LEN-1:0] captured_mosi_bits;
        integer bit_count;
        logic prev_sck;
        logic sck_edge;
        logic cpol, cpha;
        logic sample_edge_rise;  // 1 = sample on rising edge, 0 = falling edge

        $display("Running MOSI sequence check: %s", scenario_name);

        // Configure DUT
        lsbfirst <= lsb_first;
        mode <= spi_mode;
        prescaller <= 3'd0;
        miso <= miso_value;

        // Determine SPI mode parameters
        cpol = spi_mode[1];
        cpha = spi_mode[0];

        // For CPHA=0: data sampled on first edge after SS goes low
        // For CPHA=1: data sampled on second edge after SS goes low
        // CPOL determines edge polarity
        // Sample edge for MOSI shift-out:
        // CPHA=0: MOSI changes on leading edge (opposite of sample edge)
        // CPHA=1: MOSI changes on trailing edge
        // We'll capture MOSI on the edge where it should be stable (sample edge)

        if (cpha == 1'b0) begin
            // Sample on first edge after SS low
            // If CPOL=0: first edge is falling (SCK goes 0->1->0, sample on rising)
            // If CPOL=1: first edge is rising (SCK goes 1->0->1, sample on falling)
            sample_edge_rise = (cpol == 1'b0) ? 1'b1 : 1'b0;
        end else begin
            // Sample on second edge after SS low
            // If CPOL=0: second edge is falling
            // If CPOL=1: second edge is rising
            sample_edge_rise = (cpol == 1'b0) ? 1'b0 : 1'b1;
        end

        expected_rx = {WORD_LEN{miso_value}};

        // Write data
        write_data(tx_data);

        // Wait for SS to go low (transaction start)
        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        // Now capture MOSI bits on sample edges
        captured_mosi_bits = '0;
        bit_count = 0;
        prev_sck = sck;

        while (bit_count < WORD_LEN) begin
            @(posedge clk);
            // Detect sample edge
            if (sample_edge_rise) begin
                sck_edge = (prev_sck == 1'b0 && sck == 1'b1);
            end else begin
                sck_edge = (prev_sck == 1'b1 && sck == 1'b0);
            end

            if (sck_edge) begin
                if (lsb_first) begin
                    captured_mosi_bits[bit_count] = mosi;
                end else begin
                    captured_mosi_bits[WORD_LEN-1-bit_count] = mosi;
                end
                bit_count++;
            end

            prev_sck = sck;
        end

        // Wait for transaction to complete
        wait_for_transaction();

        // Read received data
        read_data(rx_data);

        // Verify received data
        if (rx_data !== expected_rx) begin
            $fatal(1, "FAIL: [REQ_07] %s: Received data 0x%02h does not match expected 0x%02h",
                   scenario_name, rx_data, expected_rx);
        end

        // Verify MOSI sequence matches transmitted data
        if (captured_mosi_bits !== tx_data) begin
            $fatal(1, "FAIL: [REQ_07] %s: MOSI bit sequence 0x%02h does not match transmitted data 0x%02h",
                   scenario_name, captured_mosi_bits, tx_data);
        end

        $display("  PASS: %s - MOSI sequence 0x%02h matches TX data 0x%02h, RX data 0x%02h",
                 scenario_name, captured_mosi_bits, tx_data, rx_data);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        miso = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        res_senderr = 1'b0;
        prev_charreceived = 1'b0;
        charreceived_toggled = 1'b0;

        // Apply reset
        apply_reset();

        $display("============================================");
        $display("Starting REQ_07 tests: Shift register behavior");
        $display("============================================");

        // Test scenarios:
        // msb_shift_miso_0: MSB first, MISO=0
        // msb_shift_miso_1: MSB first, MISO=1
        // lsb_shift_miso_0: LSB first, MISO=0
        // lsb_shift_miso_1: LSB first, MISO=1

        // Test with various data patterns and SPI modes
        // Mode 0: CPOL=0, CPHA=0
        test_shift_scenario("msb_shift_miso_0_mode0", 1'b0, 2'b00, 8'hA5, 1'b0);
        test_shift_scenario("msb_shift_miso_1_mode0", 1'b0, 2'b00, 8'h5A, 1'b1);
        test_shift_scenario("lsb_shift_miso_0_mode0", 1'b1, 2'b00, 8'hA5, 1'b0);
        test_shift_scenario("lsb_shift_miso_1_mode0", 1'b1, 2'b00, 8'h5A, 1'b1);

        // Mode 1: CPOL=0, CPHA=1
        test_shift_scenario("msb_shift_miso_0_mode1", 1'b0, 2'b01, 8'h3C, 1'b0);
        test_shift_scenario("msb_shift_miso_1_mode1", 1'b0, 2'b01, 8'hC3, 1'b1);
        test_shift_scenario("lsb_shift_miso_0_mode1", 1'b1, 2'b01, 8'h3C, 1'b0);
        test_shift_scenario("lsb_shift_miso_1_mode1", 1'b1, 2'b01, 8'hC3, 1'b1);

        // Mode 2: CPOL=1, CPHA=0
        test_shift_scenario("msb_shift_miso_0_mode2", 1'b0, 2'b10, 8'h0F, 1'b0);
        test_shift_scenario("msb_shift_miso_1_mode2", 1'b0, 2'b10, 8'hF0, 1'b1);
        test_shift_scenario("lsb_shift_miso_0_mode2", 1'b1, 2'b10, 8'h0F, 1'b0);
        test_shift_scenario("lsb_shift_miso_1_mode2", 1'b1, 2'b10, 8'hF0, 1'b1);

        // Mode 3: CPOL=1, CPHA=1
        test_shift_scenario("msb_shift_miso_0_mode3", 1'b0, 2'b11, 8'h55, 1'b0);
        test_shift_scenario("msb_shift_miso_1_mode3", 1'b0, 2'b11, 8'hAA, 1'b1);
        test_shift_scenario("lsb_shift_miso_0_mode3", 1'b1, 2'b11, 8'h55, 1'b0);
        test_shift_scenario("lsb_shift_miso_1_mode3", 1'b1, 2'b11, 8'hAA, 1'b1);

        // Additional MOSI sequence verification for key scenarios
        test_mosi_sequence("mosi_seq_msb_mode0", 1'b0, 2'b00, 8'hA5, 1'b0);
        test_mosi_sequence("mosi_seq_lsb_mode0", 1'b1, 2'b00, 8'hA5, 1'b0);
        test_mosi_sequence("mosi_seq_msb_mode3", 1'b0, 2'b11, 8'h5A, 1'b1);
        test_mosi_sequence("mosi_seq_lsb_mode3", 1'b1, 2'b11, 8'h5A, 1'b1);

        // Test with all-zeros and all-ones data
        test_shift_scenario("msb_shift_miso_0_allzero", 1'b0, 2'b00, 8'h00, 1'b0);
        test_shift_scenario("msb_shift_miso_1_allones", 1'b0, 2'b00, 8'hFF, 1'b1);
        test_shift_scenario("lsb_shift_miso_0_allzero", 1'b1, 2'b00, 8'h00, 1'b0);
        test_shift_scenario("lsb_shift_miso_1_allones", 1'b1, 2'b00, 8'hFF, 1'b1);

        // Test with alternating bit pattern
        test_shift_scenario("msb_shift_miso_0_alt", 1'b0, 2'b00, 8'hAA, 1'b0);
        test_shift_scenario("lsb_shift_miso_1_alt", 1'b1, 2'b00, 8'h55, 1'b1);

        $display("============================================");
        $display("PASS: [REQ_07]");
        $display("============================================");
        $finish;
    end

endmodule
