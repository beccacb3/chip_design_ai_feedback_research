// Testbench for REQ_04: Prescaler demultiplexer mapping verification
// Tests prescaler values 0-7 mapping to terminal counts 1,3,7,15,31,63,127,255
// and verifies counter advances from 0 to terminal count before advancing SPI clock
// Note: The fallback terminal count (default case) is structurally unreachable
// because prescaler is a 3-bit input covering all values 0-7 explicitly.
// This is documented as an intentional coverage exclusion.

`timescale 1ns / 1ps

module tb_REQ_04;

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
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d, half-period %0d: expected terminal count %0d, got %0d (clk_counter=%0d)",
                       pval, i, expected_terminal_count, measured_terminal, clk_counter);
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
                    $fatal(1, "FAIL: [REQ_04] Prescaler %0d, mode %0d, half-period %0d: expected terminal count %0d, got %0d",
                           pval, mode_idx[1:0], i, expected_terminal_count, measured_terminal);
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
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000;
        $fatal(1, "FAIL: [REQ_04] Simulation timeout - test did not complete");
    end

endmodule
