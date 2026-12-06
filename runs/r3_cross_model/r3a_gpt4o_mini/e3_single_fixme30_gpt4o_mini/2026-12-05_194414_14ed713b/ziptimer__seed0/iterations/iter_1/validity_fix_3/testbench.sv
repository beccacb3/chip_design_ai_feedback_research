module tb_ziptimer;

    // Parameters
    localparam BW = 32;
    localparam VW = BW - 1;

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
    ziptimer #(.BW(BW)) dut (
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

    // Testbench stimulus
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Reset DUT
        #10 i_rst = 0;
        #10 i_rst = 1;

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
        // [REQ_WB_WRITE_DETECTION] Test wb_write asserted
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h00000001; // Non-zero data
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
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on start [REQ_RUNNING_CONTROL]");
        
        // Check if timer is running
        i_ce = 1;
        #10;
        if (o_wb_data != 32'h00000005) $fatal(1, "FAIL: Timer value should be 5 [REQ_RUNNING_CONTROL]");

        // Start with zero value
        i_wb_data = 32'h00000000; // Zero value
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on zero start [REQ_RUNNING_CONTROL]");
        
        // Check if timer is not running
        i_ce = 1;
        #10;
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Timer value should be 0 [REQ_RUNNING_CONTROL]");
        
        // Reset asserted
        i_rst = 1;
        #10;
        i_rst = 0;
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Timer value should be reset to 0 [REQ_RUNNING_CONTROL]");
    endtask

    // Task to test auto-reload configuration
    task test_auto_reload_config();
        // [REQ_AUTO_RELOAD_CONFIG] Reload enabled write
        i_wb_data = 32'h80000005; // MSB set for reload
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on reload enabled write [REQ_AUTO_RELOAD_CONFIG]");
        
        // Start the timer with a non-zero value
        i_wb_data = 32'h00000005; // Non-zero value
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on reload value write [REQ_AUTO_RELOAD_CONFIG]");
        
        // Enable countdown
        i_ce = 1; 
        #10; // Wait for the timer to settle
        #10; // Additional wait for internal state update
        if (o_wb_data[31] != 1) $fatal(1, "FAIL: Auto-reload should be enabled [REQ_AUTO_RELOAD_CONFIG]");
        
        // [REQ_AUTO_RELOAD_CONFIG] Reload disabled write
        i_wb_data = 32'h00000000; // Disable reload
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on reload disabled write [REQ_AUTO_RELOAD_CONFIG]");
        
        // Check if auto-reload is disabled
        if (o_wb_data[31] != 0) $fatal(1, "FAIL: Auto-reload should be disabled [REQ_AUTO_RELOAD_CONFIG]");
    endtask

    // Task to test timer value load
    task test_timer_value_load();
        // [REQ_TIMER_VALUE_LOAD] Load timer value
        i_wb_data = 32'h0000000A; // Load value
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on timer value load [REQ_TIMER_VALUE_LOAD]");
        
        // Check loaded value
        if (o_wb_data != 32'h0000000A) $fatal(1, "FAIL: Timer value should be 10 [REQ_TIMER_VALUE_LOAD]");
        
        // Load zero value
        i_wb_data = 32'h00000000; // Load zero
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on zero timer value load [REQ_TIMER_VALUE_LOAD]");
        
        // Check loaded value
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Timer value should be 0 [REQ_TIMER_VALUE_LOAD]");
    endtask

    // Task to test timer countdown
    task test_timer_countdown();
        // [REQ_TIMER_COUNTDOWN] Countdown active
        i_wb_data = 32'h00000003; // Load value
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on countdown start [REQ_TIMER_COUNTDOWN]");
        
        i_ce = 1; // Enable countdown
        #20; // Wait for countdown
        if (o_wb_data != 32'h00000001) $fatal(1, "FAIL: Timer value should be 1 [REQ_TIMER_COUNTDOWN]");
        
        // Countdown paused
        i_ce = 0; // Disable countdown
        #10;
        if (o_wb_data != 32'h00000001) $fatal(1, "FAIL: Timer value should remain 1 [REQ_TIMER_COUNTDOWN]");
        
        // Countdown suspended on interrupt
        i_ce = 1; // Enable countdown
        #20; // Wait for countdown
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Timer value should be 0 [REQ_TIMER_COUNTDOWN]");
    endtask

    // Task to test timer reload
    task test_timer_reload();
        // [REQ_TIMER_RELOAD] Reload on zero
        i_wb_data = 32'h80000005; // Enable reload
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on reload enable [REQ_TIMER_RELOAD]");
        
        i_ce = 1; // Enable countdown
        #20; // Wait for countdown to zero
        if (o_int != 1) $fatal(1, "FAIL: Interrupt should be asserted [REQ_TIMER_RELOAD]");
        
        // Check reload value
        if (o_wb_data != 32'h00000005) $fatal(1, "FAIL: Timer value should reload to 5 [REQ_TIMER_RELOAD]");
        
        // No reload without auto
        i_wb_data = 32'h00000000; // Disable reload
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on no reload write [REQ_TIMER_RELOAD]");
        
        i_ce = 1; // Enable countdown
        #20; // Wait for countdown
        if (o_int != 1) $fatal(1, "FAIL: Interrupt should be asserted again [REQ_TIMER_RELOAD]");
        
        // Check timer value
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Timer value should remain 0 [REQ_TIMER_RELOAD]");
    endtask

    // Task to test interrupt generation
    task test_interrupt_generation();
        // [REQ_INTERRUPT_GENERATION] Interrupt asserted
        i_wb_data = 32'h00000001; // Load value
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on interrupt test [REQ_INTERRUPT_GENERATION]");
        
        i_ce = 1; // Enable countdown
        #20; // Wait for countdown
        if (o_int != 1) $fatal(1, "FAIL: Interrupt should be asserted [REQ_INTERRUPT_GENERATION]");
        
        // Interrupt cleared on reset
        i_rst = 1;
        #10;
        i_rst = 0;
        if (o_int != 0) $fatal(1, "FAIL: Interrupt should be cleared on reset [REQ_INTERRUPT_GENERATION]");
        
        // Interrupt cleared no CE
        i_wb_data = 32'h00000001; // Load value
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on interrupt test [REQ_INTERRUPT_GENERATION]");
        
        i_ce = 0; // Disable countdown
        #20; // Wait for countdown
        if (o_int != 0) $fatal(1, "FAIL: Interrupt should be cleared when CE is disabled [REQ_INTERRUPT_GENERATION]");
    endtask

    // Task to test Wishbone acknowledge
    task test_wb_acknowledge();
        // [REQ_WB_ACKNOWLEDGE] Acknowledge cycle strobe
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h00000001; // Non-zero data
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment should be asserted [REQ_WB_ACKNOWLEDGE]");
        
        // No ack without strobe
        i_wb_stb = 0;
        #10;
        if (o_wb_ack) $fatal(1, "FAIL: Acknowledgment should not be asserted without strobe [REQ_WB_ACKNOWLEDGE]");
    endtask

    // Task to test Wishbone stall
    task test_wb_stall();
        // [REQ_WB_STALL] Stall deasserted
        if (o_wb_stall) $fatal(1, "FAIL: Stall should be deasserted [REQ_WB_STALL]");
    endtask

    // Task to test Wishbone read data
    task test_wb_read_data();
        // [REQ_WB_READ_DATA] Read zero timer
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0; // Read operation
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on read [REQ_WB_READ_DATA]");
        if (o_wb_data != 32'h00000000) $fatal(1, "FAIL: Read data should be 0 [REQ_WB_READ_DATA]");
        
        // Read non-zero timer
        i_wb_data = 32'h00000005; // Load value
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on write [REQ_WB_READ_DATA]");
        
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0; // Read operation
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on read [REQ_WB_READ_DATA]");
        if (o_wb_data != 32'h00000005) $fatal(1, "FAIL: Read data should be 5 [REQ_WB_READ_DATA]");
        
        // Check auto-reload status
        i_wb_data = 32'h80000005; // Enable reload
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on reload enable [REQ_WB_READ_DATA]");
        
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0; // Read operation
        #10;
        if (!o_wb_ack) $fatal(1, "FAIL: Acknowledgment failed on read [REQ_WB_READ_DATA]");
        if (o_wb_data[31] != 1) $fatal(1, "FAIL: Auto-reload should be enabled [REQ_WB_READ_DATA]");
    endtask

endmodule
