module tb_ziptimer;

    parameter BW = 32;
    parameter RELOADABLE = 1;

    // DUT signals
    reg i_clk;
    reg i_rst;
    reg i_ce;
    reg i_wb_cyc;
    reg i_wb_stb;
    reg i_wb_we;
    reg [(BW-1):0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [(BW-1):0] o_wb_data;
    wire o_int;

    // Instantiate the DUT
    ziptimer #(.BW(BW), .RELOADABLE(RELOADABLE)) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );

    // Clock generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        #10;

        // Release reset
        i_rst = 0;
        #10;

        // Test cases
        test_wb_write_detection();
        test_running_control();
        test_auto_reload_config();
        test_timer_value_load();
        test_timer_countdown();
        test_timer_reload();
        test_interrupt_generation();
        test_wb_acknowledge();
        test_wb_stall();
        test_wb_read_data();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to test Wishbone write detection
    task test_wb_write_detection();
        // Scenario: wb_write_asserted
        i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 1; i_wb_data = 32'hA; #10;
        if (!o_wb_ack) $fatal(1, "[REQ_WB_WRITE_DETECTION] FAIL: Write not detected");

        // Scenario: wb_write_deasserted
        i_wb_cyc = 0; i_wb_stb = 0; #10;
        if (o_wb_ack) $fatal(1, "[REQ_WB_WRITE_DETECTION] FAIL: Ack should not be asserted");
    endtask

    // Task to test running control
    task test_running_control();
        // Scenario: start_with_nonzero
        i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 1; i_wb_data = 32'h1; #10;
        if (!o_wb_ack) $fatal(1, "[REQ_RUNNING_CONTROL] FAIL: Write not acknowledged");
        i_ce = 1; #10;

        // Allow time for countdown
        repeat (5) @(posedge i_clk);
        if (o_int) $fatal(1, "[REQ_RUNNING_CONTROL] FAIL: Interrupt should not be asserted");

        // Scenario: start_with_zero
        i_wb_data = 32'h0; #10;
        if (!o_wb_ack) $fatal(1, "[REQ_RUNNING_CONTROL] FAIL: Write not acknowledged");
        i_ce = 1; #10;

        // Allow time for countdown
        repeat (5) @(posedge i_clk);
        if (o_int) $fatal(1, "[REQ_RUNNING_CONTROL] FAIL: Interrupt should not be asserted");

        // Scenario: stop_on_zero_no_reload
        i_wb_data = 32'h1; #10;
        if (!o_wb_ack) $fatal(1, "[REQ_RUNNING_CONTROL] FAIL: Write not acknowledged");
        i_ce = 1; #10;

        // Allow time for countdown
        repeat (5) @(posedge i_clk);
        if (o_int) $fatal(1, "[REQ_RUNNING_CONTROL] FAIL: Interrupt should not be asserted");
        i_ce = 0; #10;
        if (o_int) $fatal(1, "[REQ_RUNNING_CONTROL] FAIL: Interrupt should not be asserted");

        // Scenario: reset_asserted
        i_rst = 1; #10;
        if (o_int) $fatal(1, "[REQ_RUNNING_CONTROL] FAIL: Interrupt should not be asserted");
    endtask

    // Task to test auto-reload configuration
    task test_auto_reload_config();
        // Scenario: reload_enabled_write
        i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 1; i_wb_data = {1'b1, 31'h1}; #10;
        if (!o_wb_ack) $fatal(1, "[REQ_AUTO_RELOAD_CONFIG] FAIL: Write not acknowledged");

        // Scenario: reload_disabled_write
        i_wb_data = {1'b0, 31'h0}; #10;
        if (!o_wb_ack) $fatal(1, "[REQ_AUTO_RELOAD_CONFIG] FAIL: Write not acknowledged");
    endtask

    // Task to test timer value load
    task test_timer_value_load();
        // Scenario: load_timer_value
        i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 1; i_wb_data = 32'h5; #10;
        if (!o_wb_ack) $fatal(1, "[REQ_TIMER_VALUE_LOAD] FAIL: Write not acknowledged");
        if (o_wb_data != 32'h5) $fatal(1, "[REQ_TIMER_VALUE_LOAD] FAIL: Timer value not loaded correctly");

        // Scenario: load_zero_value
        i_wb_data = 32'h0; #10;
        if (!o_wb_ack) $fatal(1, "[REQ_TIMER_VALUE_LOAD] FAIL: Write not acknowledged");
        if (o_wb_data != 32'h0) $fatal(1, "[REQ_TIMER_VALUE_LOAD] FAIL: Timer value not loaded correctly");
    endtask

    // Task to test timer countdown
    task test_timer_countdown();
        // Scenario: countdown_active
        i_wb_data = 32'h3; #10;
        if (!o_wb_ack) $fatal(1, "[REQ_TIMER_COUNTDOWN] FAIL: Write not acknowledged");
        i_ce = 1; #10;

        // Allow time for countdown
        repeat (5) @(posedge i_clk);
        if (o_wb_data != 32'h0) $fatal(1, "[REQ_TIMER_COUNTDOWN] FAIL: Timer did not countdown");

        // Scenario: countdown_paused
        i_ce = 0; #10;
        if (o_wb_data != 32'h0) $fatal(1, "[REQ_TIMER_COUNTDOWN] FAIL: Timer should not countdown when paused");

        // Scenario: countdown_suspended_on_int
        i_ce = 1; #10;
        if (o_int) $fatal(1, "[REQ_TIMER_COUNTDOWN] FAIL: Interrupt should not be asserted");
    endtask

    // Task to test timer reload
    task test_timer_reload();
        // Scenario: reload_on_zero
        i_wb_data = {1'b1, 31'h1}; #10; // Enable reload
        i_ce = 1; #10;

        // Allow time for countdown
        repeat (5) @(posedge i_clk);
        if (o_int) begin
            if (o_wb_data != 32'h1) $fatal(1, "[REQ_TIMER_RELOAD] FAIL: Timer did not reload correctly");
        end

        // Scenario: no_reload_without_auto
        i_wb_data = {1'b0, 31'h1}; #10; // Disable reload
        i_ce = 1; #10;

        // Allow time for countdown
        repeat (5) @(posedge i_clk);
        if (o_int) $fatal(1, "[REQ_TIMER_RELOAD] FAIL: Interrupt should not be asserted");
    endtask

    // Task to test interrupt generation
    task test_interrupt_generation();
        // Scenario: interrupt_asserted
        i_wb_data = 32'h1; #10;
        i_ce = 1; #10;

        // Allow time for countdown
        repeat (5) @(posedge i_clk);
        if (!o_int) $fatal(1, "[REQ_INTERRUPT_GENERATION] FAIL: Interrupt not asserted");

        // Scenario: interrupt_cleared_reset
        i_rst = 1; #10;
        if (o_int) $fatal(1, "[REQ_INTERRUPT_GENERATION] FAIL: Interrupt should be cleared on reset");

        // Scenario: interrupt_cleared_no_ce
        i_ce = 0; #10;
        if (o_int) $fatal(1, "[REQ_INTERRUPT_GENERATION] FAIL: Interrupt should be cleared when CE is low");
    endtask

    // Task to test Wishbone acknowledge
    task test_wb_acknowledge();
        // Scenario: ack_cycle_strobe
        i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 1; i_wb_data = 32'h1; #10;
        if (!o_wb_ack) $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: Acknowledge not asserted");

        // Scenario: no_ack_no_strobe
        i_wb_cyc = 0; i_wb_stb = 0; #10;
        if (o_wb_ack) $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: Acknowledge should not be asserted");
    endtask

    // Task to test Wishbone stall
    task test_wb_stall();
        // Scenario: stall_deasserted
        if (o_wb_stall) $fatal(1, "[REQ_WB_STALL] FAIL: Stall should be deasserted");
    endtask

    // Task to test Wishbone read data
    task test_wb_read_data();
        // Scenario: read_zero_timer
        i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 0; #10;
        if (o_wb_data != 32'h0) $fatal(1, "[REQ_WB_READ_DATA] FAIL: Read data should be zero");

        // Scenario: read_nonzero_timer
        i_wb_data = 32'h5; #10;
        if (!o_wb_ack) $fatal(1, "[REQ_WB_READ_DATA] FAIL: Write not acknowledged");
        i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 0; #10;
        if (o_wb_data != 32'h5) $fatal(1, "[REQ_WB_READ_DATA] FAIL: Read data should be non-zero");

        // Scenario: read_auto_reload_enabled
        i_wb_data = {1'b1, 31'h1}; #10;
        if (!o_wb_ack) $fatal(1, "[REQ_WB_READ_DATA] FAIL: Write not acknowledged");
        i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 0; #10;
        if (o_wb_data[31] != 1'b1) $fatal(1, "[REQ_WB_READ_DATA] FAIL: Auto-reload should be enabled");

        // Scenario: read_auto_reload_disabled
        i_wb_data = {1'b0, 31'h0}; #10;
        if (!o_wb_ack) $fatal(1, "[REQ_WB_READ_DATA] FAIL: Write not acknowledged");
        i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 0; #10;
        if (o_wb_data[31] != 1'b0) $fatal(1, "[REQ_WB_READ_DATA] FAIL: Auto-reload should be disabled");
    endtask

endmodule
