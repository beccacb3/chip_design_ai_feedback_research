module tb_ziptimer;

    parameter BW = 32;
    parameter VW = BW - 1;
    parameter RELOADABLE = 1;

    // DUT signals
    reg i_clk;
    reg i_rst;
    reg i_ce;
    reg i_wb_cyc;
    reg i_wb_stb;
    reg i_wb_we;
    reg [VW:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [VW:0] o_wb_data;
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

        // Reset DUT
        #10;
        i_rst = 0;
        #10;
        i_rst = 1;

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

    // Task to check Wishbone write detection
    task test_wb_write_detection();
        // [REQ_WB_WRITE_DETECTION] Test wb_write asserted
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'hA5A5A5A5; // Arbitrary data
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Write detection failed [REQ_WB_WRITE_DETECTION]");
        
        // Test wb_write deasserted
        i_wb_cyc = 0;
        #10;
        if (o_wb_ack) $fatal(1, "FAIL: Write detection should not acknowledge [REQ_WB_WRITE_DETECTION]");
    endtask

    // Task to test running control
    task test_running_control();
        // [REQ_RUNNING_CONTROL] Start with non-zero value
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h00000005; // Non-zero value
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_RUNNING_CONTROL]");
        
        // Check timer starts counting
        i_ce = 1;
        #10; // Allow time for the DUT to process
        #50; // Wait for some cycles
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Timer did not start counting [REQ_RUNNING_CONTROL]");

        // [REQ_RUNNING_CONTROL] Start with zero value
        i_wb_data = 32'h00000000; // Zero value
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_RUNNING_CONTROL]");
        
        // Check timer does not start
        i_ce = 1;
        #10; // Allow time for the DUT to process
        #50; // Wait for some cycles
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Timer should not count down from zero [REQ_RUNNING_CONTROL]");

        // [REQ_RUNNING_CONTROL] Reset asserted
        i_rst = 1;
        #10;
        i_rst = 0;
        #10;
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Timer not reset to zero [REQ_RUNNING_CONTROL]");
    endtask

    // Task to test auto-reload configuration
    task test_auto_reload_config();
        // [REQ_AUTO_RELOAD_CONFIG] Reload enabled write
        i_wb_data = 32'h80000005; // MSB set for reload
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_AUTO_RELOAD_CONFIG]");
        
        // Check reload value set
        i_wb_data = 32'h00000005; // Non-zero value
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_AUTO_RELOAD_CONFIG]");

        // [REQ_AUTO_RELOAD_CONFIG] Reload disabled write
        i_wb_data = 32'h00000000; // MSB clear for no reload
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_AUTO_RELOAD_CONFIG]");
    endtask

    // Task to test timer value load
    task test_timer_value_load();
        // [REQ_TIMER_VALUE_LOAD] Load timer value
        i_wb_data = 32'h0000000A; // Load value
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_TIMER_VALUE_LOAD]");
        
        // Check timer value loaded
        if (o_wb_data != 32'h0000000A) $fatal(1, "FAIL: Timer value not loaded correctly [REQ_TIMER_VALUE_LOAD]");
        
        // [REQ_TIMER_VALUE_LOAD] Load zero value
        i_wb_data = 32'h00000000; // Load zero
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_TIMER_VALUE_LOAD]");
        
        // Check timer value loaded
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Timer value not loaded correctly [REQ_TIMER_VALUE_LOAD]");
    endtask

    // Task to test timer countdown
    task test_timer_countdown();
        // [REQ_TIMER_COUNTDOWN] Countdown active
        i_wb_data = 32'h00000003; // Load value
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_TIMER_COUNTDOWN]");
        
        i_ce = 1;
        #30; // Wait for countdown
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Timer did not countdown correctly [REQ_TIMER_COUNTDOWN]");

        // [REQ_TIMER_COUNTDOWN] Countdown paused
        i_ce = 0;
        #10;
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Timer should not change when paused [REQ_TIMER_COUNTDOWN]");
        
        // [REQ_TIMER_COUNTDOWN] Countdown suspended on interrupt
        i_ce = 1;
        #10;
        if (o_int) begin
            i_ce = 0; // Pause on interrupt
            #10;
            if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Timer should not change after interrupt [REQ_TIMER_COUNTDOWN]");
        end
    endtask

    // Task to test timer reload
    task test_timer_reload();
        // [REQ_TIMER_RELOAD] Reload on zero
        i_wb_data = 32'h80000003; // Load value with reload enabled
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_TIMER_RELOAD]");
        
        i_ce = 1;
        #30; // Wait for countdown to zero
        if (!o_int) $fatal(1, "FAIL: Interrupt not asserted on zero [REQ_TIMER_RELOAD]");
        
        // Check reload occurs
        if (o_wb_data != 32'h00000003) $fatal(1, "FAIL: Timer did not reload correctly [REQ_TIMER_RELOAD]");
        
        // [REQ_TIMER_RELOAD] No reload without auto
        i_wb_data = 32'h00000003; // Load value without reload
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_TIMER_RELOAD]");
        
        i_ce = 1;
        #30; // Wait for countdown to zero
        if (!o_int) $fatal(1, "FAIL: Interrupt not asserted on zero [REQ_TIMER_RELOAD]");
        
        // Check no reload occurs
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Timer should not reload without auto [REQ_TIMER_RELOAD]");
    endtask

    // Task to test interrupt generation
    task test_interrupt_generation();
        // [REQ_INTERRUPT_GENERATION] Interrupt asserted
        i_wb_data = 32'h00000001; // Load value
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_INTERRUPT_GENERATION]");
        
        i_ce = 1;
        #30; // Wait for countdown
        if (!o_int) $fatal(1, "FAIL: Interrupt not asserted [REQ_INTERRUPT_GENERATION]");
        
        // [REQ_INTERRUPT_GENERATION] Interrupt cleared on reset
        i_rst = 1;
        #10;
        i_rst = 0;
        #10;
        if (o_int) $fatal(1, "FAIL: Interrupt should be cleared on reset [REQ_INTERRUPT_GENERATION]");
        
        // [REQ_INTERRUPT_GENERATION] Interrupt cleared no ce
        i_wb_data = 32'h00000001; // Load value
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_INTERRUPT_GENERATION]");
        
        i_ce = 1;
        #30; // Wait for countdown
        if (!o_int) $fatal(1, "FAIL: Interrupt not asserted [REQ_INTERRUPT_GENERATION]");
        
        i_ce = 0; // Disable clock enable
        #10;
        if (o_int) $fatal(1, "FAIL: Interrupt should be cleared when ce is disabled [REQ_INTERRUPT_GENERATION]");
    endtask

    // Task to test Wishbone acknowledge
    task test_wb_acknowledge();
        // [REQ_WB_ACKNOWLEDGE] Acknowledge cycle strobe
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h00000001; // Arbitrary data
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_WB_ACKNOWLEDGE]");
        
        // Check no ack without strobe
        i_wb_stb = 0;
        #10;
        if (o_wb_ack) $fatal(1, "FAIL: Acknowledge should not be asserted without strobe [REQ_WB_ACKNOWLEDGE]");
    endtask

    // Task to test Wishbone stall
    task test_wb_stall();
        // [REQ_WB_STALL] Stall deasserted
        if (o_wb_stall) $fatal(1, "FAIL: Stall should always be deasserted [REQ_WB_STALL]");
    endtask

    // Task to test Wishbone read data
    task test_wb_read_data();
        // [REQ_WB_READ_DATA] Read zero timer
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0; // Read operation
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_WB_READ_DATA]");
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Read data should be zero [REQ_WB_READ_DATA]");
        
        // [REQ_WB_READ_DATA] Read non-zero timer
        i_wb_data = 32'h00000005; // Load value
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_WB_READ_DATA]");
        
        i_ce = 1;
        #30; // Wait for countdown
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0; // Read operation
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_WB_READ_DATA]");
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Read data should reflect current timer value [REQ_WB_READ_DATA]");
        
        // [REQ_WB_READ_DATA] Read auto-reload enabled
        i_wb_data = 32'h80000005; // Load value with reload enabled
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_WB_READ_DATA]");
        
        i_ce = 1;
        #30; // Wait for countdown
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0; // Read operation
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_WB_READ_DATA]");
        if (o_wb_data != 32'h00000005) $fatal(1, "FAIL: Read data should reflect auto-reload value [REQ_WB_READ_DATA]");
        
        // [REQ_WB_READ_DATA] Read auto-reload disabled
        i_wb_data = 32'h00000000; // Load value with reload disabled
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_WB_READ_DATA]");
        
        i_ce = 1;
        #30; // Wait for countdown
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0; // Read operation
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledge not received [REQ_WB_READ_DATA]");
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Read data should reflect zero value [REQ_WB_READ_DATA]");
    endtask

endmodule
