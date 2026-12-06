module tb_REQ_AUTO_RELOAD_CONFIG;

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
    ziptimer #(.BW(BW), .RELOADABLE(1)) dut (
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

        // Test Case 1: Enable auto-reload with non-zero value
        write_wishbone(32'h00000001, 1); // Set auto-reload to enabled and timer value to 1
        #10; // Wait for a clock cycle
        check_auto_reload(1, 1); // Check if auto-reload is enabled and reload value is 1

        // Test Case 2: Disable auto-reload
        write_wishbone(32'h00000000, 0); // Set auto-reload to disabled
        #10; // Wait for a clock cycle
        check_auto_reload(0, 0); // Check if auto-reload is disabled and reload value is 0

        // Test Case 3: Enable auto-reload with zero value
        write_wishbone(32'h00000000, 1); // Set auto-reload to enabled and timer value to 0
        #10; // Wait for a clock cycle
        check_auto_reload(1, 0); // Check if auto-reload is enabled and reload value is 0

        // End of tests
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
        $finish;
    end

    // Task to write to Wishbone
    task write_wishbone(input [BW-1:0] data, input bit we);
        begin
            i_wb_data = data;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = we;
            #10; // Wait for a clock cycle to stabilize signals
            i_wb_stb = 0;
            #10; // Wait for a clock cycle to allow DUT to process
            i_wb_cyc = 0;
            #10; // Additional wait to ensure DUT has processed the write
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Write operation not acknowledged");
            end
        end
    endtask

    // Task to check auto-reload configuration
    task check_auto_reload(input bit expected_auto_reload, input [BW-1:0] expected_reload_value);
        begin
            if (o_wb_data[VW] !== expected_auto_reload) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload status mismatch");
            end
            if (o_wb_data[BW-2:0] !== expected_reload_value) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Reload value mismatch");
            end
        end
    endtask

endmodule
