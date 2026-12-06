// Testbench for REQ_06: Prescaler counter behavior during busy state
// Verifies that prescaler counter increments until it reaches the
// demultiplexed prescaler value, then resets and increments the SPI clock counter.

`timescale 1ns / 1ps

module tb_REQ_06;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT signals
    reg         clk;
    reg         rst;
    wire [WORD_LEN-1:0] data;
    reg         wr;
    reg         rd;
    wire        buffempty;
    reg  [2:0]  prescaller;
    wire        sck;
    wire        mosi;
    reg         miso;
    wire        ss;
    reg         lsbfirst;
    reg  [1:0]  mode;
    wire        senderr;
    reg         res_senderr;
    wire        charreceived;

    // Bidirectional data bus
    reg  [WORD_LEN-1:0] data_drive;
    reg         data_oe;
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

    // Internal DUT state probing via hierarchical paths
    // These are used to observe internal prescaler counter and sckint behavior
    wire [PRESCALLER_SIZE-1:0] prescaller_cnt;
    wire                       sckint;
    wire                       state;
    wire [2:0]                 prescallerint;
    wire [PRESCALLER_SIZE-1:0] prescdemux;

    // Hierarchical access to internal signals
    assign prescaller_cnt = dut.prescaller_cnt;
    assign sckint         = dut.sckint;
    assign state          = dut.state;
    assign prescallerint  = dut.prescallerint;
    assign prescdemux     = dut.prescdemux;

    // Task: Apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_oe <= 1'b0;
        data_drive <= 8'h00;
        prescaller <= 3'b000;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b1;
        res_senderr <= 1'b0;
        repeat(5) @(posedge clk);
        rst <= 1'b0;
        repeat(2) @(posedge clk);
    endtask

    // Task: Write data to DUT buffer to initiate a transaction
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (!buffempty) @(posedge clk);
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
    task automatic wait_transaction_done();
        // After write, wait for charreceived to toggle
        // charreceived toggles on each character reception
        logic prev_charreceived;
        prev_charreceived = charreceived;
        // Wait up to a reasonable number of cycles
        repeat(1000) begin
            @(posedge clk);
            if (charreceived != prev_charreceived) break;
        end
        // Wait a few more cycles for state to settle
        repeat(5) @(posedge clk);
    endtask

    // Function: Compute expected prescdemux value
    // prescdemux = 2^prescallerint (1 << prescallerint)
    function automatic [PRESCALLER_SIZE-1:0] compute_prescdemux(input [2:0] p);
        compute_prescdemux = 1 << p;
    endfunction

    // =========================================================================
    // Test: counting_prescaler
    // Description: During busy state, the prescaler counter increments until
    // it reaches the demultiplexed prescaler value, then resets.
    // =========================================================================
    task automatic test_counting_prescaler();
        integer i;
        reg [PRESCALLER_SIZE-1:0] expected_demux;
        reg [PRESCALLER_SIZE-1:0] prev_cnt;
        reg                       was_busy;
        reg                       saw_increment;
        reg                       saw_reset;
        reg                       saw_reach;

        $display("[REQ_06] Test: counting_prescaler");

        // Test with prescaller = 3'b010 (divide by 4)
        prescaller <= 3'b010;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b1;

        apply_reset();

        // Verify idle state
        if (state != 1'b0) begin
            $fatal(1, "FAIL: [REQ_06] Expected idle state after reset, got %b", state);
        end

        expected_demux = compute_prescdemux(3'b010);

        // Start a transaction
        write_data(8'hA5);

        // Wait a cycle for state to update
        @(posedge clk);

        // Verify we are in busy state
        if (state != 1'b1) begin
            $fatal(1, "FAIL: [REQ_06] Expected busy state after write, got %b", state);
        end

        // Monitor prescaler counter during busy state
        was_busy = 1'b0;
        saw_increment = 1'b0;
        saw_reset = 1'b0;
        saw_reach = 1'b0;
        prev_cnt = prescaller_cnt;

        for (i = 0; i < 200; i++) begin
            @(posedge clk);

            if (state == 1'b1) begin
                was_busy = 1'b1;

                // Check that counter increments or resets
                if (prescaller_cnt == 0 && prev_cnt == expected_demux - 1) begin
                    // Counter reset from expected_demux-1 to 0
                    saw_reset = 1'b1;
                end else if (prescaller_cnt == prev_cnt + 1) begin
                    // Normal increment
                    saw_increment = 1'b1;
                end else if (prescaller_cnt == 0 && prev_cnt == expected_demux) begin
                    // Counter reset from expected_demux to 0
                    saw_reset = 1'b1;
                end else if (prescaller_cnt == prev_cnt) begin
                    // Counter may hold at certain values depending on implementation
                    // This is acceptable
                end else begin
                    $fatal(1, "FAIL: [REQ_06] Unexpected prescaler counter transition: %0d -> %0d (demux=%0d)",
                           prev_cnt, prescaller_cnt, expected_demux);
                end

                // Check if counter reached demux value
                if (prescaller_cnt == expected_demux) begin
                    saw_reach = 1'b1;
                end

                prev_cnt = prescaller_cnt;
            end

            if (state == 1'b0 && was_busy) break;
        end

        if (!was_busy) begin
            $fatal(1, "FAIL: [REQ_06] DUT never entered busy state");
        end

        if (!saw_increment) begin
            $fatal(1, "FAIL: [REQ_06] Prescaler counter never incremented during busy state");
        end

        if (!saw_reset) begin
            $fatal(1, "FAIL: [REQ_06] Prescaler counter never reset during busy state");
        end

        if (!saw_reach) begin
            $fatal(1, "FAIL: [REQ_06] Prescaler counter never reached demux value %0d", expected_demux);
        end

        $display("[REQ_06] counting_prescaler: PASSED");
    endtask

    // =========================================================================
    // Test: prescaler_reached
    // Description: When prescaler counter reaches the demultiplexed prescaler
    // value, it resets and increments the SPI clock counter (sckint toggles).
    // =========================================================================
    task automatic test_prescaler_reached();
        integer i;
        reg [PRESCALLER_SIZE-1:0] expected_demux;
        reg                       prev_sckint;
        reg                       saw_sckint_toggle;
        reg                       saw_counter_reach_and_reset;

        $display("[REQ_06] Test: prescaler_reached");

        // Test with prescaller = 3'b011 (divide by 8)
        prescaller <= 3'b011;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b1;

        apply_reset();

        expected_demux = compute_prescdemux(3'b011);

        // Start a transaction
        write_data(8'h5A);

        // Wait a cycle for state to update
        @(posedge clk);

        if (state != 1'b1) begin
            $fatal(1, "FAIL: [REQ_06] Expected busy state after write, got %b", state);
        end

        // Monitor for prescaler counter reaching demux and sckint toggling
        prev_sckint = sckint;
        saw_sckint_toggle = 1'b0;
        saw_counter_reach_and_reset = 1'b0;

        for (i = 0; i < 500; i++) begin
            @(posedge clk);

            // Check if counter reached demux value and then resets
            if (prescaller_cnt == expected_demux) begin
                // On next cycle, it should reset to 0
                @(posedge clk);
                if (prescaller_cnt == 0) begin
                    saw_counter_reach_and_reset = 1'b1;
                end else begin
                    $fatal(1, "FAIL: [REQ_06] Prescaler counter did not reset after reaching demux. Expected 0, got %0d",
                           prescaller_cnt);
                end
            end

            // Check if sckint toggles
            if (sckint != prev_sckint) begin
                saw_sckint_toggle = 1'b1;
                prev_sckint = sckint;
            end

            if (state == 1'b0) break;
        end

        if (!saw_counter_reach_and_reset) begin
            $fatal(1, "FAIL: [REQ_06] Prescaler counter never reached demux and reset during transaction");
        end

        if (!saw_sckint_toggle) begin
            $fatal(1, "FAIL: [REQ_06] sckint never toggled during transaction");
        end

        $display("[REQ_06] prescaler_reached: PASSED");
    endtask

    // =========================================================================
    // Test: prescaler_reached with different prescaler values
    // Description: Verify behavior across all prescaler settings
    // =========================================================================
    task automatic test_prescaler_all_values();
        integer p;
        integer i;
        reg [PRESCALLER_SIZE-1:0] expected_demux;
        reg                       saw_reach;
        reg                       saw_reset_after_reach;
        reg                       prev_sckint;
        reg                       saw_sckint_toggle;

        $display("[REQ_06] Test: prescaler_all_values");

        for (p = 0; p < 8; p++) begin
            prescaller <= p[2:0];
            lsbfirst <= 1'b0;
            mode <= 2'b00;
            miso <= 1'b1;

            apply_reset();

            expected_demux = compute_prescdemux(p[2:0]);

            // Start a transaction
            write_data(8'h33);

            @(posedge clk);

            if (state != 1'b1) begin
                $fatal(1, "FAIL: [REQ_06] Expected busy state for prescaller=%0d, got %b", p, state);
            end

            saw_reach = 1'b0;
            saw_reset_after_reach = 1'b0;
            prev_sckint = sckint;
            saw_sckint_toggle = 1'b0;

            for (i = 0; i < 1000; i++) begin
                @(posedge clk);

                if (state == 1'b1) begin
                    // Check if counter reaches demux
                    if (prescaller_cnt == expected_demux) begin
                        saw_reach = 1'b1;
                        // Check next cycle for reset
                        @(posedge clk);
                        if (prescaller_cnt == 0) begin
                            saw_reset_after_reach = 1'b1;
                        end
                    end

                    if (sckint != prev_sckint) begin
                        saw_sckint_toggle = 1'b1;
                        prev_sckint = sckint;
                    end
                end

                if (state == 1'b0) break;
            end

            if (!saw_reach) begin
                $fatal(1, "FAIL: [REQ_06] Prescaler counter never reached demux %0d for prescaller=%0d",
                       expected_demux, p);
            end

            if (!saw_reset_after_reach) begin
                $fatal(1, "FAIL: [REQ_06] Prescaler counter did not reset after reaching demux for prescaller=%0d", p);
            end

            if (!saw_sckint_toggle) begin
                $fatal(1, "FAIL: [REQ_06] sckint never toggled for prescaller=%0d", p);
            end

            $display("[REQ_06] prescaler=%0d (demux=%0d): PASSED", p, expected_demux);
        end
    endtask

    // =========================================================================
    // Test: prescaler counter does not increment in idle state
    // Description: Verify that prescaler counter is not active during idle
    // =========================================================================
    task automatic test_prescaler_idle();
        integer i;
        reg [PRESCALLER_SIZE-1:0] initial_cnt;

        $display("[REQ_06] Test: prescaler_idle");

        prescaller <= 3'b100;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b1;

        apply_reset();

        // Verify idle state
        if (state != 1'b0) begin
            $fatal(1, "FAIL: [REQ_06] Expected idle state after reset");
        end

        initial_cnt = prescaller_cnt;

        // Wait several cycles in idle and verify counter doesn't change
        for (i = 0; i < 20; i++) begin
            @(posedge clk);
            if (state == 1'b0) begin
                if (prescaller_cnt != initial_cnt) begin
                    $fatal(1, "FAIL: [REQ_06] Prescaler counter changed during idle state: %0d -> %0d",
                           initial_cnt, prescaller_cnt);
                end
            end
        end

        $display("[REQ_06] prescaler_idle: PASSED");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize all signals
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        data_drive = 8'h00;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b1;
        res_senderr = 1'b0;

        // Apply reset at start
        rst = 1'b1;
        repeat(5) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);

        $display("========================================");
        $display("Starting REQ_06 tests");
        $display("========================================");

        // Run all tests
        test_counting_prescaler();
        test_prescaler_reached();
        test_prescaler_all_values();
        test_prescaler_idle();

        $display("========================================");
        $display("PASS: [REQ_06]");
        $display("========================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_06] Simulation timeout - tests did not complete");
    end

endmodule
