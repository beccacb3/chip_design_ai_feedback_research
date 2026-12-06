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
        #10;
        i_rst = 0;

        // Test Cases
        start_with_nonzero();
        start_with_zero();
        stop_on_zero_no_reload();
        reset_asserted();

        // End of tests
        $display("PASS: [REQ_RUNNING_CONTROL]");
        $finish;
    end

    // Task to start timer with non-zero value
    task start_with_nonzero();
        begin
            // Write non-zero value to start timer
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h00000005; // Start countdown from 5
            #10; // Wait for a clock cycle
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Enable counting
            i_ce = 1;
            #10; // Allow time for the DUT to process

            // Wait for countdown to finish
            wait(o_int);
            if (o_int !== 1) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not generate interrupt after countdown.");
            end
            
            // Check if timer stops after reaching zero
            #10; // Allow time for the interrupt to settle
            if (o_int !== 0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not reset interrupt after reaching zero.");
            end
            i_ce = 0; // Disable counting
        end
    endtask

    // Task to start timer with zero value
    task start_with_zero();
        begin
            // Write zero value to start timer
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h00000000; // Start countdown from 0
            #10; // Wait for a clock cycle
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Enable counting
            i_ce = 1;
            #10; // Allow time for the DUT to process

            // Check if interrupt is not generated
            #10; // Allow time for the DUT to process
            if (o_int !== 0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer generated interrupt when started with zero.");
            end
            i_ce = 0; // Disable counting
        end
    endtask

    // Task to stop timer on zero with no reload
    task stop_on_zero_no_reload();
        begin
            // Write non-zero value to start timer
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h00000003; // Start countdown from 3
            #10; // Wait for a clock cycle
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Enable counting
            i_ce = 1;
            #10; // Allow time for the DUT to process

            // Wait for countdown to finish
            wait(o_int);
            if (o_int !== 1) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not generate interrupt after countdown.");
            end

            // Check if timer stops after reaching zero
            #10; // Allow time for the interrupt to settle
            if (o_int !== 0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not reset interrupt after reaching zero.");
            end
            i_ce = 0; // Disable counting
        end
    endtask

    // Task to assert reset
    task reset_asserted();
        begin
            // Assert reset
            i_rst = 1;
            #10; // Wait for a clock cycle
            i_rst = 0;

            // Check if timer is not running
            #10; // Allow time for the DUT to process
            if (o_int !== 0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer generated interrupt after reset.");
            end
        end
    endtask

endmodule
