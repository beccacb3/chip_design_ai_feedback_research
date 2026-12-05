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
    reg [BW-1:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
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

        // Test 1: Write initial countdown value
        write_wishbone(32'h0000000A); // Set countdown to 10
        check_ack();

        // Test 2: Start timer
        start_timer();
        #60; // Wait for timer to count down

        // Check interrupt
        if (!o_int) 
            $fatal(1, "FAIL: Interrupt not asserted after countdown");

        // Test 3: Check current timer value
        read_wishbone();
        if (o_wb_data != 0) 
            $fatal(1, "FAIL: Timer value should be 0 after countdown");

        // Test 4: Enable auto-reload
        write_wishbone(32'h8000000A); // Set countdown to 10 with reload
        check_ack();
        start_timer();
        #60; // Wait for timer to count down

        // Check interrupt again
        if (!o_int) 
            $fatal(1, "FAIL: Interrupt not asserted after auto-reload countdown");

        // Test 5: Check timer value after reload
        read_wishbone();
        if (o_wb_data != 0) 
            $fatal(1, "FAIL: Timer value should be 0 after auto-reload countdown");

        // Test 6: Check reload value
        #10; // Wait for a moment
        read_wishbone();
        if (o_wb_data != 10) 
            $fatal(1, "FAIL: Timer should reload to initial value of 10");

        // Test 7: Stop timer
        stop_timer();
        #10; // Wait for a moment
        read_wishbone();
        if (o_wb_data != 10) 
            $fatal(1, "FAIL: Timer should not change when stopped");

        // Test 8: Reset timer
        reset_timer();
        #10; // Wait for a moment
        read_wishbone();
        if (o_wb_data != 0) 
            $fatal(1, "FAIL: Timer should be reset to 0");

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to write to Wishbone
    task write_wishbone(input [BW-1:0] data);
        begin
            i_wb_data = data;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            #10; // Wait for a cycle
            i_wb_stb = 0;
            #10; // Wait for a cycle
            i_wb_cyc = 0;
        end
    endtask

    // Task to read from Wishbone
    task read_wishbone();
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            #10; // Wait for a cycle
            i_wb_stb = 0;
            #10; // Wait for a cycle
            i_wb_cyc = 0;
        end
    endtask

    // Task to check acknowledgment
    task check_ack();
        begin
            #10; // Wait for acknowledgment to settle
            if (!o_wb_ack) 
                $fatal(1, "FAIL: Acknowledgment not received");
        end
    endtask

    // Task to start the timer
    task start_timer();
        begin
            i_ce = 1;
            #10; // Wait for a moment
            i_ce = 0;
        end
    endtask

    // Task to stop the timer
    task stop_timer();
        begin
            i_ce = 0;
            #10; // Wait for a moment
        end
    endtask

    // Task to reset the timer
    task reset_timer();
        begin
            i_rst = 1;
            #10;
            i_rst = 0;
        end
    endtask

endmodule
