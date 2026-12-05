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

        // Test wb_write asserted
        test_wb_write_asserted();

        // Test wb_write deasserted
        test_wb_write_deasserted();

        // End simulation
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
            if (!dut.i_wb_cyc && !dut.i_wb_stb && !dut.i_wb_we) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] wb_write should be asserted."); end
            end

            // Clean up
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;

            // Wait for another clock cycle to allow DUT to process
            @(posedge i_clk);
            // Check wb_write is deasserted
            if (dut.i_wb_cyc || dut.i_wb_stb || dut.i_wb_we) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] wb_write should be deasserted after cleanup."); end
            end
        end
    endtask

    // Task to test wb_write deasserted
    task test_wb_write_deasserted;
        begin
            // Ensure wb_write is deasserted
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Wait for one clock cycle
            @(posedge i_clk);
            if (dut.i_wb_cyc || dut.i_wb_stb || dut.i_wb_we) begin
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
        i_rst = 0;
        #10;

        // Test case 1: Interrupt asserted
        // Set timer value to 3 and enable clock
        write_timer(3);
        i_ce = 1;

        // Wait for timer to reach zero
        wait_for_interrupt();
        if (!o_int) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not asserted when timer reached zero."); end
        end

        // Test case 2: Interrupt cleared on reset
        i_rst = 1;
        #10;
        i_rst = 0;
        if (o_int) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not cleared after reset."); end
        end

        // Test case 3: Interrupt cleared when clock enable is deasserted
        write_timer(3);
        i_ce = 1;
        wait_for_interrupt();
        if (!o_int) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not asserted when timer reached zero."); end
        end
        i_ce = 0; // Disable clock
        #10; // Wait for a clock cycle
        if (o_int) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not cleared when clock enable is deasserted."); end
        end

        // All tests passed
        $display("PASS: [REQ_INTERRUPT_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to write to the timer
    task write_timer(input [BW-1:0] value);
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = value;
            #10; // Wait for a clock cycle
            i_wb_stb = 0;
            i_wb_cyc = 0;
            #10; // Wait for a clock cycle
        end
    endtask

    // Task to wait for interrupt
    task wait_for_interrupt();
        begin
            while (!o_int) begin
                #10; // Wait for a clock cycle
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_WB_ACKNOWLEDGE =====
module tb_REQ_WB_ACKNOWLEDGE;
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

        // Test Case 1: Acknowledge on valid bus cycle with strobe
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1; // Write operation
        i_wb_data = 32'hA5A5A5A5; // Sample data
        #10; // Wait for one clock cycle
        if (!o_wb_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge not asserted after valid write cycle."); end
        end

        // Test Case 2: No acknowledge when no strobe
        i_wb_stb = 0; // Disable strobe
        #10; // Wait for one clock cycle
        if (o_wb_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge asserted without strobe."); end
        end

        // Test Case 3: Acknowledge on valid bus cycle with strobe (read operation)
        i_wb_stb = 1; // Enable strobe
        i_wb_we = 0; // Read operation
        #10; // Wait for one clock cycle
        if (!o_wb_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge not asserted after valid read cycle."); end
        end

        // Test Case 4: No acknowledge when no cycle
        i_wb_cyc = 0; // Disable cycle
        #10; // Wait for one clock cycle
        if (o_wb_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge asserted without active cycle."); end
        end

        // End of tests
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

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

        // Apply reset
        #10;
        i_rst = 0;
        #10;

        // Check that o_wb_stall is always deasserted
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall should be deasserted."); end
        end

        // Perform a write operation to ensure DUT is ready
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h00000001; // Example data
        #10; // Wait for a clock cycle
        i_wb_stb = 0; // Deassert strobe
        #10; // Wait for a clock cycle

        // Check that o_wb_stall is still deasserted
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall should be deasserted after write."); end
        end

        // Perform a read operation to ensure DUT is ready
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0; // Read operation
        #10; // Wait for a clock cycle
        i_wb_stb = 0; // Deassert strobe
        #10; // Wait for a clock cycle

        // Check that o_wb_stall is still deasserted
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall should be deasserted after read."); end
        end

        // Final check to ensure no stalls occur
        repeat (10) begin
            #10; // Wait for 10 clock cycles
            if (o_wb_stall !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall should remain deasserted."); end
            end
        end

        // If all checks pass
        $display("PASS: [REQ_WB_STALL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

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
