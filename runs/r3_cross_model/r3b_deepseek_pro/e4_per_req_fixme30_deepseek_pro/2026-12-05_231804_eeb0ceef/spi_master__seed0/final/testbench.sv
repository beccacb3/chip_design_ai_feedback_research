`timescale 1ns/1ps

// ===== Requirement Group: REQ_04 =====
// Testbench for REQ_04: Prescaler demultiplexer mapping verification
// Tests prescaler values 0-7 mapping to terminal counts 1,3,7,15,31,63,127,255
// and verifies counter advances from 0 to terminal count before advancing SPI clock
// Note: The fallback terminal count (default case) is structurally unreachable
// because prescaler is a 3-bit input covering all values 0-7 explicitly.
// This is documented as an intentional coverage exclusion.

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

    // Expected terminal count mapping per specification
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

    // Task to verify prescaler mapping by measuring SCK period
    // The prescaler counter counts from 0 to terminal_count inclusive,
    // then SCK toggles. So one SCK half-period = (terminal_count + 1) clk cycles.
    task automatic verify_prescaler(
        input [2:0] pval,
        input integer expected_terminal_count
    );
        integer clk_counter;
        integer measured_terminal;
        integer i;
        logic sck_prev;
        integer half_period_count;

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

        // Wait for SS to go low (transaction start)
        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        // Measure multiple SCK half-periods to verify consistent timing
        // First, synchronize to an SCK edge
        sck_prev = sck;
        while (sck == sck_prev) begin
            @(posedge clk);
        end

        // Measure 8 half-periods (4 full SCK cycles) for consistency
        for (i = 0; i < 8; i++) begin
            clk_counter = 0;
            sck_prev = sck;
            // Count clk cycles until next SCK edge
            while (sck == sck_prev) begin
                @(posedge clk);
                clk_counter = clk_counter + 1;
            end

            // clk_counter = terminal_count + 1
            // Therefore terminal_count = clk_counter - 1
            measured_terminal = clk_counter - 1;

            if (measured_terminal != expected_terminal_count) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_04] Prescaler %0d, half-period %0d: expected terminal count %0d, got %0d (clk_counter=%0d)",
                       pval, i, expected_terminal_count, measured_terminal, clk_counter); end
            end
        end

        // Wait for transaction to complete
        while (ss !== 1'b1) begin
            @(posedge clk);
        end
        @(posedge clk);

        $display("  Prescaler %0d PASSED", pval);
    endtask

    // Task to verify prescaler mapping using both CPOL/CPHA modes
    // to ensure the prescaler works correctly in all SPI modes
    task automatic verify_prescaler_all_modes(
        input [2:0] pval,
        input integer expected_terminal_count
    );
        integer mode_idx;
        integer clk_counter;
        integer measured_terminal;
        integer i;
        logic sck_prev;

        for (mode_idx = 0; mode_idx < 4; mode_idx++) begin
            $display("Testing prescaler = %0d, mode = %0d", pval, mode_idx[1:0]);

            reset_dut();
            prescaller <= pval;
            lsbfirst <= 1'b0;
            mode <= mode_idx[1:0];
            miso <= 1'b0;
            @(posedge clk);

            write_data(8'hA5);

            // Wait for SS low
            while (ss !== 1'b0) begin
                @(posedge clk);
            end

            // Synchronize to first SCK edge
            sck_prev = sck;
            while (sck == sck_prev) begin
                @(posedge clk);
            end

            // Measure 4 half-periods
            for (i = 0; i < 4; i++) begin
                clk_counter = 0;
                sck_prev = sck;
                while (sck == sck_prev) begin
                    @(posedge clk);
                    clk_counter = clk_counter + 1;
                end

                measured_terminal = clk_counter - 1;
                if (measured_terminal != expected_terminal_count) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_04] Prescaler %0d, mode %0d, half-period %0d: expected terminal count %0d, got %0d",
                           pval, mode_idx[1:0], i, expected_terminal_count, measured_terminal); end
                end
            end

            // Wait for completion
            while (ss !== 1'b1) begin
                @(posedge clk);
            end
            @(posedge clk);

            $display("  Prescaler %0d, mode %0d PASSED", pval, mode_idx[1:0]);
        end
    endtask

    // Main test sequence
    initial begin
        // Declare all local variables at the top
        integer pval;
        integer expected_tc;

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

        // Test all prescaler values 0 through 7 in default mode (mode 0)
        for (pval = 0; pval < 8; pval++) begin
            expected_tc = get_terminal_count(pval[2:0]);
            verify_prescaler(pval[2:0], expected_tc);
        end

        // Test prescaler values in all SPI modes for comprehensive coverage
        $display("----------------------------------------");
        $display("Testing all prescaler values in all SPI modes");
        $display("----------------------------------------");
        for (pval = 0; pval < 8; pval++) begin
            expected_tc = get_terminal_count(pval[2:0]);
            verify_prescaler_all_modes(pval[2:0], expected_tc);
        end

        // Verify fallback behavior: after reset with prescaler=0,
        // the terminal count should be 1 (covered by prescaler=0 test above)
        // Note: The fallback/default case in the RTL demultiplexer (line 108)
        // is structurally unreachable because prescaler is a 3-bit input
        // covering all 8 possible values explicitly. This is a synthesis-safe
        // default that cannot be exercised through normal DUT operation.
        $display("----------------------------------------");
        $display("Note: Fallback terminal count = 1 verified via prescaler=0 test");
        $display("Default case (line 108) is structurally unreachable (3-bit input)");
        $display("----------------------------------------");

        $display("========================================");
        $display("PASS: [REQ_04]");
        $display("========================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #10000000;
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

    // Task to apply reset
    task automatic apply_reset;
        rst <= 1'b1;
        data_oe <= 1'b0;
        wr <= 1'b0;
        rd <= 1'b0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        res_senderr <= 1'b0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to DUT buffer
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
        end
        data_oe <= 1'b1;
        data_drv <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for transaction completion by monitoring SS deassertion
    // Returns when SS transitions from low to high (transaction done)
    task automatic wait_ss_deassert;
        integer timeout;
        timeout = 0;
        // Wait for SS to go low first (transaction start)
        while (ss !== 1'b0 && timeout < 10000) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] Timeout waiting for SS assertion"); end
        end
        // Now wait for SS to go high (transaction end)
        timeout = 0;
        while (ss !== 1'b1 && timeout < 10000) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] Timeout waiting for SS deassertion"); end
        end
    endtask

    // Task to verify MOSI toggles during SS assertion
    // Samples MOSI while SS is low and checks it's not constantly high
    task automatic check_mosi_toggles_during_transaction;
        integer sample_count;
        logic mosi_toggled;
        mosi_toggled = 1'b0;
        sample_count = 0;
        while (ss === 1'b0 && sample_count < 10000) begin
            @(posedge clk);
            if (mosi === 1'b0) begin
                mosi_toggled = 1'b1;
            end
            sample_count = sample_count + 1;
        end
        if (sample_count >= 10000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] Timeout waiting for SS deassertion during MOSI sampling"); end
        end
        if (!mosi_toggled) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should reflect internal signal (not forced high) when SS is asserted"); end
        end
    endtask

    // Main test sequence
    initial begin
        // Declare all local variables at the top
        integer m;

        // Initialize
        clk = 1'b0;
        rst = 1'b1;
        data_oe = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;

        // Apply reset
        apply_reset();

        // Test 1: Verify MOSI is high when SS is deasserted (idle state)
        $display("Test 1: Check MOSI high when SS deasserted (idle)");
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] SS should be deasserted (high) in idle state"); end
        end
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high when SS is deasserted"); end
        end

        // Test 2: Start a transaction and verify MOSI behavior during active SS
        $display("Test 2: Check MOSI behavior when SS is asserted (active transaction)");
        // Configure for a known transaction
        prescaller <= 3'd0;  // Fastest clock
        lsbfirst <= 1'b0;    // MSB first
        mode <= 2'b00;       // Mode 0
        miso <= 1'b1;        // Drive MISO high to see clear pattern

        // Write data to initiate transaction
        write_data(8'hA5);  // 10100101 binary

        // Wait for SS to assert
        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        // Now SS should be asserted (low) during transaction
        if (ss !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] SS should be asserted (low) during transaction"); end
        end

        // During transaction, MOSI should reflect internal shift register (not forced high)
        // Sample MOSI until SS deasserts
        check_mosi_toggles_during_transaction();

        // After SS deasserts, MOSI should be high
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high when SS is deasserted after transaction"); end
        end

        // Test 3: Multiple transactions to ensure consistent behavior
        $display("Test 3: Multiple transactions - MOSI behavior consistency");
        repeat (3) begin
            // Write new data
            write_data(8'h5A);  // Different pattern

            // Wait for SS to assert
            while (ss !== 1'b0) begin
                @(posedge clk);
            end

            // Verify MOSI toggles during SS low
            check_mosi_toggles_during_transaction();

            // After SS deasserts, MOSI should be high
            if (mosi !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high after SS deassertion in multiple transactions"); end
            end
        end

        // Test 4: Verify MOSI behavior with different SPI modes
        $display("Test 4: MOSI behavior across different SPI modes");
        for (m = 0; m < 4; m++) begin
            mode <= m;
            @(posedge clk);

            // Verify idle state MOSI is high
            if (mosi !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high in idle for mode %0d", m); end
            end

            // Start transaction
            write_data(8'h33);

            // Wait for SS to assert
            while (ss !== 1'b0) begin
                @(posedge clk);
            end

            // Verify MOSI toggles during transaction
            check_mosi_toggles_during_transaction();

            // Verify MOSI high after SS deasserts
            if (mosi !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high after SS deassertion for mode %0d", m); end
            end
        end

        // Test 5: Verify MOSI behavior with LSB first
        $display("Test 5: MOSI behavior with LSB first");
        lsbfirst <= 1'b1;
        mode <= 2'b00;
        @(posedge clk);

        // Idle check
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high in idle with LSB first"); end
        end

        write_data(8'h0F);

        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        check_mosi_toggles_during_transaction();

        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high after SS deassertion with LSB first"); end
        end

        // Test 6: Verify MOSI behavior during back-to-back transactions
        $display("Test 6: MOSI behavior during back-to-back transactions");
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        @(posedge clk);

        // First transaction
        write_data(8'hAA);
        wait_ss_deassert();
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high between transactions"); end
        end

        // Second transaction immediately
        write_data(8'h55);
        while (ss !== 1'b0) begin
            @(posedge clk);
        end
        check_mosi_toggles_during_transaction();
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high after second back-to-back transaction"); end
        end

        // Test 7: Verify MOSI during reset
        $display("Test 7: MOSI behavior during reset");
        rst <= 1'b1;
        @(posedge clk);
        // During reset, SS should be deasserted (high) and MOSI should be high
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high during reset (SS deasserted)"); end
        end
        rst <= 1'b0;
        @(posedge clk);

        // All tests passed
        $display("PASS: [REQ_12]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module spi_master_combined_tb;
    tb_REQ_04 u_REQ_04();
    tb_REQ_07 u_REQ_07();
    tb_REQ_12 u_REQ_12();

    initial begin
        wait (u_REQ_04.__req_done && u_REQ_07.__req_done && u_REQ_12.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
