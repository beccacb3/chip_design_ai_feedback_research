module tb_REQ_RUNNING_CONTROL;

    // Parameters
    localparam BW = 32;
    localparam VW = BW - 1;

    // DUT Signals
    reg i_clk;
    reg i_rst;
    reg i_ce;
    reg i_wb_cyc;
    reg i_wb_stb;
    reg i_wb_we;
    reg [BW-1:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;

    // DUT Instance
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

    // Clock Generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk; // 10 time units clock period
    end

    // Test Procedure
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Release reset
        #10 i_rst = 0;

        // Test: Start with non-zero value
        start_with_nonzero(10);
        
        // Test: Start with zero value
        start_with_zero();
        
        // Test: Stop on zero with no reload
        stop_on_zero_no_reload();
        
        // Test: Reset asserted
        reset_asserted();

        // If all tests pass
        $display("PASS: [REQ_RUNNING_CONTROL]");
        $finish;
    end

    // Task to start timer with non-zero value
    task start_with_nonzero(input int value);
        // Write non-zero value to timer
        @(posedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = value;
        @(posedge i_clk);
        i_wb_stb = 0;
        i_wb_cyc = 0;

        // Enable clock
        i_ce = 1;

        // Wait for timer to reach zero
        wait(o_int);
        if (o_int !== 1) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not generate interrupt after countdown.");
        end
        i_ce = 0; // Disable clock
    endtask

    // Task to start timer with zero value
    task start_with_zero();
        // Write zero value to timer
        @(posedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 0;
        @(posedge i_clk);
        i_wb_stb = 0;
        i_wb_cyc = 0;

        // Enable clock
        i_ce = 1;

        // Check that timer does not generate interrupt
        #10; // Wait for some time
        if (o_int !== 0) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer generated interrupt when started with zero.");
        end
        i_ce = 0; // Disable clock
    endtask

    // Task to stop on zero with no reload
    task stop_on_zero_no_reload();
        // Write non-zero value to timer
        @(posedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 5;
        @(posedge i_clk);
        i_wb_stb = 0;
        i_wb_cyc = 0;

        // Enable clock
        i_ce = 1;

        // Wait for timer to reach zero
        wait(o_int);
        if (o_int !== 1) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not generate interrupt after countdown.");
        end

        // Check that timer stops running
        #10; // Wait for some time to allow DUT to update
        if (o_int !== 0) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not stop after reaching zero with no reload.");
        end
        i_ce = 0; // Disable clock
    endtask

    // Task to assert reset
    task reset_asserted();
        // Assert reset
        @(posedge i_clk);
        i_rst = 1;
        #10; // Hold reset for a while
        i_rst = 0;

        // Check that timer is not running
        if (o_int !== 0) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer generated interrupt after reset.");
        end
    endtask

endmodule
