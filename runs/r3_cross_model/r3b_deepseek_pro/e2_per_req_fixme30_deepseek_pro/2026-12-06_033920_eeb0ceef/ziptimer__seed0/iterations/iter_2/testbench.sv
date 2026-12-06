`timescale 1ns/1ps

// ===== Requirement Group: REQ_WB_WRITE_DETECTION =====
module tb_REQ_WB_WRITE_DETECTION;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE)
    ) dut (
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
    always #5 i_clk = ~i_clk;

    // Task to perform a Wishbone write
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Task to perform a Wishbone read
    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Task to apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: wb_write_asserted
        // Verify that a write operation is detected when cyc, stb, we are all high.
        // Keep i_ce low so the timer does not count down between write and read.
        // ------------------------------------------------------------
        begin
            logic [BW-1:0] read_data;
            logic [BW-1:0] write_val;

            // Ensure timer is not counting during this test
            i_ce = 1'b0;

            // Write a known value to the timer
            write_val = 32'hDEADBEEF;
            wb_write(write_val);

            // Read back the timer value to confirm the write took effect
            wb_read(read_data);

            // The timer value should match the written data
            if (read_data !== write_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write detection failed: expected 0x%08h, got 0x%08h",
                       write_val, read_data); end
            end

            $display("PASS: [REQ_WB_WRITE_DETECTION] wb_write_asserted check passed");
        end

        // ------------------------------------------------------------
        // Test 2: wb_write_deasserted
        // Verify that no write occurs when any of cyc, stb, we is low.
        // Keep i_ce low to prevent timer from counting and changing r_value.
        // ------------------------------------------------------------
        begin
            logic [BW-1:0] read_data_before;
            logic [BW-1:0] read_data_after;

            // Ensure timer is not counting during this test
            i_ce = 1'b0;

            // Write a known baseline value first so we have a stable reference
            wb_write(32'hCAFE0000);

            // Read current timer value as baseline
            wb_read(read_data_before);

            // Attempt a "write" with cyc deasserted
            @(negedge i_clk);
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b1;
            i_wb_data = 32'h12345678;
            @(negedge i_clk);
            i_wb_stb = 1'b0;
            i_wb_we  = 1'b0;
            @(negedge i_clk);

            // Read back and verify no change
            wb_read(read_data_after);
            if (read_data_after !== read_data_before) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write occurred when cyc was low"); end
            end

            // Attempt a "write" with stb deasserted
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b0;
            i_wb_we  = 1'b1;
            i_wb_data = 32'h12345678;
            @(negedge i_clk);
            i_wb_cyc = 1'b0;
            i_wb_we  = 1'b0;
            @(negedge i_clk);

            wb_read(read_data_after);
            if (read_data_after !== read_data_before) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write occurred when stb was low"); end
            end

            // Attempt a "write" with we deasserted
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b0;
            i_wb_data = 32'h12345678;
            @(negedge i_clk);
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            @(negedge i_clk);

            wb_read(read_data_after);
            if (read_data_after !== read_data_before) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write occurred when we was low"); end
            end

            $display("PASS: [REQ_WB_WRITE_DETECTION] wb_write_deasserted check passed");
        end

        // All tests passed
        $display("PASS: [REQ_WB_WRITE_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_ACKNOWLEDGE =====
module tb_REQ_WB_ACKNOWLEDGE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .VW(VW),
        .RELOADABLE(RELOADABLE)
    ) dut (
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

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Task to apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;
        repeat(3) @(posedge i_clk);
        i_rst = 1'b0;
        repeat(1) @(posedge i_clk);
    endtask

    // Task to perform a Wishbone write cycle
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;
    endtask

    // Task to perform a Wishbone read cycle
    task automatic wb_read();
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
    endtask

    // Task to check ack is asserted on the cycle after valid strobe
    task automatic check_ack_after_strobe();
        logic ack_detected;
        ack_detected = 1'b0;

        // Wait for the posedge where ack should appear
        @(posedge i_clk);
        if (o_wb_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe: o_wb_ack not asserted on clock cycle following valid bus cycle with strobe."); end
        end else begin
            ack_detected = 1'b1;
        end

        // Ensure ack deasserts after one cycle
        @(posedge i_clk);
        if (o_wb_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe: o_wb_ack remained asserted for more than one cycle."); end
        end
    endtask

    // Task to check no ack when no strobe
    task automatic check_no_ack_without_strobe();
        // Drive bus idle (no strobe)
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Sample ack over several cycles
        repeat(5) begin
            @(posedge i_clk);
            if (o_wb_ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: o_wb_ack asserted when no valid bus cycle with strobe was present."); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;

        // Apply reset
        apply_reset();

        // Test 1: ack_cycle_strobe - Write operation
        $display("Running test: ack_cycle_strobe (write)");
        wb_write(32'hDEADBEEF);
        check_ack_after_strobe();

        // Test 2: ack_cycle_strobe - Read operation
        $display("Running test: ack_cycle_strobe (read)");
        wb_read();
        check_ack_after_strobe();

        // Test 3: no_ack_no_strobe - Idle bus
        $display("Running test: no_ack_no_strobe");
        check_no_ack_without_strobe();

        // Test 4: no_ack_no_strobe - cyc asserted but no stb
        $display("Running test: no_ack_no_strobe (cyc without stb)");
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        repeat(3) begin
            @(posedge i_clk);
            if (o_wb_ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: o_wb_ack asserted when cyc is high but stb is low."); end
            end
        end
        @(negedge i_clk);
        i_wb_cyc = 1'b0;

        // Test 5: ack_cycle_strobe - Back-to-back cycles
        $display("Running test: ack_cycle_strobe (back-to-back)");
        // First cycle
        wb_write(32'hAAAAAAAA);
        check_ack_after_strobe();
        // Second cycle immediately after
        wb_read();
        check_ack_after_strobe();

        // All tests passed
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_STALL =====
module tb_REQ_WB_STALL;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE)
    ) dut (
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
    always #5 i_clk = ~i_clk;

    // Task to perform a Wishbone write
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
    endtask

    // Task to perform a Wishbone read
    task automatic wb_read();
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
    endtask

    // Task to check o_wb_stall is deasserted
    task automatic check_stall_deasserted();
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall is asserted (expected 0)"); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b1;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Apply reset
        repeat(5) @(posedge i_clk);
        @(negedge i_clk);
        i_rst = 1'b0;

        // Wait a few cycles after reset
        repeat(3) @(posedge i_clk);

        // Check stall is deasserted after reset
        check_stall_deasserted();

        // Check stall during idle (no bus activity)
        check_stall_deasserted();

        // Check stall during a write operation
        wb_write(32'h0000_0005);
        check_stall_deasserted();

        // Check stall during a read operation
        wb_read();
        check_stall_deasserted();

        // Check stall while timer is running
        i_ce = 1'b1;
        repeat(10) @(posedge i_clk);
        check_stall_deasserted();

        // Check stall during another write while timer is running
        wb_write(32'h8000_000A); // Enable auto-reload, set reload value
        check_stall_deasserted();

        // Check stall during another read while timer is running
        wb_read();
        check_stall_deasserted();

        // Check stall when timer reaches zero and interrupt fires
        // Write a small value to trigger interrupt quickly
        wb_write(32'h0000_0001);
        i_ce = 1'b1;
        repeat(5) @(posedge i_clk);
        check_stall_deasserted();

        // Check stall during back-to-back operations
        wb_write(32'h0000_0003);
        check_stall_deasserted();
        wb_read();
        check_stall_deasserted();
        wb_write(32'h0000_0007);
        check_stall_deasserted();

        // Check stall with clock enable deasserted
        i_ce = 1'b0;
        repeat(5) @(posedge i_clk);
        check_stall_deasserted();

        // Check stall during write with ce low
        wb_write(32'h0000_000F);
        check_stall_deasserted();

        // Check stall during read with ce low
        wb_read();
        check_stall_deasserted();

        // All checks passed
        $display("PASS: [REQ_WB_STALL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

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
