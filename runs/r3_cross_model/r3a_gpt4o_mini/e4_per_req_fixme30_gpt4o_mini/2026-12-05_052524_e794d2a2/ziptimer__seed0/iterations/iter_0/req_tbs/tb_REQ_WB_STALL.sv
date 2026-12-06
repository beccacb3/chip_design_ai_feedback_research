module tb_REQ_WB_STALL;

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
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall should be deasserted.");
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
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall should be deasserted after write.");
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
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall should be deasserted after read.");
        end

        // Final check to ensure no stalls occur
        repeat (10) begin
            #10; // Wait for 10 clock cycles
            if (o_wb_stall !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall should remain deasserted.");
            end
        end

        // If all checks pass
        $display("PASS: [REQ_WB_STALL]");
        $finish;
    end

endmodule
