module tb_REQ_WB_READ_DATA;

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

        // Reset DUT
        #10;
        i_rst = 0;
        #10;
        i_rst = 1;

        // Test Scenarios
        test_read_zero_timer();
        test_read_nonzero_timer();
        test_read_auto_reload_enabled();
        test_read_auto_reload_disabled();

        $display("PASS: [REQ_WB_READ_DATA]");
        $finish;
    end

    // Task to perform a Wishbone read operation
    task wb_read();
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0; // Read operation
            #10; // Wait for a clock cycle
            i_wb_stb = 0;
            #10; // Wait for acknowledgment
            i_wb_cyc = 0;
        end
    endtask

    // Test: Read Timer Value When Timer is Zero
    task test_read_zero_timer();
        begin
            // Set timer to zero
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation
            i_wb_data = 0; // Set timer to zero
            #10; // Wait for a clock cycle
            i_wb_stb = 0;
            #10; // Wait for acknowledgment
            i_wb_cyc = 0;

            // Read timer value
            wb_read();
            if (o_wb_data != 0) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] Expected timer value 0, got %0d", o_wb_data);
            end
        end
    endtask

    // Test: Read Timer Value When Timer is Non-Zero
    task test_read_nonzero_timer();
        begin
            // Set timer to a non-zero value
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation
            i_wb_data = 10; // Set timer to 10
            #10; // Wait for a clock cycle
            i_wb_stb = 0;
            #10; // Wait for acknowledgment
            i_wb_cyc = 0;

            // Start the timer
            i_ce = 1;
            #10; // Allow some time for the timer to count down

            // Read timer value
            wb_read();
            if (o_wb_data != 10) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] Expected timer value 10, got %0d", o_wb_data);
            end
        end
    endtask

    // Test: Read Timer Value with Auto-Reload Enabled
    task test_read_auto_reload_enabled();
        begin
            // Set timer with auto-reload enabled
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation
            i_wb_data = {1'b1, 8'b0, 10'b0000000001}; // Enable auto-reload and set timer to 1
            #10; // Wait for a clock cycle
            i_wb_stb = 0;
            #10; // Wait for acknowledgment
            i_wb_cyc = 0;

            // Start the timer
            i_ce = 1;
            #10; // Allow some time for the timer to count down
            #10; // Additional wait to ensure reload occurs

            // Read timer value
            wb_read();
            if (o_wb_data != {1'b1, 8'b0, 10'b0000000000}) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] Expected timer value with auto-reload enabled, got %0h", o_wb_data);
            end
        end
    endtask

    // Test: Read Timer Value with Auto-Reload Disabled
    task test_read_auto_reload_disabled();
        begin
            // Set timer with auto-reload disabled
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation
            i_wb_data = {1'b0, 8'b0, 10'b0000000001}; // Disable auto-reload and set timer to 1
            #10; // Wait for a clock cycle
            i_wb_stb = 0;
            #10; // Wait for acknowledgment
            i_wb_cyc = 0;

            // Start the timer
            i_ce = 1;
            #10; // Allow some time for the timer to count down
            #10; // Additional wait to ensure timer reaches zero

            // Read timer value
            wb_read();
            if (o_wb_data != {1'b0, 8'b0, 10'b0000000000}) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] Expected timer value with auto-reload disabled, got %0h", o_wb_data);
            end
        end
    endtask

endmodule
