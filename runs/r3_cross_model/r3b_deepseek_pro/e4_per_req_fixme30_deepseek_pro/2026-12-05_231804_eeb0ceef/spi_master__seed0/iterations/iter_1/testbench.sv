`timescale 1ns/1ps

// ===== Requirement Group: REQ_04 =====
// Testbench for REQ_04: Prescaler demultiplexer mapping verification
// Tests prescaler values 0-7 mapping to terminal counts 1,3,7,15,31,63,127,255
// and verifies counter advances from 0 to terminal count before advancing SPI clock

module tb_REQ_04;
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

    // Expected terminal count mapping
    function automatic integer get_terminal_count(input [2:0] p);
        case (p)
            3'd0: get_terminal_count = 1;
            3'd1: get_terminal_count = 3;
            3'd2: get_terminal_count = 7;
            3'd3: get_terminal_count = 15;
            3'd4: get_terminal_count = 31;
            3'd5: get_terminal_count = 63;
            3'd6: get_terminal_count = 127;
            3'd7: get_terminal_count = 255;
            default: get_terminal_count = 1;
        endcase
    endfunction

    // Task to reset DUT
    task automatic reset_dut;
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_drive <= '0;
        data_oe <= 1'b0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        res_senderr <= 1'b0;
        @(posedge clk);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
        @(posedge clk);
    endtask

    // Task to write data to DUT
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (!buffempty) begin
            @(posedge clk);
        end
        data_drive <= value;
        data_oe <= 1'b1;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to verify prescaler mapping by counting SCK edges
    task automatic verify_prescaler(
        input [2:0] pval,
        input integer expected_terminal_count
    );
        integer clk_counter;
        integer measured_terminal;
        integer i;
        logic sck_prev;

        $display("Testing prescaler = %0d (expected terminal count = %0d)", pval, expected_terminal_count);

        // Reset and configure
        reset_dut();
        prescaller <= pval;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        @(posedge clk);

        // Write data to start transaction
        write_data(8'hA5);

        // Wait for SS to go low
        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        // Now measure the number of clk cycles between SCK toggles
        // The prescaler counter counts from 0 to terminal_count,
        // then SCK toggles. So SCK toggles every (terminal_count + 1) clk cycles.
        // Wait for first SCK edge
        sck_prev = sck;
        while (sck == sck_prev) begin
            @(posedge clk);
        end

        // Now count clk cycles between consecutive SCK edges
        clk_counter = 0;
        sck_prev = sck;
        // Wait for next SCK edge
        while (sck == sck_prev) begin
            @(posedge clk);
            clk_counter = clk_counter + 1;
        end

        // clk_counter now holds number of clk cycles for one SCK half-period
        // The prescaler terminal count = clk_counter - 1
        measured_terminal = clk_counter - 1;

        $display("  Measured terminal count = %0d, expected = %0d", measured_terminal, expected_terminal_count);

        if (measured_terminal != expected_terminal_count) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_04] Prescaler %0d: expected terminal count %0d, got %0d",
                   pval, expected_terminal_count, measured_terminal); end
        end

        // Verify consistency: measure a few more SCK edges
        for (i = 0; i < 3; i++) begin
            clk_counter = 0;
            sck_prev = sck;
            while (sck == sck_prev) begin
                @(posedge clk);
                clk_counter = clk_counter + 1;
            end
            measured_terminal = clk_counter - 1;
            if (measured_terminal != expected_terminal_count) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_04] Prescaler %0d: inconsistent terminal count at edge %0d: expected %0d, got %0d",
                       pval, i, expected_terminal_count, measured_terminal); end
            end
        end

        // Wait for transaction to complete
        while (ss !== 1'b1) begin
            @(posedge clk);
        end
        @(posedge clk);

        $display("  Prescaler %0d PASSED", pval);
    endtask

    // Main test sequence
    initial begin
        // Declare all local variables at the top
        integer pval;
        integer expected_tc;
        logic sck_prev_fb;
        integer clk_count_fb;
        integer measured_fallback;

        clk = 1'b0;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        data_drive = '0;
        data_oe = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;

        // Apply reset
        repeat(5) @(posedge clk);
        rst = 1'b0;
        repeat(5) @(posedge clk);

        $display("========================================");
        $display("REQ_04: Prescaler Demultiplexer Verification");
        $display("========================================");

        // Test all prescaler values 0 through 7
        for (pval = 0; pval < 8; pval++) begin
            expected_tc = get_terminal_count(pval[2:0]);
            verify_prescaler(pval[2:0], expected_tc);
        end

        // Additional corner case: verify fallback terminal count is 1
        // This is implicitly tested with prescaler=0, but we can also
        // verify that after reset, the default behavior uses terminal count 1
        $display("Testing fallback terminal count (prescaler=0 after reset)");
        reset_dut();
        prescaller <= 3'd0;
        @(posedge clk);
        write_data(8'h5A);

        // Wait for SS low
        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        // Measure first SCK half-period
        sck_prev_fb = sck;
        while (sck == sck_prev_fb) begin
            @(posedge clk);
        end

        clk_count_fb = 0;
        sck_prev_fb = sck;
        while (sck == sck_prev_fb) begin
            @(posedge clk);
            clk_count_fb = clk_count_fb + 1;
        end

        measured_fallback = clk_count_fb - 1;
        if (measured_fallback != 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_04] Fallback terminal count: expected 1, got %0d", measured_fallback); end
        end
        $display("  Fallback terminal count PASSED");

        // Wait for completion
        while (ss !== 1'b1) begin
            @(posedge clk);
        end
        @(posedge clk);

        $display("========================================");
        $display("PASS: [REQ_04]");
        $display("========================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_04] Simulation timeout - test did not complete"); end
    end

endmodule

// ===== Requirement Group: REQ_07 =====
// Testbench for REQ_07: Shift register behavior during busy state
// Covers MSB/LSB first with MISO=0 and MISO=1 scenarios

module tb_REQ_07;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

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

    // Task: Apply reset
    task automatic apply_reset;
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
    task automatic wait_for_transaction;
        integer wait_count;
        prev_charreceived = charreceived;
        wait_count = 0;
        // Wait up to 10000 cycles for charreceived to toggle
        while (wait_count < 10000) begin
            @(posedge clk);
            if (charreceived !== prev_charreceived) begin
                wait_count = 10000; // Force exit
            end else begin
                wait_count = wait_count + 1;
            end
        end
        if (charreceived === prev_charreceived) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] Transaction did not complete (charreceived did not toggle)"); end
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
        input logic miso_sequence_bit
    );
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] expected_rx;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] %s: Received data 0x%02h does not match expected 0x%02h",
                   scenario_name, rx_data, expected_rx); end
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
        logic sample_edge_rise;
        integer wait_count;

        $display("Running MOSI sequence check: %s", scenario_name);

        // Configure DUT
        lsbfirst <= lsb_first;
        mode <= spi_mode;
        prescaller <= 3'd0;
        miso <= miso_value;

        // Determine SPI mode parameters
        cpol = spi_mode[1];
        cpha = spi_mode[0];

        // Determine sample edge based on SPI mode
        if (cpha == 1'b0) begin
            // CPHA=0: sample on first edge after SS low
            // CPOL=0: SCK idle low, first edge is rising
            // CPOL=1: SCK idle high, first edge is falling
            sample_edge_rise = (cpol == 1'b0) ? 1'b1 : 1'b0;
        end else begin
            // CPHA=1: sample on second edge after SS low
            // CPOL=0: SCK idle low, second edge is falling
            // CPOL=1: SCK idle high, second edge is rising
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] %s: Received data 0x%02h does not match expected 0x%02h",
                   scenario_name, rx_data, expected_rx); end
        end

        // Verify MOSI sequence matches transmitted data
        if (captured_mosi_bits !== tx_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] %s: MOSI bit sequence 0x%02h does not match transmitted data 0x%02h",
                   scenario_name, captured_mosi_bits, tx_data); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module spi_master_combined_tb;
    tb_REQ_04 u_REQ_04();
    tb_REQ_07 u_REQ_07();

    initial begin
        wait (u_REQ_04.__req_done && u_REQ_07.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
