`timescale 1ns / 1ps

module tb_REQ_04;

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

    // Expected prescaler mapping: prescaller value -> terminal count
    // 0 -> 1, 1 -> 3, 2 -> 7, 3 -> 15, 4 -> 31, 5 -> 63, 6 -> 127, 7 -> 255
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

    // Task to reset the DUT
    task automatic reset_dut();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_drive <= 8'h00;
        data_oe <= 1'b0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b1;
        res_senderr <= 1'b0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write a byte to the DUT
    task automatic write_byte(input [WORD_LEN-1:0] byte_in);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
        end
        // Drive data and assert wr
        data_drive <= byte_in;
        data_oe <= 1'b1;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for a character to be received
    task automatic wait_charreceived();
        while (charreceived !== 1'b1) begin
            @(posedge clk);
        end
        // Clear charreceived by reading
        rd <= 1'b1;
        @(posedge clk);
        rd <= 1'b0;
        @(posedge clk);
    endtask

    // Task to measure the number of clk cycles between two consecutive SCK rising edges
    // Returns the full SCK period in clk cycles
    task automatic measure_sck_period_clks(output integer period_clks);
        integer start_time;
        integer end_time;
        // Wait for the first SCK rising edge after transmission has started
        while (sck !== 1'b1) begin
            @(posedge clk);
        end
        start_time = $time;
        // Wait for the next SCK rising edge
        while (sck !== 1'b1) begin
            @(posedge clk);
        end
        end_time = $time;
        // Convert time difference to clk cycles (clk period = 10ns)
        period_clks = (end_time - start_time) / 10;
    endtask

    // Task to measure the number of clk cycles between two consecutive SCK falling edges
    // Returns the full SCK period in clk cycles (measured at falling edges)
    task automatic measure_sck_period_falling_clks(output integer period_clks);
        integer start_time;
        integer end_time;
        // Wait for the first SCK falling edge after transmission has started
        while (sck !== 1'b0) begin
            @(posedge clk);
        end
        start_time = $time;
        // Wait for the next SCK falling edge
        while (sck !== 1'b0) begin
            @(posedge clk);
        end
        end_time = $time;
        period_clks = (end_time - start_time) / 10;
    endtask

    // Test a specific prescaler value
    task automatic test_prescaler(input [2:0] pval);
        integer expected_terminal;
        integer measured_period;
        integer expected_period;
        integer expected_half_period;
        integer tolerance;
        logic [WORD_LEN-1:0] tx_data;

        expected_terminal = get_terminal_count(pval);

        // The prescaler counter counts from 0 to terminal_count inclusive.
        // That is (terminal_count + 1) clk cycles per prescaler half-cycle.
        // The SCK toggles once per prescaler cycle completion.
        // Therefore, one full SCK period = 2 * (terminal_count + 1) clk cycles.
        // One SCK half-period = (terminal_count + 1) clk cycles.
        expected_half_period = expected_terminal + 1;
        expected_period = 2 * expected_half_period;
        // Allow +/- 1 clk cycle tolerance for edge alignment
        tolerance = 1;

        $display("Testing prescaler = %0d (expected terminal count = %0d, expected SCK half-period = %0d clk cycles, full period = %0d clk cycles)",
                 pval, expected_terminal, expected_half_period, expected_period);

        // Reset and configure
        reset_dut();
        prescaller <= pval;
        lsbfirst <= 1'b0; // MSB first
        mode <= 2'b00;    // Mode 0 (CPOL=0, CPHA=0)
        miso <= 1'b1;     // Keep MISO high
        @(posedge clk);

        // Write a byte to start transmission
        tx_data = 8'hA5;
        write_byte(tx_data);

        // Wait for transmission to start (ss goes low)
        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        // Wait for SCK to start toggling by detecting the first rising edge
        // This ensures we don't measure the initial idle state
        while (sck !== 1'b1) begin
            @(posedge clk);
        end

        // Now measure the full SCK period between two consecutive rising edges
        measure_sck_period_clks(measured_period);

        // Check if measured period matches expected (with tolerance)
        if (measured_period < (expected_period - tolerance) || measured_period > (expected_period + tolerance)) begin
            $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Expected SCK period = %0d clk cycles, measured %0d clk cycles",
                   pval, expected_period, measured_period);
        end else begin
            $display("PASS: Prescaler %0d: SCK period = %0d clk cycles (expected = %0d, half-period = %0d)",
                     pval, measured_period, expected_period, expected_half_period);
        end

        // Wait for transaction to complete
        wait_charreceived();

        // Verify that the prescaler mapping is consistent across multiple transactions
        // Perform a second transaction and re-measure using falling edges
        $display("Verifying consistency for prescaler = %0d with second transaction", pval);
        tx_data = 8'h5A;
        write_byte(tx_data);

        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        // Wait for SCK to start toggling by detecting the first falling edge
        while (sck !== 1'b0) begin
            @(posedge clk);
        end

        // Measure period using falling edges for cross-validation
        measure_sck_period_falling_clks(measured_period);

        if (measured_period < (expected_period - tolerance) || measured_period > (expected_period + tolerance)) begin
            $fatal(1, "FAIL: [REQ_04] Prescaler %0d second transaction: Expected SCK period = %0d clk cycles, measured %0d clk cycles",
                   pval, expected_period, measured_period);
        end

        wait_charreceived();
        $display("PASS: Prescaler %0d consistency verified", pval);
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        data_drive = 8'h00;
        data_oe = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b1;
        res_senderr = 1'b0;

        // Release reset
        @(        @(posege clk);
        rst = 1'b0;
        @(posege clk);

        $display("==============================================");
        $display("Starting REQ_04: Prescaler Demultiplexer Tests");
        $display("==============================================");

        // Test all prescaler values 0 through 7
        for (int p = 0; p < 8; p++) begin
            test_prescaler(p[2:0]);
        end

        $display("==============================================");
        $display("PASS: [REQ_04]");
        $display("==============================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_04] Simulation timeout - test did not complete");
    end

endmodule
