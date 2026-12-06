// Testbench for REQ_04: Prescaler demultiplexer mapping verification
// Tests prescaler values 0-7 mapping to terminal counts 1,3,7,15,31,63,127,255
// and verifies counter advances from 0 to terminal count before advancing SPI clock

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
    task automatic reset_dut();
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

    // Task to wait for transaction to complete
    task automatic wait_transaction_done();
        // Wait for charreceived to pulse (transaction complete)
        logic prev_charreceived;
        prev_charreceived = charreceived;
        while (charreceived == prev_charreceived) begin
            @(posedge clk);
        end
        // Transaction done, wait one more cycle
        @(posedge clk);
    endtask

    // Task to measure SCK period in terms of clk cycles
    // Returns number of clk cycles for one full SCK period (both high and low)
    task automatic measure_sck_period(
        input [2:0] pval,
        output integer period_clks
    );
        logic prev_sck;
        integer high_start, low_start;
        integer high_duration, low_duration;
        integer i;

        // Wait for SS to go low (transaction start)
        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        // Wait for first SCK edge to establish reference
        prev_sck = sck;
        while (sck == prev_sck) begin
            @(posedge clk);
        end

        // Now measure one full period
        // Record start of high phase
        high_start = 0;
        prev_sck = sck;
        // Count until next edge
        while (sck == prev_sck) begin
            @(posedge clk);
            high_start = high_start + 1;
        end

        // Record start of low phase
        low_start = 0;
        prev_sck = sck;
        while (sck == prev_sck) begin
            @(posedge clk);
            low_start = low_start + 1;
        end

        // Total period
        period_clks = high_start + low_start;
    endtask

    // Task to verify prescaler mapping by counting SCK edges
    task automatic verify_prescaler(
        input [2:0] pval,
        input integer expected_terminal_count
    );
        integer sck_toggle_count;
        integer clk_count_per_toggle;
        integer prev_clk_count;
        integer curr_clk_count;
        logic prev_sck;
        integer i;
        integer measured_terminal;
        integer clk_counter;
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
            $fatal(1, "FAIL: [REQ_04] Prescaler %0d: expected terminal count %0d, got %0d",
                   pval, expected_terminal_count, measured_terminal);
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
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: inconsistent terminal count at edge %0d: expected %0d, got %0d",
                       pval, i, expected_terminal_count, measured_terminal);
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

        // Test all prescaler values 0 through 7
        for (pval = 0; pval < 8; pval++) begin
            expected_tc = get_terminal_count(pval);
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
        logic sck_prev_fb;
        integer clk_count_fb;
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

        if ((clk_count_fb - 1) != 1) begin
            $fatal(1, "FAIL: [REQ_04] Fallback terminal count: expected 1, got %0d", clk_count_fb - 1);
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
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_04] Simulation timeout - test did not complete");
    end

endmodule
