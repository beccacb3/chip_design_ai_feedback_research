`timescale 1ns/1ps

// ===== Requirement Group: REQ_WB_WRITE_DETECTION =====
module tb_REQ_WB_WRITE_DETECTION;
    reg __req_done = 1'b0;

    // Parameters
    localparam BW = 32;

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

        // Test wb_write asserted
        test_wb_write_asserted();

        // Test wb_write deasserted
        test_wb_write_deasserted();

        // End of tests
        $display("PASS: [REQ_WB_WRITE_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test wb_write asserted
    task test_wb_write_asserted;
        begin
            // Set up for write operation
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'hA5A5A5A5; // Example data

            // Wait for one clock cycle
            @(posedge i_clk);
            if (!dut.wb_write) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] wb_write should be asserted."); end
            end

            // Clean up
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;

            // Wait for one clock cycle
            @(posedge i_clk);
        end
    endtask

    // Task to test wb_write deasserted
    task test_wb_write_deasserted;
        begin
            // Ensure no write operation
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Wait for one clock cycle
            @(posedge i_clk);
            if (dut.wb_write) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] wb_write should be deasserted."); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_INTERRUPT_GENERATION =====
module tb_REQ_INTERRUPT_GENERATION;
    reg __req_done = 1'b0;

    // Parameters
    localparam BW = 32;
    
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
        i_rst = 0; // Release reset
        #10;

        // Test case 1: Interrupt generation
        // Set timer value to 3 and enable counting
        write_timer(3, 1);
        i_ce = 1; // Enable counting

        // Wait for the timer to reach zero
        wait_for_interrupt();
        if (!o_int) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not asserted when timer reached zero."); end
        end

        // Test case 2: Interrupt cleared by reset
        i_rst = 1; // Assert reset
        #10;
        i_rst = 0; // Release reset
        if (o_int) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not cleared after reset."); end
        end

        // Test case 3: Interrupt cleared when clock enable is deasserted
        write_timer(3, 1);
        i_ce = 1; // Enable counting
        wait_for_interrupt();
        if (!o_int) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not asserted when timer reached zero."); end
        end
        i_ce = 0; // Disable counting
        #10; // Wait for a clock cycle
        if (o_int) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not cleared after disabling clock enable."); end
        end

        // If all tests pass
        $display("PASS: [REQ_INTERRUPT_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to write timer value and enable auto-reload
    task write_timer(input logic [BW-1:0] value, input logic auto_reload);
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {auto_reload, value[BW-2:0]}; // Set auto-reload in MSB
            #10; // Wait for a clock cycle
            if (!o_wb_ack) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Write operation not acknowledged."); end
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            #10; // Wait for a clock cycle
        end
    endtask

    // Task to wait for interrupt
    task wait_for_interrupt();
        begin
            wait(o_int);
            #10; // Wait for a clock cycle after interrupt
        end
    endtask

endmodule

// ===== Requirement Group: REQ_WB_ACKNOWLEDGE =====
module tb_REQ_WB_ACKNOWLEDGE;
    reg __req_done = 1'b0;

    // Parameters
    localparam BW = 32;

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

        // Release reset
        #10;
        i_rst = 0;

        // Test case 1: Acknowledge cycle with strobe
        test_ack_cycle_strobe();

        // Test case 2: No acknowledge with no strobe
        test_no_ack_no_strobe();

        // End simulation
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for testing acknowledge cycle with strobe
    task test_ack_cycle_strobe;
        begin
            // Prepare for write operation
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'hA5A5A5A5; // Example data

            // Wait for one clock cycle
            @(posedge i_clk);

            // Wait for another clock cycle to allow DUT to assert o_wb_ack
            @(posedge i_clk);

            // Check for acknowledge signal
            if (!o_wb_ack) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge not asserted after valid write with strobe."); end
            end

            // Clear signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;

            // Wait for another clock cycle
            @(posedge i_clk);
        end
    endtask

    // Task for testing no acknowledge with no strobe
    task test_no_ack_no_strobe;
        begin
            // Prepare for write operation without strobe
            i_wb_cyc = 1;
            i_wb_stb = 0; // No strobe
            i_wb_we = 1;
            i_wb_data = 32'h5A5A5A5A; // Example data

            // Wait for one clock cycle
            @(posedge i_clk);

            // Check for acknowledge signal
            if (o_wb_ack) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge asserted without strobe."); end
            end

            // Clear signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;

            // Wait for another clock cycle
            @(posedge i_clk);
        end
    endtask

endmodule

// ===== Requirement Group: REQ_WB_STALL =====
module tb_REQ_WB_STALL;
    reg __req_done = 1'b0;

    // Parameters
    localparam BW = 32;

    // DUT Signals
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

        // Release reset
        #10;
        i_rst = 0;

        // Check that o_wb_stall is always deasserted
        check_stall_deasserted();

        // Finish simulation
        $display("PASS: [REQ_WB_STALL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check that o_wb_stall is always deasserted
    task check_stall_deasserted;
        // Wait for a few clock cycles to observe the stall signal
        repeat (10) @(posedge i_clk);
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall is asserted."); end
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module ziptimer_combined_tb;
    tb_REQ_WB_WRITE_DETECTION u_REQ_WB_WRITE_DETECTION();
    tb_REQ_INTERRUPT_GENERATION u_REQ_INTERRUPT_GENERATION();
    tb_REQ_WB_ACKNOWLEDGE u_REQ_WB_ACKNOWLEDGE();
    tb_REQ_WB_STALL u_REQ_WB_STALL();

    initial begin
        wait (u_REQ_WB_WRITE_DETECTION.__req_done && u_REQ_INTERRUPT_GENERATION.__req_done && u_REQ_WB_ACKNOWLEDGE.__req_done && u_REQ_WB_STALL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
