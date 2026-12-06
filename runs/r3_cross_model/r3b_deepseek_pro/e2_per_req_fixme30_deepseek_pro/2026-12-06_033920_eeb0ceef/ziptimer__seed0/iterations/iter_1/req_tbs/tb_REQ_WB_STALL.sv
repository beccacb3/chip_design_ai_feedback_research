module tb_REQ_WB_STALL;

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
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall is asserted (expected 0)");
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
        $finish;
    end

endmodule
