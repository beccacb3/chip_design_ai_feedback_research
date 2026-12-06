module tb_REQ_WB_WRITE_DETECTION;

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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write detection failed: expected 0x%08h, got 0x%08h",
                       write_val, read_data);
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write occurred when cyc was low");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write occurred when stb was low");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write occurred when we was low");
            end

            $display("PASS: [REQ_WB_WRITE_DETECTION] wb_write_deasserted check passed");
        end

        // All tests passed
        $display("PASS: [REQ_WB_WRITE_DETECTION]");
        $finish;
    end

endmodule
