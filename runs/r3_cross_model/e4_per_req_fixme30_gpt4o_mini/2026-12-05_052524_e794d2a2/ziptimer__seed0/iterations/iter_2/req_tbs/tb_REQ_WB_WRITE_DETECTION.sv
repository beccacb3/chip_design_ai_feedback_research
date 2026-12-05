module tb_REQ_WB_WRITE_DETECTION;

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
        $finish;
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
            if (!dut.i_wb_cyc || !dut.i_wb_stb || !dut.i_wb_we) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] wb_write should be asserted.");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] wb_write should be deasserted after cleanup.");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] wb_write should be deasserted.");
            end

            // Assert wb_write signals
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'hA5A5A5A5; // Example data

            // Wait for one clock cycle
            @(posedge i_clk);
            // Check wb_write is asserted
            if (!dut.i_wb_cyc || !dut.i_wb_stb || !dut.i_wb_we) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] wb_write should be asserted.");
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
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] wb_write should be deasserted after cleanup.");
            end
        end
    endtask

endmodule
