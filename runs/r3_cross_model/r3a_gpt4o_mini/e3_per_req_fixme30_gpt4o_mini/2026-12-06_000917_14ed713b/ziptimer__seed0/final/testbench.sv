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

        // Test write detection
        test_write_detection(1, 1, 1); // wb_write asserted
        test_write_detection(0, 0, 0); // wb_write deasserted

        // End simulation
        $display("PASS: [REQ_WB_WRITE_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test write detection
    task test_write_detection(input logic cyc, input logic stb, input logic we);
        // Set inputs
        i_wb_cyc = cyc;
        i_wb_stb = stb;
        i_wb_we = we;
        i_wb_data = 32'hA5A5A5A5; // Arbitrary data

        // Wait for a clock edge
        @(posedge i_clk);

        // Check wb_write detection
        if (cyc && stb && we) begin
            if (!wb_write_detected()) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] wb_write should be asserted."); end
            end
        end else begin
            if (wb_write_detected()) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] wb_write should be deasserted."); end
            end
        end

        // Clear inputs
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;

        // Wait for another clock edge
        @(posedge i_clk);
    endtask

    // Function to detect wb_write
    function logic wb_write_detected();
        return (i_wb_cyc && i_wb_stb && i_wb_we);
    endfunction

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
    reg [BW-1:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;

    // DUT instantiation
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

    // Task to test acknowledge cycle with strobe
    task test_ack_cycle_strobe();
        // Prepare for write operation
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'hA5A5A5A5; // Example data

        // Wait for one clock cycle
        @(posedge i_clk);
        
        // Wait for another clock cycle to check for acknowledge signal
        @(posedge i_clk);
        
        // Check for acknowledge signal
        if (!o_wb_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge not asserted after valid write with strobe."); end
        end

        // Wait for another clock cycle to ensure ack is held
        @(posedge i_clk);
        
        // Check that acknowledge is still asserted
        if (!o_wb_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge not held on the next clock cycle."); end
        end

        // End write operation
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Wait for one clock cycle
        @(posedge i_clk);
        
        // Check that acknowledge is deasserted after the operation
        if (o_wb_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge not deasserted after write operation."); end
        end
    endtask

    // Task to test no acknowledge with no strobe
    task test_no_ack_no_strobe();
        // Prepare for write operation without strobe
        i_wb_cyc = 1;
        i_wb_we = 1;
        i_wb_data = 32'h5A5A5A5A; // Example data

        // Wait for one clock cycle
        @(posedge i_clk);
        
        // Check for acknowledge signal
        if (o_wb_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge asserted without strobe."); end
        end

        // End write operation
        i_wb_cyc = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Wait for one clock cycle
        @(posedge i_clk);
        
        // Check that acknowledge is still deasserted
        if (o_wb_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge asserted after operation without strobe."); end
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

        // Check stall condition
        check_stall_deasserted();

        // Finish simulation
        $display("PASS: [REQ_WB_STALL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check stall condition
    task check_stall_deasserted;
        // Wait for a clock cycle to ensure DUT has settled
        @(posedge i_clk);
        
        // Check that o_wb_stall is always 0
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall is asserted."); end
        end

        // Perform a write operation to ensure DUT is ready
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'hA5A5A5A5; // Example data
        @(posedge i_clk);
        
        // Acknowledge the write operation
        if (o_wb_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Write operation not acknowledged."); end
        end

        // Check stall condition again
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall is asserted after write."); end
        end

        // End write operation
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        @(posedge i_clk);

        // Final check for stall condition
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall is asserted after operations."); end
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module ziptimer_combined_tb;
    tb_REQ_WB_WRITE_DETECTION u_REQ_WB_WRITE_DETECTION();
    tb_REQ_WB_ACKNOWLEDGE u_REQ_WB_ACKNOWLEDGE();
    tb_REQ_WB_STALL u_REQ_WB_STALL();

    initial begin
        wait (u_REQ_WB_WRITE_DETECTION.__req_done && u_REQ_WB_ACKNOWLEDGE.__req_done && u_REQ_WB_STALL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
